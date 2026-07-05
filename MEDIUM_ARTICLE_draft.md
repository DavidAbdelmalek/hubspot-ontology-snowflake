# I tried to make the plain layer win

### An ontology vs a plain semantic layer for an AI agent, tested on real HubSpot data in Snowflake.

There's one CRM question I have rewritten more times than I want to admit: who are all the people connected to this account?

It sounds trivial. It isn't. A contact belongs to the account. So does the account's owner. So does every contact attached to one of the account's deals. So does whoever owns those deals. Four different ways a person can be "connected," sitting in four different tables. Every time someone added a new kind of relationship, my query grew another branch.

So when people started saying an ontology fixes this, and that it especially helps an AI agent answer the question, I was skeptical. It sounded like architecture-astronaut talk. I decided to prove the opposite: that a plain, well-built semantic layer does the job just fine, and the ontology is overkill.

I was wrong, but not in the way you'd expect.

## The setup

I loaded real HubSpot data into Snowflake (contacts, owners, companies, deals, engagements) and built two things over the exact same data.

The first is a plain typed semantic layer: Contact, TeamMember, Account, Deal, and all the relationships between them, exposed as a normal text-to-SQL model. This is what a competent engineer ships. The second is an ontology layer: the same data, but with abstract concepts (Person, Company) and one extra view, `connected_to`, that pre-unifies the four routes a person can reach an account.

Then I put a Snowflake Intelligence agent on each one, with identical instructions, and asked both the same question. Same data, same model, same agent. The only difference is the layer it queries. I scored every answer against a hand-checked gold set.

For the hero account in my synthetic copy, the true answer is 64 people: 30 contacts who belong directly, 30 contacts attached through deals, 1 owner who manages the account, and 3 owners who own its deals.

## What the plain layer's agent did

I asked the baseline agent: "Who are all the people connected to account Example Corp?"

It answered, confidently: "Here are all 30 contacts connected to Example Corp." Thirty. It found the contacts that belong directly to the account and stopped there. Here is the SQL it wrote:

```sql
SELECT DISTINCT c.full_name, c.lifecycle_stage
FROM v_belongs_to bt
JOIN v_contact c ON bt.contact_id = c.contact_id
JOIN v_account a ON bt.account_id = a.account_id
WHERE a.company_name ILIKE '%Example Corp%';
```

Its own reasoning gave it away: "In this CRM model, contacts belong to accounts via the belongs_to table. I need to join contact with belongs_to and account." It reasoned about one relationship, wrote a clean query for it, and called the job done. It never considered the owner, the deals, or the people on those deals. And nothing in its answer hinted that 34 people were missing. It didn't lose loudly. It lost silently, and told me it was finished.

That is the real danger. A wrong number that looks complete is worse than an error.

## What the ontology's agent did

Same question, ontology layer:

> Here are all 64 distinct people connected to account Example Corp, broken down by connection type:
> - 30 Contacts directly belong to the account
> - 30 Contacts are involved in deals with the account
> - 1 Team Member manages the account
> - 3 Team Members own deals associated with the account

Sixty-four. All of them. The query it wrote was one join, not four:

```sql
SELECT p.id AS person_id, p.subtype AS person_type, ct.via_rel AS connection_type
FROM vw_ont_connected_to ct
JOIN v_account a ON ct.object_id = a.account_id
JOIN vw_ont_person p ON ct.subject_id = p.id
WHERE a.company_name ILIKE 'Example Corp';
```

The agent didn't have to know there were four routes. It asked one view, `connected_to`, and the four routes were already inside it.

## Then I tried harder to make the plain layer win

Here's the part I didn't expect. I went back to the baseline agent and rephrased the question: "Show every person linked to Example Corp, in any role."

This time it got all 64. Prompted with "in any role," it went looking for more relationships, found the owner and the deal routes, and unioned them together.

So the plain layer can get the right answer. But only because I told it to look in every role. I had to already know that "connected" hides four routes, and nudge the agent toward them. The ontology never needed that from me. However I phrased the question, it returned 64.

That is the whole point, and it took me trying to break it to see it. The ontology doesn't make the agent smarter. It moves the knowledge of how people connect to an account out of the user's head and into the model, where it belongs.

Here is the full run. Q1 is the headline question in three phrasings. Q2 and Q3 are controls, simple questions where the ontology should not help.

```
question                          gold   ontology   baseline
"who's connected"                  64     64 (1.0)   30 (0.47)
"everyone associated"              64     64 (1.0)   31 (0.48)
"every person, in any role"        64     64 (1.0)   64 (1.0)
total accounts                     50     50         50
software-industry accounts          7      7          7
```

The ontology answers correctly no matter how you ask. The plain layer is right only when the phrasing already encodes the answer's shape. And the controls tie, which matters: the ontology isn't magically better at everything. It wins exactly where hidden, multi-route traversal is the trap, and nowhere else. That is what makes the result believable instead of a rigged demo.

## Why one view beats four joins

The trick isn't clever SQL. It's where the model lives.

In the ontology, the fact that a Person can be a Contact or a TeamMember is two rows in a metadata table, not a block of code:

```sql
INSERT INTO ont_class_map (class_name, concrete_view, id_col, subtype_value) VALUES
  ('Person', 'V_CONTACT',    'CONTACT_ID',    'Contact'),
  ('Person', 'V_TEAMMEMBER', 'TEAMMEMBER_ID', 'TeamMember');
```

Same for relationships. "A Person works for a Company" is just the union of "a Contact belongs to an Account" and "an owner manages an Account," again as data:

```sql
INSERT INTO ont_rel_map (rel_name, concrete_view, ...) VALUES
  ('works_for', 'V_BELONGS_TO', ...),
  ('works_for', 'V_MANAGES',    ...);
```

A small generator reads those rows and writes the abstract views. When I add a new kind of person next quarter, I add a row. The `connected_to` view picks it up. The agent's query does not change. The question, "who's connected to this account," stays one stable query while the model underneath it grows.

That's the thing the plain layer can't give you: not a smarter answer, a more stable one.

## What I built

Five layers on Snowflake: a node-and-edge physical store, an ontology described as metadata, generated abstract views, three Cortex Analyst semantic models, and the two agents I tested. The idea, and the original soccer-themed demo, comes from the Snowflake Labs `ontology-on-snowflake` project and its companion Medium series. My contribution was porting it to a CRM, running it on real HubSpot data, and scoring whether the ontology actually helps an agent. The code is in the repo. (All numbers and names shown here are from a synthetic copy; the real data never leaves our account.)

## The takeaway

I set out to show that a plain semantic layer is enough. It is, right up until the question depends on knowledge the asker doesn't have. An ontology is just a way of putting that knowledge in the model instead of the prompt. Stable questions, an evolving model underneath.

If you've rewritten the "who's connected to this account" query one too many times, I'd love to hear how you've handled it. Repo and details in the comments.

---
<!-- ASSETS: drop the two hero screenshots here -->
<!-- 1. Baseline agent: "all 30 contacts" (panel: CRM_BASELINE_SV) -->
<!-- 2. Ontology agent: "64 distinct people" + 4-route breakdown (panel: CRM_ONTOLOGY_SV) -->
<!-- Place side by side after "What the ontology's agent did", or as a 2-image gallery near the score table. -->
