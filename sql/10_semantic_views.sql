-- =====================================================
-- LAYER 5 (native): SEMANTIC VIEWS  (schema CRM_KG)
-- Snowflake-native SEMANTIC VIEW objects (queryable via SEMANTIC_VIEW(...) and
-- usable by Cortex Analyst / Cortex Agents WITHOUT staging YAML files).
-- Three models: ontology (abstract), knowledge-graph (concrete), governance.
-- Query example:
--   SELECT * FROM SEMANTIC_VIEW(CRM_ONTOLOGY_SV DIMENSIONS person.subtype METRICS person.person_count);
-- =====================================================
USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

CREATE OR REPLACE SEMANTIC VIEW CRM_ONTOLOGY_SV
TABLES (
  person AS VW_ONT_PERSON PRIMARY KEY (ID) COMMENT='Abstract person = contact + teammember',
  company AS VW_ONT_COMPANY PRIMARY KEY (ID),
  opportunity AS VW_ONT_OPPORTUNITY PRIMARY KEY (ID),
  works_for AS VW_ONT_WORKS_FOR,
  participates_in AS VW_ONT_PARTICIPATES_IN,
  affiliated_with AS VW_ONT_AFFILIATED_WITH,
  contact AS V_CONTACT PRIMARY KEY (CONTACT_ID),
  teammember AS V_TEAMMEMBER PRIMARY KEY (TEAMMEMBER_ID),
  account AS V_ACCOUNT PRIMARY KEY (ACCOUNT_ID),
  deal AS V_DEAL PRIMARY KEY (DEAL_ID)
)
RELATIONSHIPS (
  wf_person AS works_for (SUBJECT_ID) REFERENCES person (ID),
  wf_company AS works_for (OBJECT_ID) REFERENCES company (ID),
  pi_person AS participates_in (SUBJECT_ID) REFERENCES person (ID),
  pi_opp AS participates_in (OBJECT_ID) REFERENCES opportunity (ID),
  aw_company AS affiliated_with (SUBJECT_ID) REFERENCES company (ID),
  aw_opp AS affiliated_with (OBJECT_ID) REFERENCES opportunity (ID)
)
DIMENSIONS (
  person.id AS person.ID,
  person.subtype AS person.SUBTYPE WITH SYNONYMS=('person_type','kind'),
  company.id AS company.ID,
  opportunity.id AS opportunity.ID,
  works_for.subject_class AS works_for.SUBJECT_CLASS WITH SYNONYMS=('person_type'),
  works_for.object_id AS works_for.OBJECT_ID WITH SYNONYMS=('account_id'),
  works_for.via_rel AS works_for.VIA_REL,
  contact.full_name AS contact.FULL_NAME WITH SYNONYMS=('contact_name','name'),
  contact.lifecycle_stage AS contact.LIFECYCLE_STAGE,
  teammember.full_name AS teammember.FULL_NAME WITH SYNONYMS=('owner_name'),
  account.company_name AS account.COMPANY_NAME WITH SYNONYMS=('account_name'),
  account.industry AS account.INDUSTRY,
  account.region AS account.REGION
)
METRICS (
  person.person_count AS COUNT(person.ID),
  works_for.connection_count AS COUNT(works_for.SUBJECT_ID),
  account.account_count AS COUNT(account.ACCOUNT_ID)
)
COMMENT='CRM ontology semantic view: abstract Person/Company/Opportunity + works_for/participates_in/affiliated_with';

CREATE OR REPLACE SEMANTIC VIEW CRM_KNOWLEDGE_GRAPH_SV
TABLES (
  contact AS V_CONTACT PRIMARY KEY (CONTACT_ID),
  teammember AS V_TEAMMEMBER PRIMARY KEY (TEAMMEMBER_ID),
  account AS V_ACCOUNT PRIMARY KEY (ACCOUNT_ID),
  deal AS V_DEAL PRIMARY KEY (DEAL_ID),
  belongs_to AS V_BELONGS_TO,
  manages AS V_MANAGES,
  owns AS V_OWNS,
  concerns AS V_CONCERNS
)
RELATIONSHIPS (
  bt_contact AS belongs_to (CONTACT_ID) REFERENCES contact (CONTACT_ID),
  bt_account AS belongs_to (ACCOUNT_ID) REFERENCES account (ACCOUNT_ID),
  mg_account AS manages (ACCOUNT_ID) REFERENCES account (ACCOUNT_ID),
  ow_deal AS owns (DEAL_ID) REFERENCES deal (DEAL_ID),
  cn_deal AS concerns (DEAL_ID) REFERENCES deal (DEAL_ID),
  cn_account AS concerns (ACCOUNT_ID) REFERENCES account (ACCOUNT_ID)
)
FACTS (
  account.arr_fact AS account.ARR,
  deal.amount_fact AS deal.AMOUNT
)
DIMENSIONS (
  contact.full_name AS contact.FULL_NAME WITH SYNONYMS=('contact_name'),
  contact.lifecycle_stage AS contact.LIFECYCLE_STAGE,
  teammember.full_name AS teammember.FULL_NAME WITH SYNONYMS=('owner_name'),
  account.company_name AS account.COMPANY_NAME WITH SYNONYMS=('account_name'),
  account.industry AS account.INDUSTRY,
  account.region AS account.REGION,
  account.tier AS account.TIER,
  deal.deal_name AS deal.DEAL_NAME,
  deal.stage_id AS deal.STAGE_ID
)
METRICS (
  contact.contact_count AS COUNT(contact.CONTACT_ID),
  deal.deal_count AS COUNT(deal.DEAL_ID),
  account.total_arr AS SUM(account.ARR),
  deal.total_amount AS SUM(deal.AMOUNT)
)
COMMENT='CRM concrete knowledge-graph semantic view: typed entities + relations';

CREATE OR REPLACE SEMANTIC VIEW CRM_GOVERNANCE_SV
TABLES (
  cls AS ONT_CLASS PRIMARY KEY (CLASS_NAME),
  rel AS ONT_RELATION_DEF PRIMARY KEY (REL_NAME),
  classmap AS ONT_CLASS_MAP,
  relmap AS ONT_REL_MAP,
  rule AS ONT_RULE PRIMARY KEY (RULE_ID)
)
RELATIONSHIPS (
  cm_class AS classmap (CLASS_NAME) REFERENCES cls (CLASS_NAME),
  rm_rel AS relmap (REL_NAME) REFERENCES rel (REL_NAME)
)
DIMENSIONS (
  cls.class_name AS cls.CLASS_NAME WITH SYNONYMS=('class','concept'),
  cls.parent_class_name AS cls.PARENT_CLASS_NAME WITH SYNONYMS=('parent'),
  cls.is_abstract AS cls.IS_ABSTRACT WITH SYNONYMS=('abstract'),
  rel.rel_name AS rel.REL_NAME WITH SYNONYMS=('relation'),
  rel.domain_class AS rel.DOMAIN_CLASS,
  rel.range_class AS rel.RANGE_CLASS,
  rel.inverse_rel_name AS rel.INVERSE_REL_NAME,
  classmap.concrete_view AS classmap.CONCRETE_VIEW,
  classmap.subtype_value AS classmap.SUBTYPE_VALUE
)
METRICS (
  cls.class_count AS COUNT(cls.CLASS_NAME),
  rel.relation_count AS COUNT(rel.REL_NAME)
)
COMMENT='CRM ontology metadata/governance semantic view';
