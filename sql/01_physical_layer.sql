-- =====================================================
-- LAYER 1: PHYSICAL STORAGE  (CRM knowledge graph)
-- Universal node + edge model. One table holds every entity type,
-- one holds every relationship type. Type-specific fields go in PROPS.
-- Port of Snowflake-Labs/ontology-on-snowflake (soccer -> CRM).
-- =====================================================

USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

-- -----------------------------------------------------
-- KG_NODE: all entities.
-- NODE_TYPE in: CONTACT | TEAMMEMBER | ACCOUNT | DEAL | EMAIL | MEETING | CALL
--   (CONTACT/TEAMMEMBER -> Person; ACCOUNT -> Company; DEAL -> Opportunity;
--    EMAIL/MEETING/CALL -> Engagement)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS KG_NODE (
    NODE_ID      STRING          NOT NULL,        -- stable global id, e.g. 'CONTACT:12345'
    NODE_TYPE    STRING          NOT NULL,        -- discriminator (see above)
    NAME         STRING,                          -- common display name
    PROPS        VARIANT,                         -- type-specific JSON properties
    TS_INGESTED  TIMESTAMP_NTZ   DEFAULT CURRENT_TIMESTAMP(),
    CONSTRAINT PK_KG_NODE PRIMARY KEY (NODE_ID)
)
CLUSTER BY (NODE_TYPE);

COMMENT ON TABLE KG_NODE IS 'All CRM entities (contacts, owners, accounts, deals, engagements). Polymorphic via NODE_TYPE + PROPS VARIANT.';

-- -----------------------------------------------------
-- KG_EDGE: all relationships, time-bounded where relevant.
-- EDGE_TYPE in: BELONGS_TO | MANAGES | OWNS | INVOLVED_IN | CONCERNS
--   | REGARDING | PERFORMED_BY | INTERACTS_WITH (derived)
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS KG_EDGE (
    EDGE_ID          STRING          NOT NULL,      -- hash/concat of (src,dst,type,start)
    SRC_ID           STRING          NOT NULL,
    DST_ID           STRING          NOT NULL,
    EDGE_TYPE        STRING          NOT NULL,      -- discriminator (see above)
    WEIGHT           FLOAT           DEFAULT 1.0,   -- for graph algorithms / inference
    PROPS            VARIANT,                       -- edge-specific properties
    EFFECTIVE_START  DATE,                          -- temporal validity start
    EFFECTIVE_END    DATE,                          -- temporal validity end (NULL = current)
    TS_INGESTED      TIMESTAMP_NTZ   DEFAULT CURRENT_TIMESTAMP(),
    CONSTRAINT PK_KG_EDGE PRIMARY KEY (EDGE_ID)
)
CLUSTER BY (EDGE_TYPE, SRC_ID, DST_ID);

COMMENT ON TABLE KG_EDGE IS 'All CRM relationships between nodes; time-bounded where relevant. Polymorphic via EDGE_TYPE + PROPS.';
