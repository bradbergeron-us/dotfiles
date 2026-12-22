#!/usr/bin/env bash
# verify.sh — dotfiles environment health check
#
# Reports:
#   1. Broken symlinks        (errors   — exit 1)
#   2. Required tools         (warnings — exit 0)
#   3. Stale backups          (warnings — exit 0)
#   4. SSH key                (warnings — exit 0)
#   5. git-lfs global init    (warnings — exit 0)
#   6. mise tools installed   (warnings — exit 0)
#   7. dotfiles git health    (warnings — exit 0)
#   8. Brewfile drift         (warnings — exit 0)
#   9. git config include     (warnings — exit 0)
#
# Usage:   bash verify.sh   (or: dotfiles verify)
# Called by update.sh automatically after each update cycle.

set -euo pipefail

# --help/-h: verify.sh takes no options; print what it checks and exit early
# (before any work). Other arguments are ignored, as before.
for _arg in "$@"; do
  case "$_arg" in
    -h|--help)
      cat <<'USAGE'
Usage: bash verify.sh

Full, read-only environment health check. Reports:
  1. Symlinks             broken/missing tracked links      (errors -> exit 1)
  2. Required tools       tools missing from PATH           (warnings)
  3. Stale backups        old ~/.dotfiles_backup entries    (warnings)
  4. SSH key              present and loaded in the agent    (warnings)
  5. git-lfs              initialized globally               (warnings)
  6. mise runtimes        declared runtimes installed        (warnings)
  7. Dotfiles git health  no conflict markers; config parses (warnings)
  8. Brewfile drift       installed packages vs Brewfile(s)  (warnings)
  9. Git config include   ~/.gitconfig thin include present  (warnings)

This command takes no options. Exit status: 1 if any errors, otherwise 0.
Run via: dotfiles verify   (or: bash verify.sh)
USAGE
      exit 0
      ;;
  esac
done

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
VERIFY_START=$SECONDS
ERRORS=0
WARNINGS=0
# shellcheck disable=SC2034  # used by step() in helpers
STEP=0
# shellcheck disable=SC2034
TOTAL_STEPS=9

# shellcheck source=scripts/lib/bootstrap_helpers.sh
source "$DOTFILES_DIR/scripts/lib/bootstrap_helpers.sh"
# shellcheck source=scripts/lib/verify_helpers.sh
source "$DOTFILES_DIR/scripts/lib/verify_helpers.sh"
# shellcheck source=scripts/lib/profile_helpers.sh
source "$DOTFILES_DIR/scripts/lib/profile_helpers.sh"
setup_colors

REQUIRED_TOOLS=(
  brew mise git gh
  delta lazygit rg fd bat fzf zoxide
  rustup rustc cargo
  jq shellcheck direnv
  starship pre-commit
  yarn
)

# ── Banner ────────────────────────────────────────────────────────────────────
echo ""
printf "${BOLD}  🔍  dotfiles verify${RESET}  —  environment health check\n"
echo "  ─────────────────────────────────────────────────"
printf "  ${DIM}Machine${RESET}  %s\n" "$(scutil --get ComputerName 2>/dev/null || hostname)"
printf "  ${DIM}Date${RESET}     %s\n" "$(date '+%a %b %d %Y  %H:%M')"
printf "  ${DIM}Profile${RESET}  %s\n" "$(current_profile)"
echo "  ─────────────────────────────────────────────────"

# ── 1. Symlinks ───────────────────────────────────────────────────────────
step "🔗  Symlinks"
_profile="$(current_profile)"
load_symlink_map "$DOTFILES_DIR/config/symlinks.map" "$_profile"
check_symlinks "$DOTFILES_DIR" "$HOME"

if [[ "$SYMLINK_BROKEN_COUNT" -eq 0 ]]; then
  success "$SYMLINK_OK_COUNT symlinks OK (profile: $_profile)"
else
  for broken in "${SYMLINK_BROKEN_LIST[@]}"; do
    warn "$broken"
  done
  warn "$SYMLINK_BROKEN_COUNT broken — fix with: zsh ${DOTFILES_DIR/$HOME/\~}/install.sh"
  ERRORS=$(( ERRORS + SYMLINK_BROKEN_COUNT ))
fi

# ── 2. Required tools ─────────────────────────────────────────────────────────
step "🧰  Required tools"
check_required_tools "${REQUIRED_TOOLS[@]}"

if [[ "$TOOLS_MISSING_COUNT" -eq 0 ]]; then
  success "All ${#REQUIRED_TOOLS[@]} tools present"
else
  for tool in "${TOOLS_MISSING_LIST[@]}"; do
    warn "missing: $tool"
  done
  warn "$TOOLS_MISSING_COUNT tool(s) missing — run: bash ${DOTFILES_DIR/$HOME/\~}/bootstrap.sh"
  WARNINGS=$(( WARNINGS + TOOLS_MISSING_COUNT ))
fi

# ── 3. Stale backups ──────────────────────────────────────────────────────────
step "🗂️   Stale backups"
check_stale_backups "$HOME/.dotfiles_backup"

if [[ "$STALE_BACKUP_COUNT" -eq 0 ]]; then
  success "No stale backups"
else
  for backup_path in "${STALE_BACKUP_LIST[@]}"; do
    info "old: ${backup_path/$HOME/\~}"
  done
  warn "$STALE_BACKUP_COUNT backup(s) older than 30 days — consider: rm -rf ~/.dotfiles_backup"
  WARNINGS=$(( WARNINGS + STALE_BACKUP_COUNT ))
fi

# ── 4. SSH key ─────────────────────────────────────────────────────────
step "🔑  SSH key"
check_ssh_key

if [[ "$SSH_KEY_OK" == "true" ]]; then
  success "SSH key present and loaded in agent"
else
  warn "$SSH_KEY_ISSUE"
  WARNINGS=$(( WARNINGS + 1 ))
fi

# ── 5. git-lfs ──────────────────────────────────────────────────────
step "📁  git-lfs"
check_git_lfs_global

if [[ "$GIT_LFS_OK" == "true" ]]; then
  success "git-lfs installed and initialized globally"
else
  warn "$GIT_LFS_ISSUE"
  WARNINGS=$(( WARNINGS + 1 ))
fi

# ── 6. mise tools installed ──────────────────────────────────────────────
step "⚡  mise tools installed"
check_mise_installed "$DOTFILES_DIR/config/mise.toml"

if [[ "$MISE_UNINSTALLED_COUNT" -eq 0 ]]; then
  success "All mise-managed runtimes installed"
else
  for item in "${MISE_UNINSTALLED_LIST[@]}"; do
    warn "$item"
  done
  warn "$MISE_UNINSTALLED_COUNT runtime(s) not installed — run: mise install"
  WARNINGS=$(( WARNINGS + MISE_UNINSTALLED_COUNT ))
fi

# ── 7. Dotfiles git health ───────────────────────────────────────────────
step "🩺  Dotfiles git health"
check_dotfiles_git_health "$DOTFILES_DIR"

if [[ "$DOTFILES_GIT_HEALTH_OK" == "true" ]]; then
  success "No conflict markers in tracked dotfiles; git config parses cleanly"
else
  for issue in "${DOTFILES_GIT_HEALTH_ISSUES[@]}"; do
    warn "$issue"
  done
  WARNINGS=$(( WARNINGS + ${#DOTFILES_GIT_HEALTH_ISSUES[@]} ))
fi

# ── 8. Brewfile drift ───────────────────────────────────
step "🍺  Brewfile drift"
# Immediate feedback — the installed-package snapshot below can take a moment.
command -v brew &>/dev/null && info "checking installed formulae & casks…"
# Check the core Brewfile plus the active profile's overlays.
_drift_warn=0
_drift_skipped=true
while IFS= read -r _bf; do
  check_brewfile_drift "$_bf"
  [[ "$BREWFILE_DRIFT_SKIPPED" == "true" ]] && continue
  _drift_skipped=false
  if [[ "$BREWFILE_DRIFT_OK" != "true" ]]; then
    warn "$BREWFILE_DRIFT_ISSUE"
    _drift_warn=$(( _drift_warn + 1 ))
  fi
done < <(profile_brewfiles "$_profile" "$DOTFILES_DIR")

if [[ "$_drift_skipped" == "true" ]]; then
  info "brew not installed — skipping Brewfile drift check"
elif (( _drift_warn == 0 )); then
  success "Brewfile(s) in sync with installed packages (profile: $_profile)"
else
  WARNINGS=$(( WARNINGS + _drift_warn ))
fi

# ── 9. Git config include ────────────────────────────────────────────
step "🔧  Git config include"
check_gitconfig_include "$HOME" "$DOTFILES_DIR"

if [[ "$GITCONFIG_INCLUDE_OK" == "true" ]]; then
  success "Git config: ~/.gitconfig includes the tracked config (not a symlink)"
else
  warn "$GITCONFIG_INCLUDE_ISSUE"
  WARNINGS=$(( WARNINGS + 1 ))
fi

# ── Summary ───────────────────────────────────────────────────────────────────
_elapsed=$(( SECONDS - VERIFY_START ))

echo ""
echo "  ─────────────────────────────────────────────────"
if [[ "$ERRORS" -gt 0 ]]; then
  printf "${BOLD}  ❌  %d error(s)  %d warning(s)  (%ds)${RESET}\n" "$ERRORS" "$WARNINGS" "$_elapsed"
  echo "  ─────────────────────────────────────────────────"
  exit 1
elif [[ "$WARNINGS" -gt 0 ]]; then
  printf "${BOLD}${YELLOW}  ⚠   0 errors  %d warning(s)  (%ds)${RESET}\n" "$WARNINGS" "$_elapsed"
  echo "  ─────────────────────────────────────────────────"
else
  printf "${GREEN}${BOLD}  ✅  All checks passed  (%ds)${RESET}\n" "$_elapsed"
  echo "  ─────────────────────────────────────────────────"
fi
