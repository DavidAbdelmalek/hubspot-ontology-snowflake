# Diagrams — CRM Ontology

All diagrams in Mermaid (render in GitHub, VS Code, most Markdown viewers).
This file is the single source of truth for the visual model. When the ontology
changes, update the relevant diagram here in the same session and note what
changed.

The model is a faithful 1:1 port of Snowflake-Labs/ontology-on-snowflake
(soccer) with CRM-friendly class names. Mapping:
Player→Contact, Coach→TeamMember, Club→Account, Match→Deal;
Person→Person, Organization→Company, Event→Opportunity.

---

## 1. Core ontology (Phase 1 — exact soccer port)

Root `Thing`; abstract Person / Company / Opportunity; concrete HubSpot objects
underneath. `is-a` = inheritance; the rest are concrete relations.

```mermaid
classDiagram
    direction BT

    class Thing
    class Person {
        name
        email
        created_date
    }
    class Company {
        name
        domain
        industry
    }
    class Opportunity {
        name
        amount
        stage
        close_date
    }

    class Contact {
        lifecycle_stage
        lead_source
        last_contacted
    }
    class TeamMember {
        role
        team
    }
    class Account {
        tier
        region
        arr
    }
    class Deal

    Thing <|-- Person
    Thing <|-- Company
    Thing <|-- Opportunity

    Person <|-- Contact
    Person <|-- TeamMember
    Company <|-- Account
    Opportunity <|-- Deal

    Contact --> Account : belongs_to
    TeamMember --> Account : manages
    Contact --> Deal : involved_in
    TeamMember --> Deal : owns
    Account --> Deal : concerns
```

### Concrete relations (mirror soccer)

| CRM relation | domain → range | soccer analog | inverse |
|---|---|---|---|
| `belongs_to`  | Contact → Account | PLAYS_FOR  | has_contact |
| `manages`     | TeamMember → Account | COACHES | managed_by |
| `involved_in` | Contact → Deal | PLAYED_IN | has_participant |
| `owns`        | TeamMember → Deal | (extension of PLAYED_IN) | owned_by |
| `concerns`    | Account → Deal | HOME_TEAM/AWAY_TEAM | involves |

### Abstract relations (generated views union the concretes)

- `works_for` (Person → Company) = `belongs_to` ∪ `manages`
- `participates_in` (Person → Opportunity) = `involved_in` ∪ `owns`
- `affiliated_with` (Company → Opportunity) = `concerns`
- `connected_to` (Person → Company) = `belongs_to` ∪ `manages` ∪ `involved_in`
  (via a deal `concerns` the account) ∪ `owns` (via a deal `concerns` the
  account)  ← powers the headline

Headline question — "all people connected to an account" — is one query on
`connected_to`, stable as the model grows.

### Interfaces (from reference)

`Named` (has name), `Temporal` (has validity dates), `Locatable` (has location).

---

## 2. Phase 2 extension — Engagement + interacts_with (NOT in core)

Added AFTER the core works. This is the live demo of the headline promise:
**add a new class and edge, and the `works_for` / connected-to-account query does
not change.** Also unlocks the graph payoff (warm-intro paths, articulation
points). Kept off the baseline on purpose (mirrors the reference keeping its
graph/SPCS layer optional).

```mermaid
classDiagram
    direction BT
    class Thing
    class Engagement {
        type
        timestamp
        subject
    }
    class Email
    class Meeting
    class Call
    class Person

    Thing <|-- Engagement
    Engagement <|-- Email
    Engagement <|-- Meeting
    Engagement <|-- Call

    Engagement --> Person : regarding
    Person --> Person : interacts_with
```

- `regarding`: Engagement → Contact / Deal / Account
- `interacts_with`: Person ↔ Person, derived from shared engagements (the
  inference centerpiece). Capped to small engagements to skip mass-email blasts.

---

## 3. Five-layer architecture (data flow)

```mermaid
flowchart BT
    subgraph LZ["Source: LZ.HUBSPOT (Fivetran)"]
        SRC["CONTACT, OWNER, COMPANY, DEAL,<br/>+ association tables"]
    end
    subgraph S["CRM_SRC (ported idl staging/link views)"]
        V["V_SRC_CONTACT/OWNER/ACCOUNT/DEAL<br/>+ V_SRC_BELONGS_TO/MANAGES/INVOLVED_IN/OWNS/CONCERNS"]
    end
    subgraph L1["1 - Physical layer"]
        KGN["KG_NODE"]
        KGE["KG_EDGE"]
    end
    subgraph L2["2 - Ontology metadata"]
        ONT["ONT_CLASS, ONT_RELATION_DEF,<br/>ONT_CLASS_MAP, ONT_REL_MAP, ONT_RULE"]
    end
    subgraph L3["3 - Concrete views"]
        VC["V_CONTACT, V_TEAMMEMBER, V_ACCOUNT, V_DEAL<br/>+ relation views"]
    end
    subgraph L4["4 - Abstract views (generated)"]
        VW["VW_ONT_PERSON, VW_ONT_COMPANY,<br/>VW_ONT_OPPORTUNITY, VW_ONT_WORKS_FOR,<br/>VW_ONT_CONNECTED_TO"]
    end
    subgraph L5["5 - Semantic models"]
        SM["concrete.yml, ontology.yml,<br/>governance.yml"]
    end

    SRC --> V --> KGN
    V --> KGE
    KGN --> VC
    KGE --> VC
    VC --> VW
    ONT -. drives generation .-> VW
    VW --> SM
    VC --> SM
```

Note: SPCS / NetworkX graph service (the reference repo's 6th piece) is OUT OF
SCOPE for now.

---

## 4. Physical layer detail (node/edge schema)

```mermaid
erDiagram
    KG_NODE {
        string NODE_ID PK
        string NODE_TYPE "CONTACT / TEAMMEMBER / ACCOUNT / DEAL"
        string NAME
        variant PROPS "type-specific fields"
        timestamp TS_INGESTED
    }
    KG_EDGE {
        string EDGE_ID PK
        string SRC_ID FK
        string DST_ID FK
        string EDGE_TYPE "BELONGS_TO / MANAGES / INVOLVED_IN / OWNS / CONCERNS"
        float WEIGHT
        variant PROPS
        date EFFECTIVE_START
        date EFFECTIVE_END
    }
    KG_NODE ||--o{ KG_EDGE : "SRC_ID"
    KG_NODE ||--o{ KG_EDGE : "DST_ID"
```
