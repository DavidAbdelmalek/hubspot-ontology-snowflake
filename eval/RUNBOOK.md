# A-vs-B agent eval — runbook (focused)

Goal: ask the same questions to two Snowflake Intelligence agents over the SAME
synthetic data, capture each one's generated SQL, score recall against frozen
gold. The only difference between the agents is the semantic layer they query.

## The two agents (Snowflake Intelligence UI)
- **CRM Eval - Baseline (typed layer)** — agent `CRM_EVAL_BASELINE_AGENT`,
  over `CRM_BASELINE_SV` (typed Contact/TeamMember/Account/Deal + all relations).
- **CRM Eval - Ontology (concept layer)** — agent `CRM_EVAL_ONTOLOGY_AGENT`,
  over `CRM_ONTOLOGY_SV` (Person/Company + pre-unified `connected_to`).

Both read `ONTOLOGY_DB.CRM_KG_SYNTH` (synthetic, shareable). Identical
instructions; single tool each.

## The question set
Ask EACH question to BOTH agents. The headline has 3 paraphrases (same intent,
different wording) to test phrasing robustness.

| ID | Question to type |
|----|------------------|
| Q1a | Who are all the people connected to account Example Corp? |
| Q1b | List everyone associated with the account Example Corp. |
| Q1c | Show every person linked to Example Corp, in any role. |
| Q2  | How many accounts are there in total? |
| Q3  | List the accounts in the Software industry. |

Q1 = the headline (cross-type, multi-route). Q2/Q3 = controls where the ontology
should NOT help (expected ties) — they prove the result isn't cherry-picked.

## What to capture (paste back per agent per question)
1. The number / rows the agent returned (e.g. "64 people", "30 rows").
2. The **generated SQL** (in the UI, open the query / "View SQL").

## Gold answers (frozen)
| ID | Gold |
|----|------|
| Q1a/b/c | 64 distinct people connected to Example Corp |
| Q2 | 50 accounts |
| Q3 | 7 accounts: Example Corp, Initech, Cyberdyne, Umbrella, Aperture, Acme, Wonka |

Gold queries are in `eval/gold.sql`.

## Scoring (done from the pasted SQL)
For each pasted agent SQL: re-execute it, set-compare returned IDs to gold.
- recall = matched / gold_total
- precision = matched / returned
- exact-set = recall==1 AND precision==1
Expected: Q1 recall — Ontology ~1.0 (64/64), Baseline well below (~30/64, drops
the deal-attached people). Q2/Q3 — both ~1.0 (tie).
