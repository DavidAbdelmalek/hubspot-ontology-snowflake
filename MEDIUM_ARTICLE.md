# Medium article — outline (v1)

TITLE (working): Ontology vs a plain semantic layer: testing AI agents on HubSpot in Snowflake
SUBTITLE: I built two AI agents over the same CRM, one on an ontology and one on a plain typed layer, and scored which one got the connected-people question right.

Other title options:
- "An ontology vs a plain semantic layer: which helps an AI agent more, on HubSpot in Snowflake"
- "Comparing an ontology and a semantic layer for AI agents, on HubSpot in Snowflake"
- "Does an ontology help an AI agent? I tested it on HubSpot in Snowflake"

Meta: data-engineer build story · ~1500–2000 words · opens on CRM pain (no soccer hook;
soccer credited only as the reference). Format: case study with code snippets.

---

## 1. Hook — the pain (≈120 words)

- The query you rewrite forever: "who's connected to this account?"
- Every new contact type / source = another branch in a UNION/CASE.
- Contacts, then owners, then deal participants, then engagement people…
- The model keeps changing; the question never does. That mismatch is the bug.

## 2. The pain, concretely (≈180 words)

- Real HubSpot in Snowflake: contacts, owners, companies, deals, engagements.
- "All people connected to this account" = a 4-way UNION (belongs_to + manages +
via-deal contacts + via-deal owners). Show the messy SQL.
- Add engagements next quarter → rewrite it again. This doesn't scale.
- [snippet: BEFORE 4-way UNION]

## 3. The idea (≈150 words)

- Query abstract concepts (Person, Company) instead of type-specific tables.
- Person = Contact ∪ TeamMember; the umbrella is what you query.
- Credit: Snowflake Labs `ontology-on-snowflake` + the Medium series (the soccer demo).
- My twist: do it on real HubSpot data, end to end. [cite repo + series]

## 4. The architecture (≈180 words)

- 5 layers: physical node/edge → ontology metadata → concrete views →
generated abstract views → semantic models/agent.
- One idea: higher layers are generated from metadata in lower layers.
- [asset: clean 2-layer ontology diagram (abstract vs concrete)]

## 5. Build, layer by layer (≈500 words, the how-to spine)

- 5a. Physical: KG_NODE / KG_EDGE; everything a node or an edge; PROPS VARIANT.
Sourced from LZ.HUBSPOT by porting the dbt staging/link logic. [snippet: DDL]
- 5b. Concrete views: V_CONTACT, V_ACCOUNT… typed views over the graph.
- 5c. Metadata = model as data: ONT_CLASS_MAP / ONT_REL_MAP. "Person = V_CONTACT +
V_TEAMMEMBER" is two rows, not SQL. [snippet: map rows] ← the key insight
- 5d. Generator → abstract views: a proc reads the maps and writes
VW_ONT_PERSON / VW_ONT_WORKS_FOR. [snippet: generated view]
- 5e. Inference: inverse edges from rules (brief).

## 6. The payoff — BEFORE vs AFTER (≈180 words)

- AFTER: one query on VW_ONT_WORKS_FOR returns Contacts AND TeamMembers.
- Real numbers: top account → 98 contacts + 1 owner, one query.
- [snippet: AFTER one-liner; side-by-side with the BEFORE]

## 7. The clincher — extend without changing the query (≈180 words)

- Added a whole new branch (Engagement → Email/Meeting/Call) + interacts_with by
inserting 14 metadata rows + re-running one proc. No view SQL written.
- VW_ONT_WORKS_FOR DDL came out byte-for-byte identical; counts unchanged.
- New capability for free: interacts_with graph (warm-intro paths).

## 8. Ask it in English — semantic views + agents (≈150 words)

- Native SEMANTIC VIEWs → Cortex Analyst / Snowflake Intelligence agent.
- Two agents: ontology Q&A + a graph agent (shortest path / warm intro) that a
plain text-to-SQL agent can't do.

## 9. Lessons / gotchas for data engineers (≈150 words)

- Node/edge tradeoffs; metadata-driven generation pays off at extension time.
- Real-data quirks: sparse ARR, dedup, dangling-edge guards.
- Keep a private (real) vs synthetic (shareable) split.

## 10. Takeaway + CTA (≈80 words)

- Stable questions, evolving model underneath. One quotable line.
- Link the repo; credit Snowflake Labs + the Medium series.

---

## Assets / snippets to embed  (ALL synthetic, nothing confidential)

Images (drop into images/, then upload in Medium editor):

- [ ] images/01_concept_overview.png — abstract vs concrete (export docs/abstract_vs_concrete.drawio)
- [ ] images/02_three_layers.png — render the §2 mermaid (Medium won't render mermaid)
- [ ] images/03_before_after.png — 4-branch UNION vs one-liner, both = 64, in Snowsight
- [ ] images/04_agent_compare.png — both agents answering "connected to Example Corp" (64 vs 30)
- [ ] (optional) images/05_recall_table.png — the scored recall table once live numbers land

Snippets / numbers:

- [ ] BEFORE 4-way UNION
- [ ] AFTER one-liner on vw_ont_connected_to (= 64 on Example Corp)
- [ ] ONT_CLASS_MAP rows (the recipe)
- [ ] generator proc (trimmed) + a generated view
- [ ] recall table: ontology 64/64 vs typed 30/64; ties on Q2/Q3
- [ ] clincher: before/after counts + "DDL identical" after adding Engagement
- [ ] graph agent warm-intro example

## Research / citations  (verified)

- Series author: **Tianxia Jia** (Snowflake Builders Blog)
- Part 1 — Overview and Data Model: [https://medium.com/snowflake/ontology-on-snowflake-part-1-overview-and-data-model-9e8eeaac7363](https://medium.com/snowflake/ontology-on-snowflake-part-1-overview-and-data-model-9e8eeaac7363)
- Part 2 — Semantic Models: [https://medium.com/snowflake/ontology-on-snowflake-part-2-semantic-models-9aa0fa9b9312](https://medium.com/snowflake/ontology-on-snowflake-part-2-semantic-models-9aa0fa9b9312)
- Architecture to Deployment (Cortex Code skill): [https://medium.com/snowflake/ontology-on-snowflake-from-architecture-to-deployment-with-a-cortex-code-skill-197866ce9c9f](https://medium.com/snowflake/ontology-on-snowflake-from-architecture-to-deployment-with-a-cortex-code-skill-197866ce9c9f)
- Reference repo: [https://github.com/Snowflake-Labs/ontology-on-snowflake](https://github.com/Snowflake-Labs/ontology-on-snowflake)

- [ ] Snowflake SEMANTIC VIEW + Cortex Analyst / Snowflake Intelligence docs (add URLs)

---

---

# DRAFT (humanized)

## The hook

Over the weekend I read Snowflake's [Ontology on Snowflake](https://medium.com/snowflake/ontology-on-snowflake-part-1-overview-and-data-model-9e8eeaac7363)
series by Tianxia Jia and couldn't put it down. It describes a node-and-edge
model where the business meaning lives as metadata, and the query layer gets
generated from that metadata instead of hand-written.

Graphs aren't new to me. My master's thesis at the Fraunhofer Institute for
Production Technology was a reinforcement-learning scheduler for CAR-T
therapy patients, built on a graph neural network. So I had modeled real
problems as graphs before. What I had never done was use a graph as the data
model itself, with an ontology on top. That gap made me curious, so I wanted to
try it myself.

I decided to test it on something real instead of a toy dataset: our own HubSpot
CRM, which already lives in Snowflake. If you haven't used HubSpot, the short
version is that it tracks a few record types and the links between them:

- Contacts are the people.
- Companies are the businesses they work at.
- Deals are the potential sales.
- Owners are the colleagues responsible for a record.

A single person can link to a company, a deal, or many deals at once. Everything
connects to everything. So a simple question like "who are all the people
connected to this account?" has its answer scattered across several places, and
each new record type adds another one to stitch in.

![How HubSpot records connect: Contact, Company, Deal, and Owner all linked to each other in several directions](images/00_hubspot_records.png)
*A single record links in many directions at once. That web is what turns a simple question into a query you keep rewriting.*

There was one more thing the articles didn't answer, and it's the part I cared
about most. If you put an AI agent on top, does the ontology actually help it, or
does a plain semantic layer do just as well? So I built both and compared them
on the same data.

Here's the plan for the rest of this article:

- The idea: querying concepts instead of tables.
- How I built the ontology on our HubSpot data in Snowflake.
- The comparison: does an ontology actually help an AI agent, or is a plain semantic layer enough?

## 1. The idea



Let me start with a quick recap of Tianxia Jia's main idea, which comes from his "Ontology on Snowflake" series. I just applied it to HubSpot data.

The usual way to build a report is to point it straight at a table, like Contacts or Owners. The problem is that the report is now stuck to that one table. If your data keeps people in two places, you have to write the query twice and union the results together.

Jia's idea is to stop writing queries against those specific tables. Instead, you define a broader concept that sits above them. In our case, that concept is Person.

Person is not a real table. It is an umbrella. The point is that a Contact is a Person, and an Owner is also a Person. So Person covers both of them at once.

Now you ask your questions against the umbrella, not the tables underneath. If I ask "who are all the people connected to this account?" against Person, the system pulls back the Contacts and the Owners together, in one answer. I never have to name the underlying tables.

Here is why that helps. Say I add a new kind of person later, like Partner or Lead. I map it under Person one time. After that, every question I have ever written about Person includes the new type automatically. Nothing gets rewritten. The questions stay the same while the data underneath grows.

In the middle sits the setup that makes this possible. It is built in four
layers, and each layer rests on the one below it.




![The layered architecture, built bottom up: Layer 1 physical storage, Layer 2 ontology metadata, Layer 3 generated views, Layer 4 semantic models and an agent, each layer built from the one below](images/02_layered_architecture.png)
*The layers, after Tianxia Jia's series. Each one is built from the layer beneath it.*



- Layer 1, physical storage: the raw facts. Everything is stored once as plain objects and the links between them, with no business meaning attached yet.
- Layer 2, ontology metadata: the business meaning, written down as configuration. This is where you record the concepts, how they relate, and which real types roll up into which concept (for example, that Contact and Owner both roll up into Person).
- Layer 3, generated views: the concepts themselves, like Person. These are built automatically from the configuration in Layer 2. Change the configuration, regenerate, and they update on their own.
- Layer 4, semantic models and an AI agent: this lets you ask questions in plain language instead of typing table names.

The thing to notice is that the meaning lives as data, in that configuration
layer. So the model grows by adding more configuration, not by rewriting SQL.

## 2. The build

I built it the same way, layer by layer, but on real HubSpot data instead of a
demo dataset.

### Start with the source

A quick word on privacy first. The real HubSpot data is confidential, so none of
it shows up here. I validated the build privately on the real data, then made
synthetic dummy data with fake names, companies, and numbers for everything
public. Same structure, different rows.

I also didn't use the whole CRM. I took a subset of the HubSpot tables: contacts,
owners, companies, deals, and the links between them. Then I wrote a few clean
views to pull out just those pieces.

### Layer 1: everything becomes a node or an edge

The physical layer is two tables. One for things, one for links.

```sql
CREATE TABLE kg_node (node_id STRING, node_type STRING, name STRING, props VARIANT);
CREATE TABLE kg_edge (edge_id STRING, src_id STRING, dst_id STRING, edge_type STRING, props VARIANT);
```

Every contact, owner, account, and deal becomes a row in `kg_node`. Every link
becomes a row in `kg_edge`: a contact belongs to an account, an owner manages it,
a deal concerns it. The type-specific fields go in a JSON column, so a new kind
of record never needs a new table.

### Layer 2: the model, written as data

This is the part that clicked for me. The ontology is not code. It is rows in a
few small tables. One table lists the classes, another lists the relationships,
and a map table says which concrete view rolls up into which concept.

So "a Person is a Contact or a TeamMember" is not a query. It is two rows:

```sql
-- "a Person is a Contact or a TeamMember"
INSERT INTO ont_class_map (class_name, concrete_view, subtype_value) VALUES
  ('Person', 'V_CONTACT',    'Contact'),
  ('Person', 'V_TEAMMEMBER', 'TeamMember');
```

Here is the model in CRM terms. Three abstract concepts sit over the concrete
HubSpot types, and the relationships come in two flavors: concrete links that
exist in the data, and abstract relationships that union them.

The CRM ontology: abstract Person, Company, Opportunity over concrete Contact, TeamMember, Account, Deal, with concrete links (belongs_to, manages, involved_in, owns, concerns) rolling up into abstract relationships (works_for, participates_in, affiliated_with)
*Our model: concrete links in the data roll up into abstract relationships.*



- Concrete links: belongs_to, manages, involved_in, owns, concerns.
- Abstract relationships: works_for (Person to Company), participates_in (Person to Opportunity), affiliated_with (Company to Opportunity).

### Layer 3: generate the concept views

A stored procedure reads those map rows and writes the abstract views for you,
so you never hand-write them. For example, `works_for` comes out as a union of
the concrete links that match:

```sql
CREATE VIEW vw_ont_works_for AS
  SELECT contact_id    AS subject_id, 'Contact'    AS subject_class, account_id AS object_id, 'belongs_to' AS via_rel FROM v_belongs_to
  UNION ALL
  SELECT teammember_id, 'TeamMember', account_id, 'manages' FROM v_manages;
```

Add a new subtype later and you don't touch this SQL. You insert a row in the
map, run the procedure again, and the view picks it up. That is the whole point,
and it is what I lean on in the comparison next.

## 3. Before vs after

Here's the pain, made concrete. Take one question every revenue team asks: who
are all the people connected to this account? In HubSpot that answer hides in
four different places. The people who belong to the account directly. The owner
who manages it. The contacts attached to its deals. The owners of those deals.
Four routes, so four branches, and you stitch them together by hand:

```sql
-- BEFORE: one branch per route, rewritten every time a new route appears
SELECT contact_id    AS person, 'contact' FROM v_belongs_to  WHERE account_id = :acct
UNION SELECT teammember_id, 'owner'       FROM v_manages     WHERE account_id = :acct
UNION SELECT ii.contact_id, 'contact'     FROM v_concerns c JOIN v_involved_in ii USING (deal_id) WHERE c.account_id = :acct
UNION SELECT o.teammember_id, 'owner'     FROM v_concerns c JOIN v_owns o         USING (deal_id) WHERE c.account_id = :acct;
```

Miss a branch and you don't get an error. You get a shorter list that looks
right. That's the part that bites.

Now the same question after the ontology defines "connected" once, as a concept:

```sql
-- AFTER: the four routes are already fused into one concept
SELECT subject_id, subject_class, via_rel
FROM   vw_ont_connected_to
WHERE  object_id = :acct;
```

On the synthetic demo account (Example Corp), both return the same 64 people. The
difference is that the second one keeps working when the model grows, and you
never reopen it.

Side by side: the four-branch UNION on the left, the one-line query on the right, both returning 64 people for Example Corp
*Same answer, 64 people. One of these you maintain forever; the other you wrote once.*



## 4. Does it help an AI agent?

This is the question the original series didn't cover, and the reason I went
further. I put a Cortex Analyst agent on top and asked it the connected-people
question in plain English. Then I built a second agent over a plain semantic
layer (the typed Contact, Owner, Account, Deal tables with every join defined)
and asked it the exact same thing. Same data underneath. The only difference is
whether the agent sees raw types or the pre-built concept.

The typed agent has to discover, on its own, that "connected" means all four
routes. It usually joins the obvious one and stops. The ontology agent reads a
concept where the routes are already fused, so it can't drop any.

The two agents in Snowflake Intelligence answering the same question: the ontology agent returns 64 people, the typed agent returns 30
*Same question, same data. The concept layer returns everyone; the typed layer quietly returns about half.*



I scored it the boring, honest way: re-run each agent's generated SQL and compare
the rows it returned to a hand-checked answer key. No model grading another model.


| Question                             | Gold | Ontology agent | Typed agent |
| ------------------------------------ | ---- | -------------- | ----------- |
| All people connected to Example Corp | 64   | 64 of 64       | 30 of 64    |
| How many accounts in total           | 50   | 50             | 50          |
| Accounts in the software industry    | 7    | 7              | 7           |


Two things worth saying out loud. First, the easy questions tie. The ontology
only pulls ahead when the answer spans more than one table, which is exactly
where you'd expect it to and nowhere else. Second, this is twelve-ish questions
on synthetic data, not a benchmark. It's an illustration, and I'd rather you see
the ties than only the win.

## 5. The clincher: grow the model, keep the question

The real test is what happens when the model grows.

So I added a whole new kind of record: engagements, the emails, meetings, and
calls attached to contacts and deals. In a typed setup that means new tables, new
joins, and every cross-type query quietly picks up another branch to maintain.

Here I added it by inserting a few rows of metadata and running the generator
again. No new view, no rewritten query.

```sql
-- grow the model by adding metadata, not SQL
INSERT INTO ont_class (class_name, parent_class_name, is_abstract) VALUES
  ('Engagement','Thing',TRUE),
  ('Email','Engagement',FALSE), ('Meeting','Engagement',FALSE), ('Call','Engagement',FALSE);
-- map each new subtype to its concrete view, then regenerate
CALL sp_generate_ontology_views();
```

Then I checked the generated `works_for` view, the one behind "who works for this
company," before and after the change. It came out byte for byte identical. The
question didn't change. Its SQL didn't change. The model grew underneath it.

![A diff of the generated works_for view before and after adding engagements, showing no changes](images/06_ddl_identical.png)
*The generated view's definition, before and after adding a whole new record type. No change.*
<!-- ASSETS NEEDED: screenshot of GET_DDL on vw_ont_works_for before vs after, or a diff showing zero changes -> images/06_ddl_identical.png (SYNTHETIC). -->

For the agent comparison, this is the whole point. The ontology agent keeps
answering the same question with the same query, and the new records just show
up. The typed agent is back where it started: someone has to add the new tables
to its semantic layer, wire up the joins, and re-verify every cross-type answer.
The question stayed still. Only the typed side had to move.

## 6. What I'd tell another data engineer

A few things I picked up doing this.

- The ontology earns its keep on cross-type questions and on change, not everywhere. For a single clean table, a plain semantic layer is less machinery and just as good. I wouldn't wrap an ontology around something simple and stable.
- The payoff shows up at extension time. The build costs more upfront: metadata tables, a generator, the habit of regenerating. You get it back the first time the model changes and nothing downstream has to move.
- Watch the fan-out. "Connected via deals" goes account to deal to person, and without care you double-count people who sit on several deals. I defined the concept once with the dedup baked in, so every query inherits the right grain.
- Real CRM data is sparse and messy: empty fields, duplicate links, the odd edge pointing at a record that isn't there. I guarded against dangling edges when loading the graph, and only asked questions about fields that were actually populated.
- Keep the real and the fake apart. I validated on the real HubSpot data in private and shipped everything public on synthetic data with the same shape. Same queries, safe to show.

## 7. Takeaway

The thing I keep coming back to is the gap between the question and the model.
People ask the same handful of questions for years. The data underneath never
stops changing. An ontology lets the question hold still while the model grows.

It won't fix a clean single table, and it is not free to build. But for the
messy, ever-growing middle, where every new record type used to mean another
rewrite, it is the first approach that made the rewrites stop. Stable questions,
evolving model underneath.

Credit where it is due: this is Tianxia Jia's pattern, from the
[Ontology on Snowflake](https://medium.com/snowflake/ontology-on-snowflake-part-1-overview-and-data-model-9e8eeaac7363)
series and the [Snowflake Labs repo](https://github.com/Snowflake-Labs/ontology-on-snowflake).
I ran it on real HubSpot data and checked whether it actually helps an AI agent.
It does, exactly where you would expect.

If you have hit the same wall, the query you keep reopening every quarter, I would
like to hear how you have dealt with it.