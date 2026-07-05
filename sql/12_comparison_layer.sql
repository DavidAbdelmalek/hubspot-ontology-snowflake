-- =====================================================
-- COMPARISON LAYER  (schema CRM_KG_SYNTH)  — for the A-vs-B agent eval
-- Builds the two semantic layers we put head to head, both over the SAME
-- synthetic data, so the only variable is abstraction level:
--   A = CRM_BASELINE_SV  : typed entities (Contact/TeamMember/Account/Deal)
--       + ALL relationships incl involved_in. The "normal semantic layer".
--       Fair baseline: every join path the model could need is declared.
--   B = CRM_ONTOLOGY_SV  : abstract concepts (Person/Company/Opportunity)
--       + connected_to, the pre-unioned "people connected to an account".
--
-- Headline concept VW_ONT_CONNECTED_TO unifies the 4 routes a person reaches
-- an account (belongs_to, manages, involved_in via the account's deals, owns
-- via the account's deals). This is the concept the BEFORE/AFTER turns on.
-- =====================================================
USE SCHEMA ONTOLOGY_DB.CRM_KG_SYNTH;

-- ---------- abstract concept: everyone connected to an account ----------
CREATE OR REPLACE VIEW VW_ONT_CONNECTED_TO AS
SELECT CONTACT_ID    AS SUBJECT_ID, 'Contact'    AS SUBJECT_CLASS, ACCOUNT_ID AS OBJECT_ID, 'belongs_to'  AS VIA_REL
FROM V_BELONGS_TO
UNION ALL
SELECT TEAMMEMBER_ID, 'TeamMember', ACCOUNT_ID, 'manages'
FROM V_MANAGES
UNION ALL
SELECT ii.CONTACT_ID, 'Contact', c.ACCOUNT_ID, 'involved_in_deal'
FROM V_CONCERNS c JOIN V_INVOLVED_IN ii ON ii.DEAL_ID = c.DEAL_ID
UNION ALL
SELECT o.TEAMMEMBER_ID, 'TeamMember', c.ACCOUNT_ID, 'owns_deal'
FROM V_CONCERNS c JOIN V_OWNS o ON o.DEAL_ID = c.DEAL_ID;

-- ================= AGENT A : baseline / "normal semantic layer" =================
-- Typed entities + every relationship (incl involved_in so the model CAN, in
-- principle, reach deal-attached people). Neutral, factual comments — no recipe
-- for the union is spoon-fed. This is a competent, fair baseline.
CREATE OR REPLACE SEMANTIC VIEW CRM_BASELINE_SV
TABLES (
  contact     AS V_CONTACT     PRIMARY KEY (CONTACT_ID)    COMMENT='A CRM contact (external person).',
  teammember  AS V_TEAMMEMBER  PRIMARY KEY (TEAMMEMBER_ID) COMMENT='An internal owner / team member.',
  account     AS V_ACCOUNT     PRIMARY KEY (ACCOUNT_ID)    COMMENT='A customer account / company.',
  deal        AS V_DEAL        PRIMARY KEY (DEAL_ID)       COMMENT='A sales deal / opportunity.',
  belongs_to   AS V_BELONGS_TO   COMMENT='A contact belongs to an account.',
  manages      AS V_MANAGES      COMMENT='A team member manages an account.',
  involved_in  AS V_INVOLVED_IN  COMMENT='A contact is involved in a deal.',
  owns         AS V_OWNS         COMMENT='A team member owns a deal.',
  concerns     AS V_CONCERNS     COMMENT='A deal concerns an account.'
)
RELATIONSHIPS (
  bt_contact AS belongs_to  (CONTACT_ID)    REFERENCES contact   (CONTACT_ID),
  bt_account AS belongs_to  (ACCOUNT_ID)    REFERENCES account   (ACCOUNT_ID),
  mg_tm      AS manages     (TEAMMEMBER_ID) REFERENCES teammember(TEAMMEMBER_ID),
  mg_account AS manages     (ACCOUNT_ID)    REFERENCES account   (ACCOUNT_ID),
  ii_contact AS involved_in (CONTACT_ID)    REFERENCES contact   (CONTACT_ID),
  ii_deal    AS involved_in (DEAL_ID)       REFERENCES deal      (DEAL_ID),
  ow_tm      AS owns        (TEAMMEMBER_ID) REFERENCES teammember(TEAMMEMBER_ID),
  ow_deal    AS owns        (DEAL_ID)       REFERENCES deal      (DEAL_ID),
  cn_account AS concerns    (ACCOUNT_ID)    REFERENCES account   (ACCOUNT_ID),
  cn_deal    AS concerns    (DEAL_ID)       REFERENCES deal      (DEAL_ID)
)
FACTS (
  account.arr_fact   AS account.ARR,
  deal.amount_fact   AS deal.AMOUNT
)
DIMENSIONS (
  contact.contact_id     AS contact.CONTACT_ID,
  contact.full_name      AS contact.FULL_NAME      WITH SYNONYMS=('contact_name','name'),
  contact.lifecycle_stage AS contact.LIFECYCLE_STAGE,
  teammember.teammember_id AS teammember.TEAMMEMBER_ID,
  teammember.full_name   AS teammember.FULL_NAME   WITH SYNONYMS=('owner_name','team_member'),
  account.account_id     AS account.ACCOUNT_ID,
  account.company_name   AS account.COMPANY_NAME   WITH SYNONYMS=('account_name','company'),
  account.industry       AS account.INDUSTRY,
  account.region         AS account.REGION,
  account.tier           AS account.TIER,
  deal.deal_id           AS deal.DEAL_ID,
  deal.deal_name         AS deal.DEAL_NAME,
  deal.stage_id          AS deal.STAGE_ID          WITH SYNONYMS=('stage','deal_stage')
)
METRICS (
  contact.contact_count AS COUNT(contact.CONTACT_ID),
  deal.deal_count       AS COUNT(deal.DEAL_ID),
  account.account_count AS COUNT(account.ACCOUNT_ID),
  account.total_arr     AS SUM(account.ARR),
  deal.total_amount     AS SUM(deal.AMOUNT)
)
COMMENT='BASELINE semantic layer: typed CRM entities + all relationships. Normal text-to-SQL target.';

-- ================= AGENT B : ontology / abstract concepts =================
-- Same data, but the agent sees concepts. connected_to is the pre-unioned
-- "everyone connected to an account" — the 4 routes already fused.
CREATE OR REPLACE SEMANTIC VIEW CRM_ONTOLOGY_SV
TABLES (
  person       AS VW_ONT_PERSON       PRIMARY KEY (ID) COMMENT='Abstract Person = Contact + TeamMember.',
  company      AS VW_ONT_COMPANY      PRIMARY KEY (ID) COMMENT='Abstract Company = Account.',
  opportunity  AS VW_ONT_OPPORTUNITY  PRIMARY KEY (ID) COMMENT='Abstract Opportunity = Deal.',
  connected_to AS VW_ONT_CONNECTED_TO COMMENT='Every person connected to an account, by any route (direct or via the account''s deals). Already unified.',
  account      AS V_ACCOUNT           PRIMARY KEY (ACCOUNT_ID) COMMENT='Account (for naming/filtering).'
)
RELATIONSHIPS (
  ct_person  AS connected_to (SUBJECT_ID) REFERENCES person  (ID),
  ct_account AS connected_to (OBJECT_ID)  REFERENCES account (ACCOUNT_ID)
)
DIMENSIONS (
  person.id              AS person.ID,
  person.subtype         AS person.SUBTYPE          WITH SYNONYMS=('person_type','kind'),
  account.account_id     AS account.ACCOUNT_ID,
  account.company_name   AS account.COMPANY_NAME    WITH SYNONYMS=('account_name','company'),
  account.industry       AS account.INDUSTRY,
  connected_to.subject_id    AS connected_to.SUBJECT_ID,
  connected_to.subject_class AS connected_to.SUBJECT_CLASS WITH SYNONYMS=('person_type'),
  connected_to.object_id     AS connected_to.OBJECT_ID     WITH SYNONYMS=('account_id'),
  connected_to.via_rel       AS connected_to.VIA_REL       WITH SYNONYMS=('connection_type','how_connected')
)
METRICS (
  person.person_count        AS COUNT(person.ID),
  connected_to.people_count  AS COUNT(DISTINCT connected_to.SUBJECT_ID),
  account.account_count      AS COUNT(account.ACCOUNT_ID)
)
COMMENT='ONTOLOGY semantic layer: abstract Person/Company/Opportunity + pre-unified connected_to.';
