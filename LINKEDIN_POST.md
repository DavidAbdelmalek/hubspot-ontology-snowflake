# LinkedIn post — living draft

> Status: SEED. Update at every milestone, not at the end. All public content
> uses SYNTHETIC data only — never real HubSpot data, names, companies, or values.

---

## Headline question (the spine)

**"Who are all the people connected to this account?"** — one stable query, even
as new contact types or data sources get added.

---

## Decisions so far (running narrative log)

- **2026-06-19** — Porting the Snowflake-Labs `ontology-on-snowflake` demo (a
  soccer knowledge graph) to a **CRM domain**. *Why:* the ontology /
  semantic-model pattern shines on CRM-shaped data — query business concepts,
  not type-specific tables.
- **2026-06-19** — Soccer → CRM mapping locked: **Player → Contact, Coach →
  TeamMember, Club → Account**. *Why:* 1:1 port keeps the reference architecture
  intact; only the domain labels change.
- **2026-06-19** — Three-layer ontology drawn in Mermaid (DIAGRAMS.md), not Miro.
  *Why:* version-controlled in-repo, renders in GitHub, no flaky board tooling.
- **2026-06-19** — P0 setup: database `ONTOLOGY_DB` / schema `CRM_KG`, kept
  reference object names. *Why:* schema isolation is enough; matching the repo
  1:1 keeps the port honest and the story simple ("same architecture, new data").
- **2026-06-19** — Realigned the model to the reference repo's proven structure
  after comparing side by side. Core (Phase 1) = exact soccer port with
  CRM names: Person(Contact,TeamMember) / Company(Account) / Opportunity(Deal),
  relations belongs_to, manages, involved_in, owns, concerns. *Why:* my first cut
  bolted Engagement + interacts_with onto the core; the reference keeps that kind
  of thing optional. Cleaner port, and saving the additions for Phase 2 turns
  them into the live clincher ("add a class, the query doesn't change").
- **2026-06-19** — Engagement (Email/Meeting/Call) + `interacts_with` deferred to
  Phase 2. *Why:* they're the demonstration of extensibility + the graph payoff
  (warm-intro paths), best shown as an add-on after the core query is locked.
- **2026-06-19** — Built layers bottom-up: L1 physical (KG_NODE/EDGE), L3 concrete
  views (V_CONTACT…), L2 ontology metadata (ONT_* seeded as data: 8 classes, 8
  relations, the class/rel maps, 5 inverse rules). *Why for the post:* the maps
  are the quotable mechanism — "Person = V_CONTACT + V_TEAMMEMBER" is two rows,
  not hand-written SQL. Next: L4 generator turns those rows into the AFTER query.
- **2026-06-19** — L4 generator built (6 abstract views from the maps), L5
  inference (inverse edges), synthetic twin schema for screenshots, and 3 Cortex
  Analyst semantic models (ontology / concrete / governance). Engine complete on
  real + synthetic data. *Post angle:* the semantic layer lets you ask the
  headline in plain English, not just SQL. Remaining: Phase-2 clincher, then write.
- **2026-06-19** — Source = real `LZ.HUBSPOT` (Fivetran), porting the
  `idl_internal_dwh` staging/link logic into 11 `CRM_SRC` views. No dbt build.
  *Why:* the associations already exist as link tables; a Data Vault rebuild adds
  nothing to a node/edge graph. Validated on real data (contact 3,991 / account
  2,316 / deal 2,373 / engagement 82,712 / regarding 145,610). Public = synthetic.
- **2026-07-04** — Found the real headline relation is `connected_to`
  (`VW_ONT_CONNECTED_TO`), not `works_for`. It unions all 4 routes to an account
  (belongs_to, manages, involved_in-via-deal, owns-via-deal), not just the 2
  `works_for` covers. *Why:* `works_for` alone misses deal participants/owners,
  so it under-answers "who's connected to this account." Added `connected_to` to
  DIAGRAMS.md. Validated BEFORE (4-branch UNION) vs AFTER (`vw_ont_connected_to`)
  on synthetic `ACCOUNT:48` (`CRM_KG_SYNTH`): both return the same 18
  people. Hero screenshots (before.png/after.png) captured and embedded in the
  article. *Post angle:* this is the real centerpiece query, swap it in for
  section 4/5 below.

---

## The ontology (current model)

**Abstract classes** (how people think about the business):
- `Person` — name, email, created_date
- `Company` — name, domain, industry
- abstract relation `works_for`: Person → Company  *(powers the headline question)*

**Concrete subtypes** (the actual CRM objects):
- `Contact`    is-a Person  — lifecycle_stage, lead_source, last_contacted  *(external)*
- `TeamMember` is-a Person  — role, team, quota  *(internal rep/owner)*
- `Account`    is-a Company — tier, region, arr
- concrete relation `belongs_to`: Contact → Account  *(mirrors plays_for)*
- concrete relation `manages`:    TeamMember → Account  *(mirrors coaches)*

**Physical storage:** everything lands in `KG_NODE` (NODE_TYPE = CONTACT /
TEAMMEMBER / ACCOUNT) and `KG_EDGE`, type-specific fields in a `PROPS` VARIANT.

### Soccer → CRM mapping cheat sheet

| Soccer demo  | CRM port              | Layer / phase |
|--------------|-----------------------|----------|
| Player       | Contact               | concrete (P1) |
| Coach        | TeamMember (owner)    | concrete (P1) |
| Club         | Account               | concrete (P1) |
| Match        | Deal                  | concrete (P1) |
| Person       | Person                | abstract (P1) |
| Organization | Company               | abstract (P1) |
| Event        | Opportunity           | abstract (P1) |
| plays_for    | belongs_to            | relation (P1) |
| coaches      | manages               | relation (P1) |
| played_in    | involved_in           | relation (P1) |
| —            | owns                  | relation (P1, with involved_in → participates_in) |
| home/away    | concerns (Account→Deal) | relation (P1) |
| works_for    | works_for = belongs_to ∪ manages | abstract relation (P1) |
| (none)       | Engagement: Email/Meeting/Call | concrete (P2) |
| (none)       | regarding, interacts_with | relation / inferred (P2) |

Source: real HubSpot via `LZ.HUBSPOT` (Fivetran landing zone), porting the
`idl_internal_dwh` staging/link logic. Public artifacts use synthetic data only.

---

## Post structure (the spine — fill in as we go)

1. **Hook** — relatable pain: "every new contact type meant another UNION…"
   *(draft TBD)*
2. **The problem, made concrete** — why type-specific query logic doesn't scale.
   *(draft TBD)*
3. **The shift** — query abstract concepts the way people actually think.
   *(draft TBD)*
4. **The centerpiece** — BEFORE (messy UNION/CASE) vs AFTER (one ontology query).
   Hero screenshot. *(SQL built + validated on real data; reshoot on synthetic)*

   BEFORE — every person connected to an account, no ontology (4 branches, edit per type):
   ```sql
   SELECT contact_id AS person, 'contact' FROM v_belongs_to WHERE account_id = :acct
   UNION SELECT teammember_id, 'owner'    FROM v_manages    WHERE account_id = :acct
   UNION SELECT ii.contact_id, 'contact'  FROM v_concerns c JOIN v_involved_in ii USING(deal_id) WHERE c.account_id = :acct
   UNION SELECT o.teammember_id,'owner'   FROM v_concerns c JOIN v_owns o        USING(deal_id) WHERE c.account_id = :acct;
   ```
   AFTER — same question, one ontology query (returns Contact + TeamMember, with path):
   ```sql
   SELECT subject_id, subject_class, via_rel
   FROM   vw_ont_connected_to
   WHERE  object_id = :acct;
   ```
   Validated: top account → 98 Contacts + 1 TeamMember, one query.
5. **The clincher** — add a new subtype, the headline query doesn't change.
   PROVEN on real data: added a whole new class branch (Engagement → Email /
   Meeting / Call) + 2 relations (regarding, interacts_with) by inserting 14
   metadata rows and re-running one generator proc. No view SQL hand-written.
   Result: `VW_ONT_PERSON` stayed 4,099 and `VW_ONT_WORKS_FOR` stayed 6,074 —
   the view's DDL came out byte-for-byte identical — while `VW_ONT_ENGAGEMENT`
   (82,712) and `VW_ONT_INTERACTS_WITH` (1,350) appeared for free. The
   "who's connected to this account" query did not change a character.
   Bonus capability unlocked: `interacts_with` (shared-engagement graph) → warm
   intros / shortest path. Quote: "I added an entire object type and the
   business query didn't move."
   *(needs the SQL built first)*
6. **What I built (brief)** — Snowflake, node-edge model, three semantic models;
   credit Snowflake Labs repo + Medium "Ontology on Snowflake" series.
7. **Takeaway** — quotable line: *stable questions, evolving model underneath.*
8. **Soft CTA** — invite others who hit the same wall; link the repo.

---

## ASSETS NEEDED (screenshots — all SYNTHETIC data)

- [ ] Ontology diagram (Mermaid in DIAGRAMS.md or docs/architecture.drawio — render + screenshot)
- [x] BEFORE query — messy 4-way UNION across types (built; screenshot on CRM_KG_SYNTH, ACCOUNT:48)
- [x] AFTER query — single query on `VW_ONT_CONNECTED_TO` (built; runs on CRM_KG_SYNTH, ACCOUNT:48)
- [x] BEFORE/AFTER side-by-side (the hero shot) — captured (before.png/after.png), embedded in MEDIUM_ARTICLE_final.html
- [x] Clincher — Phase 2 done: added Engagement, VW_ONT_WORKS_FOR DDL byte-identical (before/after counts 4099/6074 unchanged; +VW_ONT_ENGAGEMENT 82712)
- [x] Query results table — CRM_KG_SYNTH, ACCOUNT:48 → 18 people, BEFORE and AFTER match

Screenshot source = **`ONTOLOGY_DB.CRM_KG_SYNTH`** (synthetic, safe). Never CRM_KG (real).

---

## Tone rules (check before publishing)

- First person, plain language, short paragraphs, sentence case.
- No jargon dumps, no buzzword stacking, no rule-of-three.
- No em dashes or en dashes in post copy (use periods, commas, parens).
- Lead with problem + payoff, not the tech stack.
- Tight: short post + carousel of 2 to 3 screenshots beats long-form.

### Required gate: /humanizer

Every section below is a placeholder until it passes the `/humanizer` skill.
Rule: draft copy, run it through `/humanizer`, paste the final version back
here. No section ships to LinkedIn without that pass. (Notes/tables in this
file are working notes, not post copy, so they skip the gate.)
