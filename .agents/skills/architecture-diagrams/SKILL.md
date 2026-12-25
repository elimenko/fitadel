---
name: architecture-diagrams
description: Draw Mermaid diagrams of the system and of changes to it, the same way every time. Use when writing the Diagrams section of an OpenSpec design.md, an ADR or a doc in docs/architecture, or when asked to "draw", "visualize" or "diagram" components, a flow, a data model or a lifecycle.
---

# Architecture diagrams

Diagrams show a reviewer what a change does to the system before they read the code.
Everything is Mermaid in Markdown: GitHub renders it in files and pull requests, and
CI parses it (`node tools/docs/check-mermaid.mjs`).

## 1. Pick the diagrams

| The change…                                             | Draw                                           |
| ------------------------------------------------------- | ---------------------------------------------- |
| adds, changes or removes a component or a connection    | **Components** (`flowchart LR`)                |
| adds or changes an interaction: a request, event, retry | **Sequence** (`sequenceDiagram`), one per flow |
| adds or changes tables or relationships                 | **Entity-relationship** (`erDiagram`)          |
| adds or changes a lifecycle (statuses, transitions)     | **State** (`stateDiagram-v2`)                  |

Draw every kind that applies. If none does, say why in one line (for example, "a
change inside one module: no new component, interaction, table or lifecycle").

## 2. Components

Start from `docs/architecture/overview.md`: copy the components the change touches
plus their direct neighbors, with the same ids and labels. Keep it to about 15 nodes.

- **Shapes:** `([...])` clients, `[...]` services and the gateway, `[(...)]` databases
  and stores, `>...]` Kafka topics, `{{...}}` external systems. `subgraph` for groups
  (clients, services, data, external).
- **Arrows:** solid `-->` for synchronous calls, dashed `-.->` for asynchronous ones
  (events, background jobs, telemetry). Label every arrow with the protocol and what
  it carries: `-->|gRPC GetFood|`, `-.->|Kafka diary.food-logged|`, `-->|HTTP /api/diary/*|`,
  `-->|SQL|`.
- **Marking the change:** draw the state after the change, and mark what's different.
  Say it in the label too, so the diagram reads without color: `recent[recent foods<br/>(new)]`.

  ```
  classDef new fill:#d9f2d9,stroke:#2e7d32,color:#000
  classDef changed fill:#fff3c4,stroke:#b7791f,color:#000
  classDef removed fill:#fde2e2,stroke:#c53030,color:#000,stroke-dasharray:5 5
  class recent new
  ```

  For a new or changed connection, add `(new)` or `(changed)` to the arrow's label.
  Add a separate "before" diagram only when connections are removed or rerouted and
  the "after" alone would hide what was there.

## 3. Sequence

- Participants named as in the overview: `participant D as diary`.
- `autonumber`, so the review can refer to steps.
- Synchronous calls `->>` with replies `-->>`; asynchronous messages `-)`.
- Show at least one failure path with `alt` (timeout, invalid input, a duplicate event)
  when the change handles one.
- No `;` in message text: Mermaid reads it as the end of a statement.

## 4. Entity-relationship and state

- `erDiagram`: only the tables the change adds or alters, plus the ones they reference.
  Mark primary and foreign keys (`PK`, `FK`) and write `(new)` in a comment line above
  new tables.
- `stateDiagram-v2`: every state and the event that causes each transition; `[*]` for
  the start and end.

## 5. Check and keep current

- Run `node tools/docs/check-mermaid.mjs <file>`; it reports the line of a diagram that
  doesn't parse.
- When a change that alters components or connections is archived, update the
  overview diagram to the new "after" state, without the change markings.
