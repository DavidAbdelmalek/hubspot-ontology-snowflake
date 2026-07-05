-- =====================================================
-- SYNTHETIC DATA  (schema CRM_KG_SYNTH)  — PUBLIC / SHIPPABLE
-- Fake contacts/owners/accounts/deals + edges, generated with SQL. NO real
-- data. This is what powers public screenshots and the repo demo.
-- Same architecture as the real build (CRM_KG); only the data differs.
--
-- v2 (boosted): larger volume + SKEWED distribution + one HERO account
-- (ACCOUNT:0) that spans all 4 "connected person" routes with non-trivial
-- counts, including people reachable ONLY via deals. This is what makes the
-- A-vs-B recall comparison visceral instead of flat. Reproducible: every
-- random assignment is seeded (RANDOM(<seed>)), so re-running yields the same
-- graph.
--
-- Volume: 30 owners, 50 accounts, 400 contacts, 150 deals.
-- HERO = ACCOUNT:0:
--   route 1 belongs_to   : contacts 0..29           (30 direct contacts)
--   route 2 manages      : TEAMMEMBER:5             (1 owner)
--   route 3 involved_in  : contacts 200..229 via    (30 deal-only contacts)
--                          hero deals 0..14
--   route 4 owns         : TEAMMEMBER:6,7,8 via      (3 deal-only owners)
--                          hero deals 0..14
--   => ~64 people connected, ~33 reachable ONLY through deals.
--
-- Rebuild order in this schema: this file (tables + data), then the views in
-- sql/04..07 already exist over these tables and pick up new data live.
-- =====================================================

CREATE SCHEMA IF NOT EXISTS ONTOLOGY_DB.CRM_KG_SYNTH;
USE SCHEMA ONTOLOGY_DB.CRM_KG_SYNTH;

CREATE OR REPLACE TABLE KG_NODE (
    NODE_ID STRING NOT NULL, NODE_TYPE STRING NOT NULL, NAME STRING, PROPS VARIANT,
    TS_INGESTED TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(), CONSTRAINT PK_KG_NODE PRIMARY KEY (NODE_ID))
CLUSTER BY (NODE_TYPE);

CREATE OR REPLACE TABLE KG_EDGE (
    EDGE_ID STRING NOT NULL, SRC_ID STRING NOT NULL, DST_ID STRING NOT NULL, EDGE_TYPE STRING NOT NULL,
    WEIGHT FLOAT DEFAULT 1.0, PROPS VARIANT, EFFECTIVE_START DATE, EFFECTIVE_END DATE,
    TS_INGESTED TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(), CONSTRAINT PK_KG_EDGE PRIMARY KEY (EDGE_ID))
CLUSTER BY (EDGE_TYPE, SRC_ID, DST_ID);

-- ---------- NODES ----------
INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'TEAMMEMBER:'||i,'TEAMMEMBER',fn||' '||ln,
       OBJECT_CONSTRUCT('email',LOWER(fn||'.'||ln||i)||'@ourco.example','is_active',TRUE)
FROM (SELECT i,
  GET(ARRAY_CONSTRUCT('Alex','Sam','Jordan','Taylor','Chris','Pat','Robin','Morgan','Casey','Jamie','Lee','Drew','Quinn','Avery','Riley'),MOD(i,15))::STRING fn,
  GET(ARRAY_CONSTRUCT('Smith','Jones','Brown','Garcia','Mueller','Rossi','Dubois','Khan','Park','Novak','Silva','Weber','Costa','Roy','Bauer'),MOD(i*7+3,15))::STRING ln
  FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>30))));

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'ACCOUNT:'||i,'ACCOUNT',nm,
       OBJECT_CONSTRUCT('domain',LOWER(REPLACE(nm,' ',''))||'.example','industry',ind,'region',reg,
                        'arr',UNIFORM(50000,5000000,RANDOM(201)),'tier',tier,'lifecycle_stage','customer')
FROM (SELECT i,
  CASE WHEN i=0 THEN 'Example Corp'   -- hero account, dummy name for the demo
       ELSE GET(ARRAY_CONSTRUCT('Example1','Example2','Example3','Example4','Example5','Example6','Example7','Example8','Example9','Example10','Example11','Example12','Example13','Example14','Example15'),MOD(i,15))::STRING
         ||' '||GET(ARRAY_CONSTRUCT('GmbH','AG','Inc','Labs','Group','Systems','Co','Partners'),MOD(i,8))::STRING END nm,
  GET(ARRAY_CONSTRUCT('Software','Manufacturing','Retail','Finance','Healthcare','Logistics','Energy','Media'),MOD(i,8))::STRING ind,
  GET(ARRAY_CONSTRUCT('DACH','Benelux','Nordics','UK','France','Iberia'),MOD(i,6))::STRING reg,
  GET(ARRAY_CONSTRUCT('SMB','Mid-Market','Enterprise'),MOD(i,3))::STRING tier
  FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>50))));

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'CONTACT:'||i,'CONTACT',fn||' '||ln,
       OBJECT_CONSTRUCT('email',LOWER(fn||'.'||ln||i)||'@'||dom,'lifecycle_stage',ls,'lead_source',src,
                        'job_title',jt,'owner_id','TEAMMEMBER:'||MOD(i,30))
FROM (SELECT i,
  GET(ARRAY_CONSTRUCT('Anna','Ben','Carla','David','Eva','Felix','Greta','Hugo','Ines','Jan','Klara','Liam','Mia','Noah','Olivia','Paul','Rosa','Tom','Uma','Vera'),MOD(i,20))::STRING fn,
  -- last-name index = MOD(FLOOR(i/20) + 13*MOD(i,20), 20). Still a bijection over
  -- i=0..399 → every contact gets a UNIQUE full name (400 distinct), but 13 is coprime
  -- to 20 so surnames SCATTER across sequential IDs (the hero account's contacts 0..29
  -- get varied surnames, not all "Becker/Clark"). (Old MOD(i*3+5,20) collided i and
  -- i+20; plain FLOOR(i/20) was unique but clustered surnames by ID block.)
  GET(ARRAY_CONSTRUCT('Becker','Clark','Diaz','Evans','Fischer','Greco','Horvat','Ibrahim','Jensen','Kovac','Lopez','Meyer','Nair','Olsen','Petrov','Reed','Schulz','Tanaka','Ulrich','Vogel'),MOD(FLOOR(i/20)+13*MOD(i,20),20))::STRING ln,
  GET(ARRAY_CONSTRUCT('example1.example','example2.example','example3.example','example4.example','example5.example'),MOD(i,5))::STRING dom,
  GET(ARRAY_CONSTRUCT('lead','marketingqualifiedlead','salesqualifiedlead','opportunity','customer'),MOD(i,5))::STRING ls,
  GET(ARRAY_CONSTRUCT('organic','paid_social','referral','event','webinar','outbound'),MOD(i,6))::STRING src,
  GET(ARRAY_CONSTRUCT('Analyst','Manager','Director','VP','Head of Data','Engineer','Consultant'),MOD(i,7))::STRING jt
  FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>400))));

INSERT INTO KG_NODE (NODE_ID, NODE_TYPE, NAME, PROPS)
SELECT 'DEAL:'||i,'DEAL',prod||' - '||GET(ARRAY_CONSTRUCT('Example1','Example2','Example3','Example4','Example5','Example6','Example7','Example8','Example9','Example10','Example11','Example12','Example13','Example14','Example15'),MOD(i,15))::STRING,
       OBJECT_CONSTRUCT('amount',UNIFORM(1000,200000,RANDOM(202)),'stage_id',stage,'is_closed',(MOD(i,3)=0),'deal_type',dt,'owner_id','TEAMMEMBER:'||MOD(i,30))
FROM (SELECT i,
  GET(ARRAY_CONSTRUCT('Data Platform','BI Rollout','ML Pilot','Migration','Support Renewal','Analytics POC'),MOD(i,6))::STRING prod,
  GET(ARRAY_CONSTRUCT('appointmentscheduled','qualifiedtobuy','presentationscheduled','decisionmakerboughtin','closedwon','closedlost'),MOD(i,6))::STRING stage,
  GET(ARRAY_CONSTRUCT('newbusiness','existingbusiness','renewal'),MOD(i,3))::STRING dt
  FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>150))));

-- ---------- EDGES ----------
-- route 1: BELONGS_TO (contact -> account). Hero ACCOUNT:0 gets contacts 0..29;
-- the rest are spread (seeded-random) across accounts 1..49 -> realistic skew.
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'BELONGS_TO:CONTACT:'||i, 'CONTACT:'||i,
       'ACCOUNT:'||(CASE WHEN i<30 THEN 0 ELSE 1+UNIFORM(0,48,RANDOM(101)) END),'BELONGS_TO'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>400)));

-- route 2: MANAGES (teammember -> account). Hero ACCOUNT:0 managed by TEAMMEMBER:5.
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'MANAGES:ACCOUNT:'||i, 'TEAMMEMBER:'||(CASE WHEN i=0 THEN 5 ELSE MOD(i,30) END),
       'ACCOUNT:'||i,'MANAGES'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>50)));

-- CONCERNS (account -> deal). Hero ACCOUNT:0 gets deals 0..14; rest seeded-random.
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'CONCERNS:DEAL:'||i, 'ACCOUNT:'||(CASE WHEN i<15 THEN 0 ELSE 1+UNIFORM(0,48,RANDOM(102)) END),
       'DEAL:'||i,'CONCERNS'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>150)));

-- route 4: OWNS (teammember -> deal). Hero deals 0..14 owned by TEAMMEMBER:6/7/8
-- (deal-only owners, distinct from hero manager TEAMMEMBER:5); rest by MOD(i,30).
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'OWNS:DEAL:'||i,
       'TEAMMEMBER:'||(CASE WHEN i<15 THEN GET(ARRAY_CONSTRUCT(6,7,8),MOD(i,3))::INT ELSE MOD(i,30) END)::STRING,
       'DEAL:'||i,'OWNS'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>150)));

-- route 3: INVOLVED_IN (contact -> deal). Hero deals 0..14 each carry two
-- deal-only contacts (200+i, 215+i => contacts 200..229, none of them direct).
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'INV_HA:DEAL:'||i, 'CONTACT:'||(200+i), 'DEAL:'||i,'INVOLVED_IN'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>15)));

INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'INV_HB:DEAL:'||i, 'CONTACT:'||(215+i), 'DEAL:'||i,'INVOLVED_IN'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>15)));

-- non-hero deal participation (deals 15..149), two seeded-random contacts each.
INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'INV_R1:DEAL:'||i, 'CONTACT:'||UNIFORM(0,399,RANDOM(103)), 'DEAL:'||i,'INVOLVED_IN'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>150))) WHERE i>=15;

INSERT INTO KG_EDGE (EDGE_ID, SRC_ID, DST_ID, EDGE_TYPE)
SELECT 'INV_R2:DEAL:'||i, 'CONTACT:'||UNIFORM(0,399,RANDOM(104)), 'DEAL:'||i,'INVOLVED_IN'
FROM (SELECT SEQ4() i FROM TABLE(GENERATOR(ROWCOUNT=>150))) WHERE i>=15;
