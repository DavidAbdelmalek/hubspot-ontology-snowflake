-- =====================================================
-- REAL-DATA LOAD  (Phase 1 core, private validation only)
-- Loads KG_NODE / KG_EDGE from CRM_SRC views (real LZ.HUBSPOT data).
-- Faithful soccer port: Contact/TeamMember/Account/Deal +
-- belongs_to / manages / involved_in / owns / concerns(Account->Deal).
-- Engagement + regarding + interacts_with = Phase 2 (separate load).
--
-- Truncate-and-reload = idempotent. Edges join KG_NODE twice so dangling
-- endpoints are dropped (referential integrity).
-- CONFIDENTIAL: real data, private ONTOLOGY_DB only. Nothing committed/public.
-- NODE_ID convention: '<TYPE>:'<id>  e.g. 'CONTACT:12345'.
-- =====================================================

USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

TRUNCATE TABLE KG_NODE;
TRUNCATE TABLE KG_EDGE;

-- ---------- NODES (Person: Contact+TeamMember; Company: Account; Opportunity: Deal) ----------

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'CONTACT:'||CONTACT_ID::STRING, 'CONTACT', NULLIF(FULL_NAME,''),
       OBJECT_CONSTRUCT('email',EMAIL,'lifecycle_stage',LIFECYCLE_STAGE,'lead_source',LEAD_SOURCE,
                        'last_contacted',LAST_CONTACTED,'job_title',JOB_TITLE,'create_date',CREATE_DATE,
                        'owner_id',OWNER_ID,'associated_company_id',ASSOCIATED_COMPANY_ID)
FROM CRM_SRC.V_SRC_CONTACT;

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'TEAMMEMBER:'||OWNER_ID::STRING, 'TEAMMEMBER', NULLIF(FULL_NAME,''),
       OBJECT_CONSTRUCT('email',EMAIL,'is_active',IS_ACTIVE,'create_date',CREATE_DATE)
FROM CRM_SRC.V_SRC_OWNER;

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'ACCOUNT:'||COMPANY_ID::STRING, 'ACCOUNT', COMPANY_NAME,
       OBJECT_CONSTRUCT('domain',DOMAIN,'industry',INDUSTRY,'region',REGION,'arr',ARR,'tier',TIER,
                        'lifecycle_stage',LIFECYCLE_STAGE,'create_date',CREATE_DATE,'owner_id',OWNER_ID)
FROM CRM_SRC.V_SRC_ACCOUNT;

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'DEAL:'||DEAL_ID::STRING, 'DEAL', DEAL_NAME,
       OBJECT_CONSTRUCT('amount',AMOUNT,'arr',ARR,'stage_id',STAGE_ID,'deal_type',DEAL_TYPE,
                        'is_closed',IS_CLOSED,'close_date',CLOSE_DATE,'create_date',CREATE_DATE,'owner_id',OWNER_ID)
FROM CRM_SRC.V_SRC_DEAL;

-- ---------- EDGES ----------

-- belongs_to : Contact -> Account
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'BELONGS_TO:'||sn.NODE_ID||'->'||dn.NODE_ID, sn.NODE_ID, dn.NODE_ID, 'BELONGS_TO'
FROM CRM_SRC.V_SRC_BELONGS_TO e
JOIN KG_NODE sn ON sn.NODE_ID='CONTACT:'||e.CONTACT_ID::STRING
JOIN KG_NODE dn ON dn.NODE_ID='ACCOUNT:'||e.COMPANY_ID::STRING;

-- manages : TeamMember -> Account
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'MANAGES:'||sn.NODE_ID||'->'||dn.NODE_ID, sn.NODE_ID, dn.NODE_ID, 'MANAGES'
FROM CRM_SRC.V_SRC_MANAGES e
JOIN KG_NODE sn ON sn.NODE_ID='TEAMMEMBER:'||e.OWNER_ID::STRING
JOIN KG_NODE dn ON dn.NODE_ID='ACCOUNT:'||e.COMPANY_ID::STRING;

-- involved_in : Contact -> Deal
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'INVOLVED_IN:'||sn.NODE_ID||'->'||dn.NODE_ID, sn.NODE_ID, dn.NODE_ID, 'INVOLVED_IN'
FROM CRM_SRC.V_SRC_INVOLVED_IN e
JOIN KG_NODE sn ON sn.NODE_ID='CONTACT:'||e.CONTACT_ID::STRING
JOIN KG_NODE dn ON dn.NODE_ID='DEAL:'||e.DEAL_ID::STRING;

-- owns : TeamMember -> Deal
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'OWNS:'||sn.NODE_ID||'->'||dn.NODE_ID, sn.NODE_ID, dn.NODE_ID, 'OWNS'
FROM CRM_SRC.V_SRC_OWNS e
JOIN KG_NODE sn ON sn.NODE_ID='TEAMMEMBER:'||e.OWNER_ID::STRING
JOIN KG_NODE dn ON dn.NODE_ID='DEAL:'||e.DEAL_ID::STRING;

-- concerns : Account -> Deal   (Organization -> Event direction, mirrors HOME/AWAY_TEAM)
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'CONCERNS:'||sn.NODE_ID||'->'||dn.NODE_ID, sn.NODE_ID, dn.NODE_ID, 'CONCERNS'
FROM CRM_SRC.V_SRC_CONCERNS e
JOIN KG_NODE sn ON sn.NODE_ID='ACCOUNT:'||e.COMPANY_ID::STRING
JOIN KG_NODE dn ON dn.NODE_ID='DEAL:'||e.DEAL_ID::STRING;
