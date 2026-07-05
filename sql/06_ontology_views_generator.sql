-- =====================================================
-- LAYER 4: ABSTRACT VIEW GENERATOR  (schema CRM_KG)
-- Reads ONT_CLASS_MAP / ONT_REL_MAP and writes the abstract ontology views.
-- Abstract-only (matches the reference + Medium series): concrete types stay as
-- the Layer-3 V_* views; only abstract classes/relations get VW_ONT_* views.
-- Re-run after changing the maps to rebuild the views from data.
--   Classes  -> VW_ONT_PERSON / VW_ONT_COMPANY / VW_ONT_OPPORTUNITY
--   Relations-> VW_ONT_WORKS_FOR / VW_ONT_PARTICIPATES_IN / VW_ONT_AFFILIATED_WITH
-- =====================================================

USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

CREATE OR REPLACE PROCEDURE SP_GENERATE_ONTOLOGY_VIEWS()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  n INT DEFAULT 0;
  -- one row per ABSTRACT class, UNION body of its mapped concrete views
  class_cur CURSOR FOR
    SELECT cm.CLASS_NAME AS cls,
           LISTAGG('SELECT ' || cm.ID_COL || ' AS ID, ''' || cm.SUBTYPE_VALUE
                   || ''' AS SUBTYPE, ''' || cm.CONCRETE_VIEW || ''' AS SRC_VIEW FROM ' || cm.CONCRETE_VIEW,
                   ' UNION ALL ') WITHIN GROUP (ORDER BY cm.CONCRETE_VIEW) AS body
    FROM ONT_CLASS_MAP cm
    JOIN ONT_CLASS oc ON oc.CLASS_NAME = cm.CLASS_NAME AND oc.IS_ABSTRACT = TRUE
    GROUP BY cm.CLASS_NAME;
  -- one row per ABSTRACT relation (domain class is abstract); crd resolves the
  -- concrete subtype classes via VIA_REL_VALUE so SUBJECT/OBJECT_CLASS are exact
  rel_cur CURSOR FOR
    SELECT rm.REL_NAME AS rel,
           LISTAGG('SELECT ' || rm.SRC_COL || ' AS SUBJECT_ID, ''' || crd.DOMAIN_CLASS
                   || ''' AS SUBJECT_CLASS, ' || rm.DST_COL || ' AS OBJECT_ID, ''' || crd.RANGE_CLASS
                   || ''' AS OBJECT_CLASS, ''' || rm.VIA_REL_VALUE || ''' AS VIA_REL, '''
                   || rm.CONCRETE_VIEW || ''' AS SRC_VIEW FROM ' || rm.CONCRETE_VIEW,
                   ' UNION ALL ') WITHIN GROUP (ORDER BY rm.CONCRETE_VIEW) AS body
    FROM ONT_REL_MAP rm
    JOIN ONT_RELATION_DEF ard ON ard.REL_NAME = rm.REL_NAME
    JOIN ONT_CLASS adc ON adc.CLASS_NAME = ard.DOMAIN_CLASS AND adc.IS_ABSTRACT = TRUE
    JOIN ONT_RELATION_DEF crd ON crd.REL_NAME = rm.VIA_REL_VALUE
    GROUP BY rm.REL_NAME;
BEGIN
  FOR r IN class_cur DO
    EXECUTE IMMEDIATE 'CREATE OR REPLACE VIEW VW_ONT_' || UPPER(r.cls) || ' AS ' || r.body;
    n := n + 1;
  END FOR;
  FOR r IN rel_cur DO
    EXECUTE IMMEDIATE 'CREATE OR REPLACE VIEW VW_ONT_' || UPPER(r.rel) || ' AS ' || r.body;
    n := n + 1;
  END FOR;
  RETURN 'Generated ' || n || ' ontology views';
END;
$$;

-- Build them.
CALL SP_GENERATE_ONTOLOGY_VIEWS();
