# AWS CLI Configuration Template

This template provides starting configurations for AWS CLI profiles — SSO, work
accounts, GovCloud, role assumption, and MFA.

> **AI model access no longer uses AWS Bedrock.** Claude Code and Continue now
> authenticate through the **Token Conductor** gateway (see
> [../claude/README.md](../claude/README.md)). The dedicated `bedrock` profile has
> been removed from the config template. The AWS CLI itself is still useful for
> other work, which is what this guide now covers.

## Installation

```bash
mkdir -p ~/.aws
cp ~/dotfiles/templates/aws/config.template ~/.aws/config
chmod 600 ~/.aws/config
```

Then edit `~/.aws/config` to customize for your environment.

## Configuration Methods

### Option 1: AWS SSO (Recommended - Most Secure)

AWS Single Sign-On integrates with your organization's identity provider.

```bash
# Configure SSO profile
aws configure sso --profile work-sso

# Follow the prompts:
# - SSO start URL: https://your-org.awsapps.com/start (or your org's URL)
# - SSO region: us-east-1 (or your region)
# - Select account and role when prompted
# - CLI default region: us-east-1
# - CLI output format: json

# Login (opens browser)
aws sso login --profile work-sso

# Test access
aws sts get-caller-identity --profile work-sso
```

#### Using SSO

```bash
# Login when token expires (every 1-8 hours depending on org settings)
aws sso login --profile work-sso

# Set as default for shell session
export AWS_PROFILE=work-sso

# Auto-refresh with aws-sso-util (optional)
brew install aws-sso-util
aws-sso-util configure populate --profile work-sso
```

### Option 2: Access Keys (Less Secure, but Simpler)

For environments where SSO is not available.

```bash
# Configure profile with access keys
aws configure --profile work

# Enter when prompted:
# - AWS Access Key ID: AKIAIOSFODNN7EXAMPLE
# - AWS Secret Access Key: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
# - Default region: us-east-1
# - Default output format: json

# Test access
aws sts get-caller-identity --profile work
```

**Security Note**: Access keys are less secure than SSO. If you must use them:
- Store in `~/.aws/credentials` (never commit this file!)
- Rotate keys every 90 days
- Use MFA when possible
- Never share or commit keys

### Option 3: Environment Variables (Temporary)

For testing or temporary access:

```bash
export AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
export AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
export AWS_DEFAULT_REGION=us-east-1

# Use without --profile flag
aws sts get-caller-identity
```

## Profile Configuration

### Work Profile

Edit `~/.aws/config`:

**For SSO:**
```ini
[profile work-sso]
sso_start_url = https://your-org.awsapps.com/start
sso_region = us-east-1
sso_account_id = 123456789012
sso_role_name = YourRoleName
region = us-east-1
output = json
```

**For Access Keys:**
```ini
[profile work]
region = us-east-1
output = json
```

Then add to `~/.aws/credentials`:
```ini
[work]
aws_access_key_id = AKIAIOSFODNN7EXAMPLE
aws_secret_access_key = wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
```

### GovCloud vs Commercial

**Commercial AWS:**
- Regions: `us-east-1`, `us-west-2`, etc.
- SSO URL: Usually `https://yourorg.awsapps.com/start`

**GovCloud:**
- Regions: `us-gov-west-1`, `us-gov-east-1`
- SSO URL: Varies by agency

### Role Assumption

```ini
[profile admin]
role_arn = arn:aws:iam::123456789012:role/AdminRole
source_profile = work
region = us-east-1
output = json
```

### Multi-Factor Authentication

```ini
[profile mfa]
region = us-east-1
output = json
mfa_serial = arn:aws:iam::123456789012:mfa/your-username
```

### Multiple Profiles

```ini
# Development
[profile dev]
sso_start_url = https://dev.awsapps.com/start
sso_region = us-east-1
sso_account_id = 111111111111
sso_role_name = Developer
region = us-east-1

# Production
[profile prod]
sso_start_url = https://prod.awsapps.com/start
sso_region = us-west-2
sso_account_id = 222222222222
sso_role_name = PowerUser
region = us-west-2

# GovCloud
[profile govcloud]
sso_start_url = https://gov.awsapps.com/start
sso_region = us-gov-west-1
sso_account_id = 333333333333
sso_role_name = GovCloudUser
region = us-gov-west-1
```

## Testing Your Configuration

### Test AWS CLI Access

```bash
# Test authentication
aws sts get-caller-identity --profile work

# Should return:
# {
#     "UserId": "AIDAI...",
#     "Account": "123456789012",
#     "Arn": "arn:aws:iam::123456789012:user/yourname"
# }
```

## Troubleshooting

### SSO token expired

**Error**: `The SSO session associated with this profile has expired`

**Solution**:
```bash
aws sso login --profile work-sso
```

SSO tokens typically expire every 1-8 hours depending on your organization's settings.

### Profile not found

**Error**: `The config profile (work) could not be found`

**Solution**: Check your profile name:
```bash
aws configure list-profiles
cat ~/.aws/config
```

### Wrong region

**Error**: Service or resource not found

**Solution**: Make sure the profile's `region` matches where your resources live.

Check available regions:
```bash
aws ec2 describe-regions --query 'Regions[].RegionName' --output table
```

### Credentials file permissions

**Error**: `Unable to locate credentials`

**Solution**: Ensure proper permissions:
```bash
chmod 600 ~/.aws/credentials
chmod 600 ~/.aws/config
ls -la ~/.aws/
```

Files should be readable only by you (`-rw-------`).

## Security Best Practices

### ✅ DO:
- Use AWS SSO when available
- Use MFA (multi-factor authentication)
- Rotate access keys every 90 days
- Use separate profiles for dev/prod
- Set `chmod 600` on AWS config files
- Use principle of least privilege (minimal IAM permissions)
- Keep AWS CLI updated: `brew upgrade awscli`

### ❌ DON'T:
- Commit `~/.aws/credentials` to git
- Share AWS access keys
- Use root account access keys
- Store keys in environment variables permanently
- Disable MFA for convenience
- Use wildcard permissions (`"Resource": "*"`) unless necessary

## Shell Aliases for Multiple Profiles

Add to `~/.zshrc.local`:

```bash
# AWS profile switchers
alias aws-work='export AWS_PROFILE=work'
alias aws-dev='export AWS_PROFILE=dev'
alias aws-prod='export AWS_PROFILE=prod'
alias aws-gov='export AWS_PROFILE=govcloud'
alias aws-default='unset AWS_PROFILE'

# Check current profile
alias aws-whoami='aws sts get-caller-identity'

# SSO login helpers
alias aws-login-work='aws sso login --profile work-sso'
alias aws-login-dev='aws sso login --profile dev'
alias aws-login-prod='aws sso login --profile prod'
```

Usage:
```bash
# Switch to work profile
aws-work

# Check current identity
aws-whoami
```

## See Also

- [AWS CLI Configuration Docs](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html)
- [AWS SSO Configuration](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [IAM Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
- [Claude Code Setup](../claude/README.md) — AI model access via Token Conductor
