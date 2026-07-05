-- =====================================================
-- LAYER 2: ONTOLOGY METADATA + SEED  (schema CRM_KG)
-- The model described AS DATA. Classes, relations, properties, and the
-- abstract->concrete MAPS that the Layer-4 generator reads to build the
-- abstract views. Plus inference rules. Mirrors the reference ONT_* tables.
-- CREATE OR REPLACE = idempotent config rebuild. Ontology name: CRM_V1.
-- =====================================================

USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

-- ---------- TABLES ----------
CREATE OR REPLACE TABLE ONT_ONTOLOGY (
    ONTOLOGY_NAME STRING PRIMARY KEY, DESCRIPTION STRING, VERSION STRING,
    DEFAULT_SCHEMA STRING, CREATED_BY STRING,
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(), IS_ACTIVE BOOLEAN DEFAULT TRUE);

CREATE OR REPLACE TABLE ONT_CLASS (
    CLASS_NAME STRING PRIMARY KEY, PARENT_CLASS_NAME STRING, IS_ABSTRACT BOOLEAN DEFAULT FALSE,
    DESCRIPTION STRING, ONTOLOGY_NAME STRING, TYPE_CLASS STRING, STATUS STRING DEFAULT 'ACTIVE',
    TS_CREATED TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP());

CREATE OR REPLACE TABLE ONT_RELATION_DEF (
    REL_NAME STRING PRIMARY KEY, DOMAIN_CLASS STRING, RANGE_CLASS STRING, CARDINALITY STRING,
    IS_HIERARCHICAL BOOLEAN DEFAULT FALSE, INVERSE_REL_NAME STRING, DESCRIPTION STRING,
    ONTOLOGY_NAME STRING, STATUS STRING DEFAULT 'ACTIVE', RENDER_HINT STRING);

CREATE OR REPLACE TABLE ONT_PROPERTY (
    CLASS_NAME STRING, PROP_NAME STRING, DATA_TYPE STRING, SHARED_PROP_NAME STRING,
    IS_REQUIRED BOOLEAN DEFAULT FALSE, IS_INDEXED BOOLEAN DEFAULT FALSE, DESCRIPTION STRING,
    PRIMARY KEY (CLASS_NAME, PROP_NAME));

CREATE OR REPLACE TABLE ONT_CLASS_MAP (
    CLASS_NAME STRING, CONCRETE_VIEW STRING, ID_COL STRING DEFAULT 'NODE_ID',
    SUBTYPE_VALUE STRING, PRIMARY KEY (CLASS_NAME, CONCRETE_VIEW));

CREATE OR REPLACE TABLE ONT_REL_MAP (
    REL_NAME STRING, CONCRETE_VIEW STRING, SRC_COL STRING, DST_COL STRING,
    PROPS_COL STRING DEFAULT 'PROPS', VIA_REL_VALUE STRING, PRIMARY KEY (REL_NAME, CONCRETE_VIEW));

CREATE OR REPLACE TABLE ONT_RULE (
    RULE_ID STRING PRIMARY KEY, RULE_KIND STRING, TARGET_REL STRING, SOURCE_REL_1 STRING,
    SOURCE_REL_2 STRING, INVERSE_OF STRING, DESCRIPTION STRING, IS_ENABLED BOOLEAN DEFAULT TRUE,
    TS_CREATED TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP());

CREATE OR REPLACE TABLE REL_EDGE_INFERRED (
    REL_NAME STRING, SRC_ID STRING, DST_ID STRING, INFERENCE_KIND STRING, RULE_ID STRING,
    WEIGHT FLOAT DEFAULT 1.0, COMPUTED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP());

-- ---------- SEED: CRM_V1 ----------
INSERT INTO ONT_ONTOLOGY (ONTOLOGY_NAME, DESCRIPTION, VERSION, DEFAULT_SCHEMA, CREATED_BY) VALUES
('CRM_V1','CRM ontology - HubSpot port of the soccer demo','1.0.0','CRM_KG','david');

-- Abstract + concrete classes
INSERT INTO ONT_CLASS (CLASS_NAME, PARENT_CLASS_NAME, IS_ABSTRACT, DESCRIPTION, ONTOLOGY_NAME, TYPE_CLASS, STATUS) VALUES
('Thing',       NULL,         TRUE,  'Root class',                 'CRM_V1','ABSTRACT','ACTIVE'),
('Person',      'Thing',      TRUE,  'Any human individual',       'CRM_V1','ABSTRACT','ACTIVE'),
('Company',     'Thing',      TRUE,  'Any organization',           'CRM_V1','ABSTRACT','ACTIVE'),
('Opportunity', 'Thing',      TRUE,  'A sales opportunity/event',  'CRM_V1','ABSTRACT','ACTIVE'),
('Contact',     'Person',     FALSE, 'External person in HubSpot',  'CRM_V1','OPERATIONAL','ACTIVE'),
('TeamMember',  'Person',     FALSE, 'Internal owner/rep',         'CRM_V1','OPERATIONAL','ACTIVE'),
('Account',     'Company',    FALSE, 'HubSpot company',            'CRM_V1','OPERATIONAL','ACTIVE'),
('Deal',        'Opportunity',FALSE, 'HubSpot deal',               'CRM_V1','OPERATIONAL','ACTIVE');

-- Relations: abstract then concrete
INSERT INTO ONT_RELATION_DEF (REL_NAME, DOMAIN_CLASS, RANGE_CLASS, CARDINALITY, IS_HIERARCHICAL, INVERSE_REL_NAME, DESCRIPTION, ONTOLOGY_NAME, STATUS, RENDER_HINT) VALUES
('works_for',       'Person','Company',    'N:1',FALSE,'employs',        'Person works for a company',        'CRM_V1','ACTIVE','directed'),
('participates_in', 'Person','Opportunity','N:N',FALSE,'has_participant','Person participates in a deal',     'CRM_V1','ACTIVE','directed'),
('affiliated_with', 'Company','Opportunity','N:N',FALSE,'involves',      'Company affiliated with a deal',    'CRM_V1','ACTIVE','directed'),
('belongs_to',      'Contact','Account',   'N:1',FALSE,'has_contact',    'Contact belongs to an account',     'CRM_V1','ACTIVE','directed'),
('manages',         'TeamMember','Account','N:1',FALSE,'managed_by',     'Owner manages an account',          'CRM_V1','ACTIVE','directed'),
('involved_in',     'Contact','Deal',      'N:N',FALSE,'has_participant','Contact involved in a deal',        'CRM_V1','ACTIVE','directed'),
('owns',            'TeamMember','Deal',   '1:N',FALSE,'owned_by',       'Owner owns a deal',                 'CRM_V1','ACTIVE','directed'),
('concerns',        'Account','Deal',      'N:N',FALSE,'involves',       'Account is concerned in a deal',    'CRM_V1','ACTIVE','directed');

-- Properties (subset, for semantic models / governance)
INSERT INTO ONT_PROPERTY (CLASS_NAME, PROP_NAME, DATA_TYPE, IS_REQUIRED, IS_INDEXED, DESCRIPTION) VALUES
('Person','name','STRING',TRUE,TRUE,'Full name'),
('Person','email','STRING',FALSE,TRUE,'Email address'),
('Contact','lifecycle_stage','STRING',FALSE,TRUE,'HubSpot lifecycle stage'),
('Contact','lead_source','STRING',FALSE,FALSE,'Acquisition source'),
('Contact','last_contacted','STRING',FALSE,FALSE,'Last contacted timestamp'),
('Contact','job_title','STRING',FALSE,FALSE,'Job title'),
('TeamMember','is_active','BOOLEAN',FALSE,FALSE,'Active owner flag'),
('Account','name','STRING',TRUE,TRUE,'Company name'),
('Account','domain','STRING',FALSE,TRUE,'Web domain'),
('Account','industry','STRING',FALSE,TRUE,'Industry'),
('Account','region','STRING',FALSE,TRUE,'Country/region'),
('Account','arr','NUMBER',FALSE,FALSE,'Annual revenue'),
('Account','tier','STRING',FALSE,FALSE,'Employee-range tier'),
('Deal','amount','NUMBER',FALSE,FALSE,'Deal amount'),
('Deal','stage_id','STRING',FALSE,TRUE,'Pipeline stage'),
('Deal','is_closed','BOOLEAN',FALSE,FALSE,'Closed flag'),
('Deal','close_date','STRING',FALSE,FALSE,'Close date');

-- Class maps: concrete self-maps + abstract roll-ups (ID_COL matches each view)
INSERT INTO ONT_CLASS_MAP (CLASS_NAME, CONCRETE_VIEW, ID_COL, SUBTYPE_VALUE) VALUES
('Contact',    'V_CONTACT',    'CONTACT_ID',    'Contact'),
('TeamMember', 'V_TEAMMEMBER', 'TEAMMEMBER_ID', 'TeamMember'),
('Account',    'V_ACCOUNT',    'ACCOUNT_ID',    'Account'),
('Deal',       'V_DEAL',       'DEAL_ID',       'Deal'),
('Person',     'V_CONTACT',    'CONTACT_ID',    'Contact'),
('Person',     'V_TEAMMEMBER', 'TEAMMEMBER_ID', 'TeamMember'),
('Company',    'V_ACCOUNT',    'ACCOUNT_ID',    'Account'),
('Opportunity','V_DEAL',       'DEAL_ID',       'Deal');

-- Relation maps: concrete self + abstract roll-ups
INSERT INTO ONT_REL_MAP (REL_NAME, CONCRETE_VIEW, SRC_COL, DST_COL, PROPS_COL, VIA_REL_VALUE) VALUES
('belongs_to',      'V_BELONGS_TO', 'CONTACT_ID',   'ACCOUNT_ID','PROPS','belongs_to'),
('manages',         'V_MANAGES',    'TEAMMEMBER_ID','ACCOUNT_ID','PROPS','manages'),
('involved_in',     'V_INVOLVED_IN','CONTACT_ID',   'DEAL_ID',   'PROPS','involved_in'),
('owns',            'V_OWNS',       'TEAMMEMBER_ID','DEAL_ID',   'PROPS','owns'),
('concerns',        'V_CONCERNS',   'ACCOUNT_ID',   'DEAL_ID',   'PROPS','concerns'),
('works_for',       'V_BELONGS_TO', 'CONTACT_ID',   'ACCOUNT_ID','PROPS','belongs_to'),
('works_for',       'V_MANAGES',    'TEAMMEMBER_ID','ACCOUNT_ID','PROPS','manages'),
('participates_in', 'V_INVOLVED_IN','CONTACT_ID',   'DEAL_ID',   'PROPS','involved_in'),
('participates_in', 'V_OWNS',       'TEAMMEMBER_ID','DEAL_ID',   'PROPS','owns'),
('affiliated_with', 'V_CONCERNS',   'ACCOUNT_ID',   'DEAL_ID',   'PROPS','concerns');

-- Inference rules (inverse relations -> REL_EDGE_INFERRED in Layer 5)
INSERT INTO ONT_RULE (RULE_ID, RULE_KIND, TARGET_REL, INVERSE_OF, DESCRIPTION) VALUES
('INV_BELONGS_TO','INVERSE','has_contact',   'belongs_to','Account has_contact Contact'),
('INV_MANAGES',   'INVERSE','managed_by',    'manages',   'Account managed_by Owner'),
('INV_INVOLVED',  'INVERSE','has_participant','involved_in','Deal has_participant Contact'),
('INV_OWNS',      'INVERSE','owned_by',      'owns',      'Deal owned_by Owner'),
('INV_CONCERNS',  'INVERSE','involves',      'concerns',  'Deal involves Account');
