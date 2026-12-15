# Asset requests

Shared queue between Claude, Codex and Louis. One file per asset (or tight set),
named `AR-###-short-name.md`, copied from [_template.md](_template.md).

**Status flow:** `requested` → `in progress` → `delivered` → `approved` (Louis)
— or `changes requested` with a note.

Deliver files to the `Deliver to` path. Placeholders made by Claude in-engine
don't need a request; requests are for art that replaces them.

| ID | Asset | Milestone | Status |
|---|---|---|---|
| AR-001 | Rock and floor tile set | M1 | requested |
| AR-002 | Worker character (placeholder-plus) | M3 | requested |
| AR-003 | Command Center console set | M2 | requested |
