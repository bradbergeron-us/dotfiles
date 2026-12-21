# Continue IDE Configuration Template

This template configures the Continue IDE extension to use **Token Conductor**, an
Anthropic-compatible API gateway, for Claude models.

> **Migrated from AWS Bedrock.** Earlier versions of this template used the
> `bedrock` provider with an AWS profile and region. That path is no longer used —
> Continue now talks to the Token Conductor gateway via the `anthropic` provider.
> No AWS credentials, profile, or region are needed.

## Prerequisites

- Continue IDE extension for VS Code
- **TCHelper** installed — the Token Conductor key helper binary
  (`/Library/Application Support/TCHelper/tc-darwin-arm64` on Apple Silicon macOS)
- Your organization's **Token Conductor gateway URL**
- SSL certificate installed (only if behind a corporate proxy)

## Installation

```bash
mkdir -p ~/.continue
cp ~/dotfiles/templates/continue/config.yaml.template ~/.continue/config.yaml
```

Then edit `~/.continue/config.yaml` to customize for your environment.

## Configuration Steps

### 1. Update Model Configuration

Replace these placeholders in `config.yaml`:

```yaml
# Token Conductor gateway hostname
apiBase: https://YOUR_GATEWAY_HOST

# Model ID exposed by your gateway
model: claude-opus-4-8
```

Each model entry uses the `anthropic` provider pointed at your gateway:

```yaml
models:
  - name: Token Conductor - Claude Opus 4.8
    provider: anthropic
    model: claude-opus-4-8
    apiBase: https://YOUR_GATEWAY_HOST
    apiKey: ${{ env.ANTHROPIC_API_KEY }}
```

Common model IDs your gateway may expose:
- `claude-opus-4-8` (primary)
- `claude-sonnet-5-5`
- `claude-haiku-5-5`

### 2. Export the API Key from TCHelper

Unlike Claude Code's `apiKeyHelper`, Continue reads a static `apiKey` value, so
export a fresh key into your shell before launching VS Code:

```bash
export ANTHROPIC_API_KEY="$(/Library/Application\ Support/TCHelper/tc-darwin-arm64)"
```

The config reads this via `apiKey: ${{ env.ANTHROPIC_API_KEY }}`. When the token
expires, re-export it and reload the VS Code window.

### 3. Install SSL Certificate (if behind corporate proxy)

If your organization uses a custom SSL certificate (e.g., Zscaler), you'll need to install it.

#### Obtaining the Certificate

Ask your IT department for your organization's root certificate, or export it from your browser:

**From Chrome/Edge:**
1. Visit any HTTPS site
2. Click the lock icon → Connection is secure → Certificate is valid
3. Certificate Viewer → Details → Export
4. Save as `YourOrgRootCertificate.crt`

**From Firefox:**
1. Preferences → Privacy & Security → View Certificates
2. Authorities tab → Select your org's certificate
3. Export → Save as `YourOrgRootCertificate.crt`

#### Installing the Certificate

```bash
# Create certs directory
mkdir -p ~/.continue/certs

# Copy certificate
cp /path/to/YourOrgRootCertificate.crt ~/.continue/certs/

# Add to Node.js environment
echo 'export NODE_EXTRA_CA_CERTS="$HOME/.continue/certs/YourOrgRootCertificate.crt"' >> ~/.zshrc.local

# Reload shell
source ~/.zshrc
```

#### System Keychain (optional but recommended)

Install to macOS System Keychain for system-wide trust:
```bash
sudo security add-trusted-cert -d -r trustRoot \
  -k /Library/Keychains/System.keychain \
  ~/.continue/certs/YourOrgRootCertificate.crt
```

### 4. Verify Setup

```bash
# Confirm TCHelper returns a token and the key is exported
export ANTHROPIC_API_KEY="$(/Library/Application\ Support/TCHelper/tc-darwin-arm64)"
echo "${ANTHROPIC_API_KEY:+key is set}"

# Test Continue in VS Code
# 1. Open VS Code
# 2. Open Continue panel (Cmd+L or click Continue icon)
# 3. Type a test prompt: "Hello, can you help me write code?"
```

## Customization

### Adding Additional Models

You can add more models to support different use cases:

```yaml
models:
  - name: Token Conductor - Claude Sonnet 5.5
    provider: anthropic
    model: claude-sonnet-5-5
    apiBase: https://YOUR_GATEWAY_HOST
    apiKey: ${{ env.ANTHROPIC_API_KEY }}
    roles: [chat, edit]

  - name: Token Conductor - Claude Haiku 5.5 (Fast)
    provider: anthropic
    model: claude-haiku-5-5
    apiBase: https://YOUR_GATEWAY_HOST
    apiKey: ${{ env.ANTHROPIC_API_KEY }}
    roles: [chat]
    defaultCompletionOptions:
      temperature: 0.3
      maxTokens: 4096
```

### Custom Rules

Modify the `rules` section to customize AI behavior:

```yaml
rules:
  - Use TypeScript for all JavaScript code
  - Follow Airbnb style guide for JavaScript/TypeScript
  - Always include JSDoc comments for public functions
  - Write Jest tests for all new functions
  - Use functional programming patterns when possible
```

### Context Providers

Enable/disable context providers based on your workflow:

```yaml
context:
  - provider: codebase      # Semantic code search
  - provider: code          # Code snippets
  - provider: open          # Open files
  - provider: problems      # Linter errors
  - provider: currentFile   # Current file
  - provider: docs          # Documentation
  - provider: diff          # Git diff
  - provider: folder        # Folder tree
  - provider: terminal      # Terminal output
  # - provider: postgres    # Database schema (requires setup)
  # - provider: database    # General database
```

## Troubleshooting

### "Unable to invoke model" error

**Cause**: The gateway URL is wrong, or `ANTHROPIC_API_KEY` is missing/expired.

**Solution**:
1. Confirm `apiBase` in `config.yaml` points to your Token Conductor gateway
2. Re-export the key and reload the window:
   ```bash
   export ANTHROPIC_API_KEY="$(/Library/Application\ Support/TCHelper/tc-darwin-arm64)"
   ```

### SSL Certificate errors

**Symptoms**: `UNABLE_TO_VERIFY_LEAF_SIGNATURE`, `CERT_HAS_EXPIRED`, `SELF_SIGNED_CERT_IN_CHAIN`

**Solution**: Install your organization's root certificate (see step 3 above)

### Authentication / 401 errors

**Cause**: TCHelper not returning a valid key, or the key wasn't exported into the
shell that launched VS Code.

**Solution**:
```bash
# Confirm TCHelper is installed and runs
ls -la "/Library/Application Support/TCHelper/"
"/Library/Application Support/TCHelper/tc-darwin-arm64"

# Re-export the key, then relaunch VS Code from that shell
export ANTHROPIC_API_KEY="$(/Library/Application\ Support/TCHelper/tc-darwin-arm64)"
```

### Models appear but don't respond

**Cause**: Network/firewall blocking the gateway endpoint

**Solution**:
1. Check corporate proxy settings
2. Verify `NO_PROXY` doesn't block your gateway host
3. Confirm the gateway hostname resolves and is reachable from your network

### Continue extension not loading config

**Location**: Verify config file is in the correct location:
```bash
ls -la ~/.continue/config.yaml
```

**Reload**: Restart VS Code or reload the window (Cmd+Shift+P → "Reload Window")

## Security Notes

- **NEVER** commit API keys. TCHelper mints short-lived keys at runtime; export
  the key into your shell rather than storing it in the config file.
- Keep your organization's real gateway hostname out of public repos — this
  template uses the `YOUR_GATEWAY_HOST` placeholder for that reason.
- `config.yaml` is safe to commit (it references the key via an env var only).
- Certificate files are safe to commit (public certificates only).

## See Also

- [Claude Code Setup](../claude/README.md) — same gateway for the Claude Code CLI
- [Continue Documentation](https://docs.continue.dev/)
- [AWS CLI Configuration](../aws/README.md) — for non-AI AWS CLI work
