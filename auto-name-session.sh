#!/usr/bin/env bash
# claude-session-namer — Auto-name Claude Code sessions on stop.
# https://github.com/ginanjarfm/claude-session-namer
#
# Reads session_id from the Stop hook stdin JSON, extracts the first
# user message, calls claude -p (haiku) for a kebab-case summary,
# and appends a custom-title entry to the session JSONL so that
# `claude -r` shows a meaningful name instead of a random slug.

set -uo pipefail

INPUT=$(cat)
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')
[[ -z "$SESSION_ID" ]] && exit 0

# Use transcript_path from stdin if available, otherwise search
JSONL=$(echo "$INPUT" | jq -r '.transcript_path // empty')
if [[ -z "$JSONL" || ! -f "$JSONL" ]]; then
  for f in "$HOME"/.claude/projects/*/"${SESSION_ID}.jsonl"; do
    [[ -f "$f" ]] && JSONL="$f" && break
  done
fi
[[ -z "$JSONL" || ! -f "$JSONL" ]] && exit 0

# Skip if already named (user used /rename or -n flag)
tail -c 65536 "$JSONL" | grep -q '"type":"custom-title"' && exit 0

# Extract first user message text
FIRST_MSG=$(python3 -c "
import json, sys
with open(sys.argv[1]) as f:
    for line in f:
        try:
            data = json.loads(line)
        except:
            continue
        if data.get('type') != 'user':
            continue
        msg = data.get('message', {})
        content = msg.get('content', '')
        if isinstance(content, str):
            text = content
        elif isinstance(content, list):
            text = ' '.join(
                c.get('text', '')
                for c in content
                if isinstance(c, dict) and c.get('type') == 'text'
            )
        else:
            continue
        if text.strip():
            print(text.strip()[:200])
            break
" "$JSONL" 2>/dev/null)
[[ -z "$FIRST_MSG" ]] && exit 0

# Generate a kebab-case slug via claude (haiku, no session persistence)
SLUG=$(claude -p --no-session-persistence --model haiku \
  "Output ONLY a kebab-case slug (3-5 words, lowercase, hyphens only). No quotes, no explanation, no punctuation. Summarize: ${FIRST_MSG}" \
  2>/dev/null | tr -d '[:space:]' | head -c 60)

# Sanitize: only lowercase letters, numbers, hyphens
SLUG=$(echo "$SLUG" | sed 's/[^a-z0-9-]//g' | sed 's/--*/-/g' | sed 's/^-//;s/-$//')
[[ -z "$SLUG" ]] && exit 0

# Append custom-title entry to the session JSONL
echo "{\"type\":\"custom-title\",\"customTitle\":\"$SLUG\",\"sessionId\":\"$SESSION_ID\"}" >> "$JSONL"
