# CLAUDE.md — CRM Ontology on Snowflake

## What this project is
Porting the **Snowflake-Labs/ontology-on-snowflake** demo (originally a soccer
knowledge graph) to a **CRM domain**. The goal is to demonstrate the
ontology/semantic-model pattern — querying abstract business concepts
(`Person`, `Company`) instead of type-specific tables — on CRM-shaped data.

There are TWO deliverables, and both matter equally:
1. A working CRM ontology stack on Snowflake (the build).
2. A **LinkedIn post/article** explaining it (the story). This is the real
   reason for the project. Every milestone feeds the post — see the
   "LinkedIn post" section. Write as we go; never leave the post to the end.

The headline payoff to showcase: *a business question like "who are all the
people connected to this account?" stays one stable query even as new contact
types or sources are added.*

## Reference material
- Repo to study and mirror: `Snowflake-Labs/ontology-on-snowflake`
- Companion Medium series "Ontology on Snowflake" (Parts 1–3).
- Follow the repo's structure and naming conventions where sensible.

## Working surfaces (where we collaborate)
- **DIAGRAMS.md** — all ontology diagrams live here in **Mermaid** format
  (renders in GitHub/VS Code). It is the single source of truth for the visual
  model. Whenever the ontology changes (a new subtype, a renamed relation, a new
  edge), update the relevant Mermaid diagram in the same session and tell me what
  changed. No Miro / no external diagram tools.
- **LINKEDIN_POST.md** — the living draft of the post (see below).
- The repo — code, SQL, semantic models.

## The 5-layer architecture (from the reference repo)
1. **Physical layer** — universal `KG_NODE` + `KG_EDGE` tables, flexible VARIANT
   properties for any entity/relationship type.
2. **Ontology metadata** — `ONT_CLASS`, `ONT_RELATION_DEF`, `ONT_PROPERTY`,
   `ONT_PERMISSION`, `ONT_ROLE`, `ONT_RULE`. Business meaning as metadata.
3. **Generated views** — abstract ontology views (e.g. `VW_ONT_PERSON`,
   `VW_ONT_WORKS_FOR`) auto-generated from metadata via a stored procedure;
   concrete convenience views (`V_CONTACT`, `V_ACCOUNT`, …) alongside.
4. **Semantic models** — three Cortex Analyst YAML models:
   concrete (knowledge graph), abstract (ontology), metadata/governance.
5. **Graph analytics (SPCS + NetworkX)** — OPTIONAL, OUT OF SCOPE for now.

## Agreed CRM ontology (baseline — refine in DIAGRAMS.md, keep this in sync)
This is the agreed starting model, a 1:1 port of the soccer demo. It is the
baseline reflected in DIAGRAMS.md (Mermaid). Refine collaboratively; when it
changes, update BOTH the Mermaid diagram and this section.

Faithful 1:1 port of the reference soccer ontology with CRM-friendly names
(Player→Contact, Coach→TeamMember, Club→Account, Match→Deal;
Person→Person, Organization→Company, Event→Opportunity).

### Phase 1 — CORE ontology (build this first; mirrors the reference exactly)
Root `Thing`. Abstract classes:
- `Person`      — name, email, created_date
- `Company`     — name, domain, industry      (reference: Organization)
- `Opportunity` — name, amount, stage, close_date   (reference: Event)

Concrete subtypes:
- `Contact`    is-a Person  — lifecycle_stage, lead_source, last_contacted  (external)
- `TeamMember` is-a Person  — role, team   (internal owner)
- `Account`    is-a Company
- `Deal`       is-a Opportunity

Concrete relations (mirror PLAYS_FOR / COACHES / PLAYED_IN / HOME_TEAM):
- `belongs_to`:  Contact → Account      (PLAYS_FOR;   inv has_contact)
- `manages`:     TeamMember → Account    (COACHES;     inv managed_by)
- `involved_in`: Contact → Deal          (PLAYED_IN;   inv has_participant)
- `owns`:        TeamMember → Deal        (inv owned_by)
- `concerns`:    Account → Deal           (HOME/AWAY_TEAM; inv involves)

Abstract relations (generated views union the concretes):
- `works_for`       Person → Company     = belongs_to ∪ manages   (powers the headline)
- `participates_in` Person → Opportunity = involved_in ∪ owns
- `affiliated_with` Company → Opportunity = concerns

Interfaces (from reference): Named, Temporal, Locatable.

Physical storage: everything lands in `KG_NODE`
(NODE_TYPE = CONTACT / TEAMMEMBER / ACCOUNT / DEAL) and `KG_EDGE`
(EDGE_TYPE = BELONGS_TO / MANAGES / INVOLVED_IN / OWNS / CONCERNS),
with type-specific fields in the `PROPS` VARIANT.

### Phase 2 — EXTENSION (build AFTER core works; this IS the clincher)
NOT in the baseline. Adding it must NOT change the headline query.
- `Engagement` (abstract, is-a Thing) ← `Email` / `Meeting` / `Call` (HubSpot types)
- `regarding`: Engagement → Contact / Deal / Account
- `interacts_with`: Person ↔ Person, derived from shared engagements (the
  inference centerpiece — warm-intro paths, articulation points). Cap small
  engagements to skip mass-email blasts.

## Source data (real) — LOCKED
- Single real source: **`LZ.HUBSPOT`** on Snowflake account `qf08284` (the
  Fivetran landing zone; same source the `idl_internal_dwh` dbt project reads).
  Tables: CONTACT, COMPANY, OWNER, DEAL, ENGAGEMENT (+ CALL/EMAIL/MEETING/NOTE/
  TASK), CONTACT_COMPANY, DEAL_COMPANY, DEAL_CONTACT, ENGAGEMENT_CONTACT/
  COMPANY/DEAL.
- Approach: **port the `idl_internal_dwh` staging + link logic** (at
  `C:\Users\DavidAbdelmalek\OneDrive - INFORM Datalab\Documents\Kunden\idl_internal_dwh`,
  models under `20_stage/HUBSPOT` and `30_data_vault/Commercial`) into clean
  source views in our pipeline, then load KG_NODE/KG_EDGE from those.
- `GENAI_DEV.DAVID_*` is a partial dev build of that project — do NOT rely on it.
- LZ.HUBSPOT is CONFIDENTIAL. Validate privately; everything public uses synthetic.

## Build order
Build strictly in this order. Do not jump ahead.
1. Setup: database + schema. Suggested: `ONTOLOGY_DB` / schema `CRM_KG`.
2. Physical layer: `KG_NODE`, `KG_EDGE`.
3. Concrete entity + relationship views.
4. Ontology metadata tables + seed data.
5. View-generator procedure + generated abstract views.
6. Inference procedures (transitive closure, inverse relationships).
7. Load synthetic sample data.
8. The three semantic-model YAMLs.
9. STOP. SPCS/NetworkX graph service is a later, optional phase only.

## LinkedIn post (write continuously — this is half the project)
Maintain `LINKEDIN_POST.md` as a LIVING draft. Update it at every milestone,
not at the end. After each meaningful step, append to it:
- the decision made and the one-line reason (so the post has a real narrative)
- any query, result, or diagram worth showing
- a running "ASSETS NEEDED" checklist of screenshots to capture
  (Miro diagram, before/after query, query results — all on SYNTHETIC data)

Post structure (the spine — fill it in as we go):
1. Hook — a relatable pain ("every new contact type meant another UNION…").
2. The problem, made concrete — why type-specific query logic doesn't scale.
3. The shift — query abstract concepts the way people actually think.
4. The centerpiece — BEFORE (messy UNION/CASE) vs AFTER (one ontology query).
   This is the hero screenshot. Everything builds to it.
5. The clincher — add a new subtype, the headline query doesn't change.
6. What I built (brief) — Snowflake, node-edge model, three semantic models;
   credit the Snowflake Labs repo + Medium series.
7. Takeaway — one quotable line: stable questions, evolving model underneath.
8. Soft CTA — invite others who've hit the same wall; link the repo.

Tone rules:
- First person, plain language, short paragraphs. Sentence case.
- No jargon dumps, no buzzword stacking, no em-dash overuse.
- Sound human, not AI-generated. Before publishing, do a humanizing pass to
  strip AI-writing tells (inflated phrasing, rule-of-three, vague filler).
- Lead with the problem and the payoff, not the tech stack.
- Keep it tight — a short post + a carousel of 2–3 code/diagram screenshots
  outperforms a long-form article on LinkedIn.

## Two "needs-graph" questions (for the OPTIONAL later phase)
Depend on the `interacts_with` edge existing. Do not implement now; noted so
design choices stay compatible.
- Warm-intro shortest path — shortest chain of personal connections to a target.
- Articulation points — contacts who are the only link to an account.

## Hard constraints
- **DATA IS CONFIDENTIAL.** Real HubSpot data must never be committed to the
  repo, baked into images, posted to Miro, or shown in the LinkedIn post.
- All sample/seed data and everything shown publicly must be **synthetic**
  (fake names, companies, deal values). Architecture and queries are
  identical; only the data differs.
- Keep a clear separation: a private path for real data (gitignored) vs. the
  synthetic data that ships in the repo and appears in screenshots.

## Conventions
- Mirror the reference repo's layout (`sql/` numbered scripts,
  `semantic_models/`, etc.).
- Prefix generated objects clearly (e.g. `CRM_`) so they don't collide.
- Numbered SQL scripts run in order, idempotent where possible
  (`CREATE OR REPLACE`). Comment each with what it does and which layer.

## Definition of done
- The polymorphic before/after query pair works (messy UNION/CASE vs. the
  single clean ontology query).
- Adding a new subtype demonstrably does NOT change the headline query.
- DIAGRAMS.md (Mermaid) matches the final ontology.
- LINKEDIN_POST.md is a complete, human-sounding draft with its screenshots
  captured — all on synthetic data, nothing confidential anywhere.

## GBrain Configuration (configured by /setup-gbrain)
- Mode: local-stdio
- Engine: pglite
- Config file: ~/.gbrain/config.json (mode 0600)
- Setup date: 2026-06-27
- MCP registered: yes (user scope)
- Artifacts sync: off (confidential-data rule — brain stays local, nothing pushed)
- Transcript ingest: incremental (local PGLite only)
- Trust policy: personal
- Current repo policy: n/a (project is not a git repo)
