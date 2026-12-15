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
| AR-003 | Command Center console set (room art pilot) | M2 | approved (models delivered) |
| AR-004 | Barracks room set | M2 | queued (pilot passed; awaiting go) |
| AR-005 | Mess Hall room set | M2 | queued (pilot passed; awaiting go) |
| AR-006 | Generator Room room set | M2 | queued (pilot passed; awaiting go) |
| AR-007 | Storage room set | M2 | queued (pilot passed; awaiting go) |
