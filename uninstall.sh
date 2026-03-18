#!/usr/bin/env bash
# claude-session-namer uninstaller
# Usage: bash <(curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/uninstall.sh)

set -euo pipefail

INSTALL_PATH="$HOME/.claude/scripts/auto-name-session.sh"
SETTINGS_FILE="$HOME/.claude/settings.json"

echo "claude-session-namer uninstaller"
echo "================================"
echo ""

# Remove the script
if [[ -f "$INSTALL_PATH" ]]; then
  rm "$INSTALL_PATH"
  echo "Removed $INSTALL_PATH"
else
  echo "Script not found at $INSTALL_PATH — skipping."
fi

# Remove the Stop hook from settings.json
if [[ -f "$SETTINGS_FILE" ]] && grep -q "auto-name-session" "$SETTINGS_FILE" 2>/dev/null; then
  python3 -c "
import json

with open('$SETTINGS_FILE') as f:
    settings = json.load(f)

hooks = settings.get('hooks', {})
stop_hooks = hooks.get('Stop', [])

# Remove entries that reference auto-name-session
stop_hooks = [
    h for h in stop_hooks
    if not any(
        'auto-name-session' in hook.get('command', '')
        for hook in h.get('hooks', [])
    )
]

if stop_hooks:
    hooks['Stop'] = stop_hooks
else:
    hooks.pop('Stop', None)

if not hooks:
    settings.pop('hooks', None)

with open('$SETTINGS_FILE', 'w') as f:
    json.dump(settings, f, indent=2)
    f.write('\n')
"
  echo "Removed Stop hook from $SETTINGS_FILE"
else
  echo "No hook found in settings — skipping."
fi

echo ""
echo "Done! claude-session-namer has been uninstalled."
echo "Note: Existing session names are preserved — they won't be removed."
