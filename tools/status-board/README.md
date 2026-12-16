# Agent status board

A local avatar board showing which Claude Code agents are working, waiting or resting.

- Feed: `.claude/hooks/status-event.sh` appends one small JSON line per hook event to
  `production/session-state/agent-events.jsonl` (gitignored). It records event name, session id,
  agent type, tool name and a file's base name only. No prompts, file contents or commands.
- Board: `python tools/status-board/serve.py` then open http://127.0.0.1:8765 (local only).
  `--demo` writes fake activity so you can see the look.
- Hooks load when Claude Code starts, so restart Claude Code once after pulling this.
- Only sessions on the PC running these hooks appear. Cloud threads are on the hosted status page.
- To remove: delete the `status-event.sh` entries from `.claude/settings.json`.
