-- =====================================================
-- CRM ONTOLOGY ON SNOWFLAKE — SETUP  (Layer 0)
-- Creates the database + schema for the CRM knowledge graph.
-- Port of Snowflake-Labs/ontology-on-snowflake (soccer -> CRM).
--
-- Idempotent + NON-destructive: uses IF NOT EXISTS so re-running
-- this script never drops existing objects/data. (The reference repo
-- uses CREATE OR REPLACE DATABASE, which would wipe everything.)
-- =====================================================

-- Warehouse for running the build (from .mcp.json env).
USE WAREHOUSE DBT;

-- Database. Override the name here if you prefer to nest inside DEV_DAB.
CREATE DATABASE IF NOT EXISTS ONTOLOGY_DB;
USE DATABASE ONTOLOGY_DB;

-- Schema for the CRM knowledge graph + ontology metadata.
CREATE SCHEMA IF NOT EXISTS CRM_KG;
USE SCHEMA CRM_KG;

COMMENT ON DATABASE ONTOLOGY_DB IS 'Ontology on Snowflake - CRM Knowledge Graph';
COMMENT ON SCHEMA CRM_KG IS 'CRM knowledge graph (KG_NODE/KG_EDGE) + ontology metadata layer';

-- Sanity check: confirm context.
SELECT CURRENT_DATABASE() AS db, CURRENT_SCHEMA() AS schema, CURRENT_WAREHOUSE() AS wh, CURRENT_ROLE() AS role;
