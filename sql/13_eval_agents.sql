-- =====================================================
-- EVAL AGENTS  — two Snowflake Intelligence agents for the A-vs-B comparison.
-- Each agent has EXACTLY ONE tool over ONE semantic view (no tool-choice
-- confound) and IDENTICAL instructions (prompt parity). The only variable is
-- which semantic layer it queries:
--   CRM_EVAL_BASELINE_AGENT  -> CRM_BASELINE_SV  (typed "normal" layer)
--   CRM_EVAL_ONTOLOGY_AGENT  -> CRM_ONTOLOGY_SV  (ontology concept layer)
-- Both over the SAME synthetic data (CRM_KG_SYNTH). Ask them the same questions
-- in Snowflake Intelligence; capture each one's generated SQL; score recall.
-- =====================================================

CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.CRM_EVAL_BASELINE_AGENT
WITH PROFILE='{"display_name":"CRM Eval - Baseline (typed layer)"}'
COMMENT='A-vs-B eval: agent over the typed/concrete semantic layer (CRM_BASELINE_SV).'
FROM SPECIFICATION $$
{
  "models": {"orchestration": "auto"},
  "instructions": {
    "response": "Answer the question directly from the data. Return the rows that answer it; use a table for multi-row results. Do not fabricate.",
    "orchestration": "You are a CRM data analyst. Answer the user's question by querying the available semantic model and returning the rows that answer it.",
    "sample_questions": [
      {"question": "Who are all the people connected to account Example Corp?"}
    ]
  },
  "tools": [
    {"tool_spec": {"type": "cortex_analyst_text_to_sql", "name": "query_crm", "description": "Query the CRM semantic model."}}
  ],
  "tool_resources": {
    "query_crm": {"semantic_view": "ONTOLOGY_DB.CRM_KG_SYNTH.CRM_BASELINE_SV", "execution_environment": {"type": "warehouse", "warehouse": "DBT", "query_timeout": 299}}
  }
}
$$;

CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.CRM_EVAL_ONTOLOGY_AGENT
WITH PROFILE='{"display_name":"CRM Eval - Ontology (concept layer)"}'
COMMENT='A-vs-B eval: agent over the ontology semantic layer (CRM_ONTOLOGY_SV).'
FROM SPECIFICATION $$
{
  "models": {"orchestration": "auto"},
  "instructions": {
    "response": "Answer the question directly from the data. Return the rows that answer it; use a table for multi-row results. Do not fabricate.",
    "orchestration": "You are a CRM data analyst. Answer the user's question by querying the available semantic model and returning the rows that answer it.",
    "sample_questions": [
      {"question": "Who are all the people connected to account Example Corp?"}
    ]
  },
  "tools": [
    {"tool_spec": {"type": "cortex_analyst_text_to_sql", "name": "query_crm", "description": "Query the CRM semantic model."}}
  ],
  "tool_resources": {
    "query_crm": {"semantic_view": "ONTOLOGY_DB.CRM_KG_SYNTH.CRM_ONTOLOGY_SV", "execution_environment": {"type": "warehouse", "warehouse": "DBT", "query_timeout": 299}}
  }
}
$$;
