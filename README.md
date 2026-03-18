# claude-session-namer

Auto-name your [Claude Code](https://docs.anthropic.com/en/docs/claude-code) sessions so `claude -r` shows meaningful names instead of random slugs.

## The Problem

When you run `claude -r` to resume a session, you see a list like this:

```
shimmering-popping-dusk          12 minutes ago   /Users/you/Projects/app
gleaming-crystal-reef             2 hours ago      /Users/you
wandering-marble-fox              3 hours ago      /Users/you/Projects/api
```

Good luck remembering which one was debugging the auth bug.

## The Solution

claude-session-namer adds a [Stop hook](https://docs.anthropic.com/en/docs/claude-code/hooks) that automatically names sessions when you exit. It uses Haiku to summarize your first message into a short kebab-case slug:

```
fix-auth-login-redirect           12 minutes ago   /Users/you/Projects/app
setup-ssh-server-windows          2 hours ago      /Users/you
refactor-api-rate-limiting        3 hours ago      /Users/you/Projects/api
```

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/install.sh | bash
```

Or manually:

```bash
# 1. Download the script
mkdir -p ~/.claude/scripts
curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/auto-name-session.sh \
  -o ~/.claude/scripts/auto-name-session.sh
chmod +x ~/.claude/scripts/auto-name-session.sh

# 2. Add the Stop hook to ~/.claude/settings.json
# (merge into your existing settings — don't replace the file)
```

Add this to your `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/scripts/auto-name-session.sh 2>/dev/null || true",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

## Uninstall

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ginanjarfm/claude-session-namer/main/uninstall.sh)
```

## How It Works

1. **Stop hook fires** when you exit a Claude Code session
2. **Reads the session JSONL** to extract your first message
3. **Calls `claude -p --model haiku`** to generate a 3-5 word kebab-case slug
4. **Appends a `custom-title` entry** to the session JSONL file
5. **`claude -r` picks it up** — the resume picker reads the last 64KB of each session file

Sessions you've already named with `/rename` or `claude -n` are skipped.

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) (v2.1+)
- `jq` — JSON processor
- `python3` — for parsing session JSONL
- A valid Claude subscription (Haiku is used for slug generation)

## Examples

| First message | Auto-generated name |
|---|---|
| "Fix the login bug in auth service" | `fix-login-bug-auth-service` |
| "ssh into lab-core, check the default user" | `ssh-lab-core-default-user` |
| "How to check ssh server at windows 11" | `check-ssh-server-windows-11` |
| "When I hit claude -r I got so many confusing..." | `auto-rename-resume-sessions` |

## Tips

- You can still use `/rename` or `-n` to override — the hook skips already-named sessions
- The Haiku call adds ~2-3 seconds when exiting a session
- Session names appear in `claude -r` and in your terminal tab title
- The hook uses `--no-session-persistence` so the Haiku call itself won't clutter your session list

## Known Limitations

- The resume picker reads the **last 64KB** of each session JSONL. For extremely long sessions, earlier `custom-title` entries can scroll out of that window. This hook appends at the very end, so it's always within range.
- Naming is based on the **first user message** only. If your session pivots to a completely different topic, the name won't reflect that (use `/rename` in those cases).

## License

[MIT](LICENSE)
