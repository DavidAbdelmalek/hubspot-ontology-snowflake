-- =====================================================
-- LAYER 5 (engine): INFERENCE PROCEDURES  (schema CRM_KG)
-- Derives new edges from existing ones using the rules in ONT_RULE.
-- Phase 1 = INVERSE rules only: for each rule, flip SRC/DST of the source
-- edge type and store under the inverse name in REL_EDGE_INFERRED.
--   e.g. belongs_to (Contact->Account)  =>  has_contact (Account->Contact)
-- Re-runnable: truncates REL_EDGE_INFERRED, then re-derives.
-- (Transitive/property-chain rules can be added here later, same pattern.)
-- =====================================================

USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

CREATE OR REPLACE PROCEDURE SP_RUN_ONTOLOGY_INFERENCE()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  cnt INT DEFAULT 0;
  -- every enabled inverse rule: TARGET_REL is the new name, INVERSE_OF is the source
  cur CURSOR FOR
    SELECT RULE_ID, TARGET_REL, INVERSE_OF
    FROM ONT_RULE
    WHERE RULE_KIND = 'INVERSE' AND IS_ENABLED = TRUE;
BEGIN
  TRUNCATE TABLE REL_EDGE_INFERRED;
  FOR r IN cur DO
    EXECUTE IMMEDIATE
      'INSERT INTO REL_EDGE_INFERRED (REL_NAME, SRC_ID, DST_ID, INFERENCE_KIND, RULE_ID, WEIGHT) '
      || 'SELECT ''' || r.TARGET_REL || ''', DST_ID, SRC_ID, ''INVERSE'', ''' || r.RULE_ID || ''', WEIGHT '
      || 'FROM KG_EDGE WHERE EDGE_TYPE = ''' || UPPER(r.INVERSE_OF) || '''';
    cnt := cnt + SQLROWCOUNT;
  END FOR;
  RETURN 'Inferred ' || cnt || ' inverse edges';
END;
$$;

CALL SP_RUN_ONTOLOGY_INFERENCE();
