#!/usr/bin/env bash
# Claude Code status line: context bar, cost, git branch, and path.
# Receives session JSON on stdin from Claude Code.

input=$(cat)

# --- Parse fields from the status JSON ---
model=$(printf '%s' "$input"   | jq -r '.model.display_name // "Claude"')
cwd=$(printf '%s' "$input"     | jq -r '.workspace.current_dir // .cwd // empty')
cost=$(printf '%s' "$input"    | jq -r '.cost.total_cost_usd // 0')
ctx_pct=$(printf '%s' "$input" | jq -r '.context_window.used_percentage // empty')

# --- ANSI colors ---
DIM='\033[2m'; CYAN='\033[36m'; GREEN='\033[32m'
YELLOW='\033[33m'; RED='\033[31m'; MAGENTA='\033[35m'; RESET='\033[0m'
SEP=" ${DIM}|${RESET} "

# --- Context: visual progress bar ---
context_str=""
if [ -n "$ctx_pct" ]; then
  width=10
  filled=$(( (ctx_pct * width + 99) / 100 ))   # round up so >0% shows 1 block
  [ "$filled" -gt "$width" ] && filled=$width
  empty=$(( width - filled ))

  # Color the bar by how full it is.
  if   [ "$ctx_pct" -ge 85 ]; then bar_color="$RED"
  elif [ "$ctx_pct" -ge 60 ]; then bar_color="$YELLOW"
  else                             bar_color="$GREEN"; fi

  bar=""
  i=0; while [ "$i" -lt "$filled" ]; do bar+="█"; i=$((i+1)); done
  i=0; while [ "$i" -lt "$empty" ];  do bar+="░"; i=$((i+1)); done

  context_str="${bar_color}${bar}${RESET} ${DIM}${ctx_pct}%${RESET}"
fi

# --- Cost: money bag, 2 decimals ---
cost_str="💰 \$$(printf '%.2f' "$cost")"

# --- Git branch ---
branch=""
[ -n "$cwd" ] && branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null)

# --- Shorten path: replace $HOME with ~ ---
short_path="$cwd"
case "$cwd" in
  "$HOME"*) short_path="~${cwd#$HOME}" ;;
esac

# --- Assemble: model · context bar · cost · branch · path ---
out="${MAGENTA}${model}${RESET}"
[ -n "$context_str" ] && out+="${SEP}${context_str}"
out+="${SEP}${cost_str}"
[ -n "$branch" ]      && out+="${SEP}${GREEN}⎇ ${branch}${RESET}"
[ -n "$short_path" ]  && out+="${SEP}${CYAN}${short_path}${RESET}"

printf "%b" "$out"
