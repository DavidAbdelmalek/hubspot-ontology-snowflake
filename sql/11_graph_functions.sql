-- =====================================================
-- GRAPH FUNCTIONS  (schema CRM_KG)  — for the CRM_GRAPH_AGENT
-- Traversal over the interacts_with graph (people linked by shared engagements)
-- + belongs_to (people at accounts). These answer questions a plain text-to-SQL
-- agent cannot: multi-hop shortest paths, warm-intro chains, network hubs.
-- BFS via recursive CTE, depth-capped at 5 hops, cycle-guarded with the path array.
-- =====================================================
USE DATABASE ONTOLOGY_DB;
USE SCHEMA CRM_KG;

-- Shortest path between two contacts over interacts_with (undirected).
CREATE OR REPLACE FUNCTION F_INTERACTS_PATH(SRC STRING, DST STRING)
RETURNS TABLE (HOPS INT, PATH ARRAY)
AS
$$
WITH RECURSIVE e AS (
  SELECT SRC_ID a, DST_ID b FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH'
  UNION ALL
  SELECT DST_ID a, SRC_ID b FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH'
),
walk AS (
  SELECT SRC AS node, ARRAY_CONSTRUCT(SRC) AS path, 0 AS hops
  UNION ALL
  SELECT e.b, ARRAY_APPEND(w.path, e.b), w.hops+1
  FROM walk w JOIN e ON e.a = w.node
  WHERE w.hops < 5 AND w.node <> DST AND NOT ARRAY_CONTAINS(e.b::VARIANT, w.path)
)
SELECT hops, path FROM walk WHERE node = DST ORDER BY hops LIMIT 1
$$;

-- Warm intro: shortest interacts_with chain from a contact to the nearest
-- person who belongs_to a target account.
CREATE OR REPLACE FUNCTION F_WARM_INTRO(FROM_C STRING, ACCT STRING)
RETURNS TABLE (HOPS INT, TARGET STRING, PATH ARRAY)
AS
$$
WITH RECURSIVE e AS (
  SELECT SRC_ID a, DST_ID b FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH'
  UNION ALL
  SELECT DST_ID a, SRC_ID b FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH'
),
tgt AS (SELECT SRC_ID c FROM KG_EDGE WHERE EDGE_TYPE='BELONGS_TO' AND DST_ID=ACCT),
walk AS (
  SELECT FROM_C AS node, ARRAY_CONSTRUCT(FROM_C) AS path, 0 AS hops
  UNION ALL
  SELECT e.b, ARRAY_APPEND(w.path, e.b), w.hops+1
  FROM walk w JOIN e ON e.a = w.node
  WHERE w.hops < 5 AND NOT ARRAY_CONTAINS(e.b::VARIANT, w.path)
    AND w.node NOT IN (SELECT c FROM tgt)
)
SELECT hops, node AS target, path FROM walk
WHERE node IN (SELECT c FROM tgt) AND node <> FROM_C
ORDER BY hops LIMIT 1
$$;

-- Top connectors: N most-connected contacts (degree centrality on interacts_with).
CREATE OR REPLACE FUNCTION F_TOP_CONNECTORS(N INT)
RETURNS TABLE (CONTACT STRING, DEGREE INT)
AS
$$
SELECT contact, degree FROM (
  SELECT node AS contact, COUNT(*) AS degree,
         ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rn
  FROM (
    SELECT SRC_ID node FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH'
    UNION ALL
    SELECT DST_ID node FROM KG_EDGE WHERE EDGE_TYPE='INTERACTS_WITH')
  GROUP BY node)
WHERE rn <= N
$$;
