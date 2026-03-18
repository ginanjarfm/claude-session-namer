#!/usr/bin/env bash
# claude-session-namer installer
# Usage: curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/install.sh | bash

set -euo pipefail

SCRIPT_URL="https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/auto-name-session.sh"
INSTALL_DIR="$HOME/.claude/scripts"
INSTALL_PATH="$INSTALL_DIR/auto-name-session.sh"
SETTINGS_FILE="$HOME/.claude/settings.json"

echo "claude-session-namer installer"
echo "=============================="
echo ""

# Check dependencies
for cmd in jq python3 claude; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "Error: '$cmd' is required but not found in PATH."
    exit 1
  fi
done

# Download the script
echo "Downloading auto-name-session.sh..."
mkdir -p "$INSTALL_DIR"
curl -fsSL "$SCRIPT_URL" -o "$INSTALL_PATH"
chmod +x "$INSTALL_PATH"
echo "Installed to $INSTALL_PATH"

# Add the Stop hook to settings.json
echo ""
echo "Configuring Stop hook..."

if [[ ! -f "$SETTINGS_FILE" ]]; then
  echo '{}' > "$SETTINGS_FILE"
fi

# Check if a Stop hook already exists for auto-name-session
if grep -q "auto-name-session" "$SETTINGS_FILE" 2>/dev/null; then
  echo "Stop hook already configured — skipping."
else
  # Use python3 to merge the hook into existing settings (preserves everything)
  python3 -c "
import json, sys

with open('$SETTINGS_FILE') as f:
    settings = json.load(f)

hook_entry = {
    'hooks': [{
        'type': 'command',
        'command': 'bash ~/.claude/scripts/auto-name-session.sh 2>/dev/null || true',
        'timeout': 30
    }]
}

hooks = settings.setdefault('hooks', {})
stop_hooks = hooks.setdefault('Stop', [])
stop_hooks.append(hook_entry)

with open('$SETTINGS_FILE', 'w') as f:
    json.dump(settings, f, indent=2)
    f.write('\n')
"
  echo "Stop hook added to $SETTINGS_FILE"
fi

echo ""
echo "Done! Sessions will be auto-named when you exit."
echo "Try it: start a session, do some work, exit, then run 'claude -r' to see the name."
echo ""
echo "To uninstall: bash <(curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/uninstall.sh)"
