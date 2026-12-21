# Claude Code Configuration Template

This template configures the Claude Code CLI to use **Token Conductor**, an
Anthropic-compatible API gateway. Token Conductor handles authentication (via a
short-lived API key minted by the TCHelper binary) and routes requests to the
Claude models your organization provides.

> **Migrated from AWS Bedrock.** Earlier versions of this template used AWS
> Bedrock (`CLAUDE_CODE_USE_BEDROCK`, AWS profiles, GovCloud regions). That path
> is no longer used — Token Conductor replaces it. No AWS credentials are needed
> for Claude Code.

## Prerequisites

- Claude Code CLI installed (see installation below)
- **TCHelper** installed — the Token Conductor key helper binary
  (`/Library/Application Support/TCHelper/tc-darwin-arm64` on Apple Silicon macOS)
- Your organization's **Token Conductor gateway URL**
- SSL certificate installed (only if behind a corporate proxy)

## Installation

### 1. Install Claude Code CLI

```bash
# Download from https://claude.com/download, or use the installer, then:
mkdir -p ~/.local/bin
bash ~/Downloads/ClaudeCode-macOS-*/claude-code-installer --prefix="$HOME/.local/bin"

# Verify (~/.local/bin is already on PATH via the dotfiles zshrc)
claude --version
```

### 2. Install TCHelper (Token Conductor key helper)

Install the TCHelper binary from your organization's distribution. The default
location this template expects is:

```
/Library/Application Support/TCHelper/tc-darwin-arm64
```

`apiKeyHelper` runs this binary to fetch a fresh API key for every session, so
you never store a long-lived key on disk. Confirm it is executable and returns a
token:

```bash
"/Library/Application Support/TCHelper/tc-darwin-arm64"
```

### 3. Configure Claude Code Settings

```bash
mkdir -p ~/.claude
cp ~/dotfiles/templates/claude/settings.json.template ~/.claude/settings.json
cp ~/dotfiles/templates/claude/statusline.sh ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Then edit `~/.claude/settings.json`:

#### Update Placeholders

1. **Gateway URL**: Replace `YOUR_GATEWAY_HOST` with your Token Conductor
   hostname.
   ```bash
   sed -i '' "s#https://YOUR_GATEWAY_HOST#https://your-real-gateway.example.com#g" ~/.claude/settings.json
   ```

2. **TCHelper path**: If your TCHelper binary lives elsewhere (e.g. Intel macOS
   or a custom install), update `apiKeyHelper`. Note the backslash before the
   space in `Application\\ Support` — it must stay escaped in JSON.

3. **Model IDs**: Adjust if your gateway exposes different models. With
   `CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY` enabled, run `/model` inside
   Claude Code to see what the gateway offers.

#### Settings Explanation

```jsonc
{
  // Runs the TCHelper binary to mint a fresh API key per session
  "apiKeyHelper": "/Library/Application\\ Support/TCHelper/tc-darwin-arm64",

  "env": {
    // Token Conductor gateway (Anthropic-compatible endpoint)
    "ANTHROPIC_BASE_URL": "https://YOUR_GATEWAY_HOST",

    // Let Claude Code discover which models the gateway offers
    "CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY": "1",

    // Primary model, plus the models /model maps "sonnet" and "haiku" to
    "ANTHROPIC_MODEL": "claude-opus-4-8",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "claude-sonnet-5-5",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "claude-haiku-5-5",

    // Output and thinking token budgets
    "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "16384",
    "MAX_THINKING_TOKENS": "1024"
  },

  // Default model for new sessions (kept in sync with ANTHROPIC_MODEL above)
  "model": "claude-opus-4-8",

  // Custom status line: context bar, cost, git branch, and path
  "statusLine": { "type": "command", "command": "~/.claude/statusline.sh", "padding": 0 },

  "theme": "light"
}
```

> **Keep `ANTHROPIC_MODEL` and `model` in agreement.** The `ANTHROPIC_MODEL` env
> var overrides the `model` setting, so if they disagree, new windows open in
> whatever `ANTHROPIC_MODEL` names.

### 4. Install SSL Certificate (if behind a corporate proxy)

```bash
mkdir -p ~/.continue/certs
cp /path/to/YourOrgRootCertificate.crt ~/.continue/certs/
```

Then add to the `env` block in `settings.json`:

```json
"NODE_EXTRA_CA_CERTS": "/Users/yourusername/.continue/certs/YourOrgRootCertificate.crt"
```

See [../continue/README.md](../continue/README.md) for detailed certificate steps.

### 5. Verify Setup

```bash
claude --version
claude "What is 2+2?"
```

If configured correctly, Claude Code will mint a key via TCHelper, connect to the
Token Conductor gateway, and respond.

## Status Line

`statusline.sh` renders a custom status line at the bottom of Claude Code:

```
Opus 4.8 | █░░░░░░░░░ 8% | 💰 $0.70 | ⎇ main | ~/projects/app
```

- **Context bar** — 10-block meter of context-window usage (green → yellow at
  60% → red at 85%), using the native `context_window` field Claude Code provides.
- **Cost** — session cost with a 💰 icon, rounded to 2 decimals.
- **Branch** and **path** (home shortened to `~`).

Requires `jq` (`brew install jq`).

## Usage

```bash
claude "How do I reverse a string in Python?"

cd ~/projects/my-app
claude "Add error handling to the login function"

# One-off model override
ANTHROPIC_MODEL=claude-sonnet-5-5 claude "Quick task here"
```

## Troubleshooting

### "Command not found: claude"

`~/.local/bin` not on PATH. Reload the shell config or add it:
```bash
source ~/.zshrc
# or
export PATH="$HOME/.local/bin:$PATH"
```

### Authentication / 401 errors

**Cause**: TCHelper not returning a valid key, or the gateway URL is wrong.

**Solution**:
```bash
# Confirm TCHelper is installed and runs
ls -la "/Library/Application Support/TCHelper/"
"/Library/Application Support/TCHelper/tc-darwin-arm64"

# Confirm the gateway URL is set correctly
python3 -c "import json;print(json.load(open('$HOME/.claude/settings.json'))['env']['ANTHROPIC_BASE_URL'])"
```

### SSL certificate errors

**Symptoms**: `UNABLE_TO_VERIFY_LEAF_SIGNATURE`, `SELF_SIGNED_CERT_IN_CHAIN`

**Solution**:
1. Verify the cert is installed: `ls -la ~/.continue/certs/`
2. Check the `NODE_EXTRA_CA_CERTS` path in `settings.json`
3. Validate the cert: `openssl x509 -in ~/.continue/certs/*.crt -text -noout`

### Wrong model opens in new windows

`ANTHROPIC_MODEL` overrides the `model` setting. Make sure both name the same
model in `settings.json`.

### Environment variables not loading

```bash
ls -la ~/.claude/settings.json
python3 -m json.tool ~/.claude/settings.json   # validate JSON
```

## Security Notes

- **NEVER** commit API keys. TCHelper mints short-lived keys at runtime, so none
  are stored in this file.
- `settings.json` is safe to commit (env var config only, no secrets).
- Keep your organization's real gateway hostname out of public repos — this
  template uses the `YOUR_GATEWAY_HOST` placeholder for that reason.
- Certificate files (public root certs) are safe to commit if needed.

## See Also

- [Claude Code Documentation](https://docs.anthropic.com/claude-code)
- [Continue IDE Setup](../continue/README.md) — same gateway for VS Code
