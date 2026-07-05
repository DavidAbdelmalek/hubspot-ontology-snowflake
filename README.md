# CRM Ontology on Snowflake

A port of the [Snowflake-Labs/ontology-on-snowflake](https://github.com/Snowflake-Labs/ontology-on-snowflake)
demo — originally a soccer knowledge graph — to a CRM domain. It demonstrates
the ontology / semantic-model pattern: querying abstract business concepts
(`Person`, `Company`, `Opportunity`) instead of writing type-specific
UNION/CASE logic for every concrete record type (`Contact`, `TeamMember`,
`Account`, `Deal`).

The payoff this repo is built to show: a business question like *"who are
all the people connected to this account?"* stays a single, stable query even
as new contact types or data sources are added. Adding a new subtype (e.g. a
new engagement type) should not require touching that query.

This is a demo/learning project, not production-ready code. It exists to show
the ontology pattern end to end on CRM-shaped data, not to be dropped into a
production pipeline as-is.

This project also has a companion write-up. Read the full article on Medium:
[Ontology vs a plain semantic layer: testing AI agents on HubSpot in Snowflake](https://medium.com/@davidonsy123/ontology-vs-a-plain-semantic-layer-testing-ai-agents-on-hubspot-in-snowflake-5245cf7c5a46).
It explains the "before vs after" query story with screenshots on synthetic data.

## Architecture

Five layers, mirroring the reference repo:

1. **Physical layer** — two universal tables, `KG_NODE` and `KG_EDGE`, with
   type-specific fields stored in a `PROPS` VARIANT column. Every entity
   (contact, team member, account, deal) is a node; every relationship
   (belongs_to, manages, involved_in, owns, concerns) is an edge.
2. **Ontology metadata** — `ONT_CLASS`, `ONT_RELATION_DEF`, `ONT_PROPERTY`,
   `ONT_PERMISSION`, `ONT_ROLE`, `ONT_RULE`. Business meaning (what a "Person"
   is, which concrete types roll up into it) is stored as metadata, not
   hardcoded in queries.
3. **Generated views** — abstract ontology views (`VW_ONT_PERSON`,
   `VW_ONT_WORKS_FOR`, ...) generated from the metadata by a stored procedure,
   alongside concrete convenience views (`V_CONTACT`, `V_ACCOUNT`, ...).
4. **Semantic models** — three Cortex Analyst YAML models under
   `semantic_models/`: a concrete/knowledge-graph model, an abstract/ontology
   model, and a metadata/governance model.
5. **Graph analytics (SPCS + NetworkX)** — optional, out of scope for the
   current build. Some groundwork (`sql/11_graph_functions.sql`) exists but
   this phase has not been pursued.

See [DIAGRAMS.md](DIAGRAMS.md) for the full ontology in Mermaid (class
hierarchy, relations, physical schema, five-layer data flow) and
[docs/graph_sample.md](docs/graph_sample.md) for a worked example subgraph.

### Ontology, in brief

- Abstract: `Person`, `Company`, `Opportunity` (root `Thing`).
- Concrete: `Contact` and `TeamMember` are-a `Person`; `Account` is-a
  `Company`; `Deal` is-a `Opportunity`.
- Concrete relations: `belongs_to` (Contact→Account), `manages`
  (TeamMember→Account), `involved_in` (Contact→Deal), `owns`
  (TeamMember→Deal), `concerns` (Account→Deal).
- Abstract relations (generated views union the concretes): `works_for`
  (Person→Company = belongs_to ∪ manages — this is what powers the headline
  query), `participates_in` (Person→Opportunity), `affiliated_with`
  (Company→Opportunity).
- A Phase 2 extension (`Engagement`/Email/Meeting/Call + a derived
  `interacts_with` Person↔Person edge) exists in the SQL and diagrams as the
  demonstration that the headline query doesn't change when a new subtype is
  added.

## Prerequisites

- A Snowflake account with a role that can create databases, schemas,
  tables, views, stored procedures, and native `SEMANTIC VIEW` objects
  (`ACCOUNTADMIN` or an equivalent custom role covers all of it; a
  least-privilege role would need `CREATE DATABASE`/`CREATE SCHEMA` at the
  account level and the usual object-creation grants within it).
- A running virtual warehouse to execute the scripts against.
- **Cortex Analyst and native `SEMANTIC VIEW` objects** (used in
  `sql/10_semantic_views.sql`, `sql/12_comparison_layer.sql`, and the agents
  in `sql/13_eval_agents.sql`) are Snowflake Cortex features. Availability
  depends on your account's region and Cortex enrollment; check
  [Snowflake's Cortex Analyst docs](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-analyst)
  if a script fails with a feature-not-enabled or region error. The physical
  layer, ontology metadata, and generated views (scripts 1-9) don't depend on
  Cortex and will work on any standard Snowflake account.

## Running it

Build strictly in this order (each script is `CREATE OR REPLACE` /
idempotent where possible):

| # | Script | What it does |
|---|--------|---------------|
| 1 | `sql/00_setup.sql` | Creates the database/schema (`ONTOLOGY_DB.CRM_KG`). |
| 2 | `sql/01_physical_layer.sql` | `KG_NODE` / `KG_EDGE` tables. |
| 3 | `sql/02_source_views.sql` | `CRM_SRC` source views (staging layer). |
| — | `sql/03_load_real.sql` | Loads `KG_NODE`/`KG_EDGE` from real HubSpot-derived source views. **Private-only — see below, not runnable from this repo as-is.** |
| 4 | `sql/04_concrete_views.sql` | Concrete entity/relationship views (`V_CONTACT`, `V_ACCOUNT`, ...). |
| 5 | `sql/05_ontology_metadata.sql` | `ONT_*` metadata tables + seed data. |
| 6 | `sql/06_ontology_views_generator.sql` | Stored procedure that generates the abstract `VW_ONT_*` views from metadata. |
| 7 | `sql/07_inference.sql` | Inference procedures: transitive closure, inverse relationships. |
| 8 | `sql/08_synthetic_data.sql` | **Public/shippable.** Generates a synthetic dataset in `ONTOLOGY_DB.CRM_KG_SYNTH` — this is what the demo, screenshots, and article run against. |
| 9 | `sql/09_phase2_engagement.sql` | Phase 2: `Engagement` node type + `regarding`/`interacts_with` edges. |
| 10 | `sql/10_semantic_views.sql` | Native Snowflake SEMANTIC VIEW objects backing Cortex Analyst / the agents. |
| 11 | `sql/11_graph_functions.sql` | Groundwork for the optional graph-analytics phase. |
| 12 | `sql/12_comparison_layer.sql` | Baseline (typed) vs ontology semantic views over `CRM_KG_SYNTH`, for the before/after comparison. |
| 13 | `sql/13_eval_agents.sql` | Defines the two Snowflake Intelligence agents used in the A/B eval (both over `CRM_KG_SYNTH`). |

To reproduce the demo end to end on your own Snowflake account, run scripts
1–2, 4–10, and 12–13 against synthetic data (script 8 populates
`CRM_KG_SYNTH`; point the views at that schema, or adapt scripts 4–7/9–10 to
run a second time against `CRM_KG_SYNTH` instead of `CRM_KG`). Script 3 is
intentionally not part of that path — see below.

`agent/crm_agent_config.json` is the Snowflake Intelligence agent
configuration; `semantic_models/*.yml` are the three Cortex Analyst semantic
model definitions. `eval/RUNBOOK.md` and `eval/gold.sql` document the A/B
recall comparison between a typed/baseline semantic layer and the ontology
layer.

## Confidentiality model: `CRM_KG` vs `CRM_KG_SYNTH`

This repo's SQL targets two schemas under the same `ONTOLOGY_DB` database,
and the split is intentional, not an oversight:

- **`ONTOLOGY_DB.CRM_KG`** — the private schema, loaded from real HubSpot CRM
  data (`LZ.HUBSPOT` via the `idl_internal_dwh` staging/link logic, ported
  into `CRM_SRC` views). `sql/03_load_real.sql` loads this schema. It is
  included in the repo because it's pure SQL structure (table/column
  references, no literal data, no credentials) and shows how the same
  physical/ontology layers apply to production data — but it is **not
  runnable from a clone of this repo**. It assumes private source views and
  a private Snowflake account that aren't shipped here.
- **`ONTOLOGY_DB.CRM_KG_SYNTH`** — the public schema. `sql/08_synthetic_data.sql`
  generates a fully synthetic dataset (fake contacts, accounts, deals) with
  the same shape as the real one. Everything shown publicly — screenshots,
  the article, the agent eval (`sql/12_comparison_layer.sql`,
  `sql/13_eval_agents.sql`) — reads from `CRM_KG_SYNTH` only.

If you're extending this repo: new views/procedures generally live once
under `CRM_KG` (scripts 4–7, 9–10) and are exercised against whichever schema
has data loaded into it. Anything meant to be shown publicly must run against
`CRM_KG_SYNTH`, never `CRM_KG`.

Real HubSpot data, connection secrets, and machine-specific paths are kept
out of version control via `.gitignore` (`.env`, `.mcp.json`,
`.cursor/mcp.json`, `data/private/`, `*.private.*`, `real_*`,
`reference_repo/`, local editor settings). If you're reusing this structure
for your own CRM data, keep that separation: real-data scripts and
credentials stay private; only synthetic data and schema-agnostic logic ship.

## Repository layout

```text
sql/                 numbered scripts, run in order (see table above)
semantic_models/     3 Cortex Analyst YAML semantic models
agent/               Snowflake Intelligence agent config
eval/                A/B recall eval runbook + gold queries
docs/                private: writing drafts, screenshots, worked examples
                     (gitignored, not pushed)
DIAGRAMS.md          source of truth for the ontology, in Mermaid
LICENSE              Apache License, Version 2.0
```

## License

[Apache License, Version 2.0](LICENSE), same as the upstream reference
repo this is derived from.

## Credit

This is a port and extension of
[Snowflake-Labs/ontology-on-snowflake](https://github.com/Snowflake-Labs/ontology-on-snowflake)
and its companion Medium series, "Ontology on Snowflake" (Parts 1-3), applied
to a CRM domain instead of the original soccer/sports data model. The
5-layer architecture, the node/edge physical model, and the abstract-vs-concrete
view pattern all follow that reference design.
