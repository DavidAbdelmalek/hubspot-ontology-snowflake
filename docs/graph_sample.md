# Sample subgraph — one account's neighborhood

Synthetic data (`CRM_KG_SYNTH`). One account (Example1 Inc) and everything one
hop away: its contacts, its owner, its deals, and the people on those deals.
Colours = node type. This is what `KG_NODE`/`KG_EDGE` looks like as a graph.

```mermaid
flowchart LR
    ACC["Example1 Inc<br/><i>Account</i>"]
    C1["Felix Becker<br/><i>Contact</i>"]
    C2["Paul Lopez<br/><i>Contact</i>"]
    C3["Klara Reed<br/><i>Contact</i>"]
    C4["Rosa Olsen<br/><i>Contact</i>"]
    C5["Greta Evans<br/><i>Contact</i>"]
    T1["Pat Park<br/><i>TeamMember</i>"]
    T2["Lee Roy<br/><i>TeamMember</i>"]
    D1["Analytics POC<br/><i>Deal</i>"]
    D2["BI Rollout<br/><i>Deal</i>"]

    C1 -->|belongs_to| ACC
    C2 -->|belongs_to| ACC
    T1 -->|manages| ACC
    ACC -->|concerns| D1
    ACC -->|concerns| D2
    C5 -->|involved_in| D1
    C3 -->|involved_in| D1
    C3 -->|involved_in| D2
    C4 -->|involved_in| D2
    T1 -->|owns| D1
    T2 -->|owns| D2

    classDef acc fill:#dae8fc,stroke:#6c8ebf;
    classDef con fill:#d5e8d4,stroke:#3f7f37;
    classDef team fill:#ffe6cc,stroke:#d79b00;
    classDef deal fill:#fff2cc,stroke:#d6b656;
    class ACC acc;
    class C1,C2,C3,C4,C5 con;
    class T1,T2 team;
    class D1,D2 deal;
```

Read it as the headline question made visual: **everyone connected to
Example1 Inc** = the contacts pointing in (`belongs_to`), the owner (`manages`), plus
people reachable through its deals (`concerns` → `involved_in` / `owns`). The
ontology's `works_for` view returns the direct ones in a single query; the deal
paths are one more hop.
