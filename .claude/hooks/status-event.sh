#!/bin/bash
# Status-board feed. Appends ONE small JSON line per hook event to
# production/session-state/agent-events.jsonl (gitignored, local only).
# tools/status-board/serve.py reads that file and draws the avatar board.
#
# Observation only: this hook never blocks, never prints, never touches the
# network, and records no prompts, file contents or command text -- only the
# event name, session id, agent type, tool name and a file's base name.
# Reads stdin once; any failure exits 0 so it can never stall a session.

if [ -f "project.yaml" ] || [ -d ".claude" ]; then ROOT="$PWD"
elif [ -n "${CLAUDE_PROJECT_DIR:-}" ] && [ -d "${CLAUDE_PROJECT_DIR}" ]; then ROOT="$CLAUDE_PROJECT_DIR"
else ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." 2>/dev/null && pwd)"; fi
cd "$ROOT" 2>/dev/null || exit 0

INPUT=$(cat)
field() { printf '%s' "$INPUT" | grep -oE "\"$1\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -1 | sed -E "s/^\"$1\"[[:space:]]*:[[:space:]]*\"//; s/\"\$//" | tr -d '\\"' ; }

EVENT=$(field hook_event_name)
[ -z "$EVENT" ] && EVENT="${1:-unknown}"
SESSION=$(field session_id | cut -c1-8)
AGENT=$(field agent_type)
TOOL=$(field tool_name)
FILE=$(printf '%s' "$INPUT" | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed -E 's/^"file_path"[[:space:]]*:[[:space:]]*"//; s/"$//; s#\\\\#/#g' | tr -d '"')
FILE="${FILE##*/}"
FILE=$(printf '%s' "$FILE" | cut -c1-60)
MSG=$(field notification_type)

DIR="production/session-state"
mkdir -p "$DIR" 2>/dev/null || exit 0
printf '{"t":%s,"event":"%s","session":"%s","agent":"%s","tool":"%s","file":"%s","note":"%s"}\n' \
  "$(date +%s)" "$EVENT" "$SESSION" "$AGENT" "$TOOL" "$FILE" "$MSG" >> "$DIR/agent-events.jsonl" 2>/dev/null

# keep the feed small: trim to the newest 2000 lines when it passes 4000
if [ "$(wc -l < "$DIR/agent-events.jsonl" 2>/dev/null || echo 0)" -gt 4000 ]; then
  tail -n 2000 "$DIR/agent-events.jsonl" > "$DIR/agent-events.tmp" 2>/dev/null && mv "$DIR/agent-events.tmp" "$DIR/agent-events.jsonl"
fi
exit 0
