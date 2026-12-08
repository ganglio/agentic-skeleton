#!/usr/bin/env bash
# Shared config and helpers. Source this file; don't run it.
#
# Config (env vars, all optional):
#   CLAUDE_BIN      CLI for builder + default judge          (default: claude)
#   BUILDER_MODEL   model that runs the skill / agents       (default: sonnet)
#   JUDGE_MODEL     model that grades; must differ from builder (default: opus)
#   JUDGE_CMD       command: reads prompt on stdin, prints text. Overrides JUDGE_MODEL
#                   (use it to grade with another lab's model)
#   RUNS            runs per eval case                       (default: 3)
#   BUILDER_TOOLS   tools an eval builder may use, '|'-separated   (default: Read|Glob|Grep)
#   AGENT_TOOLS     tools run-agents.sh builders may use, '|'-separated

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
BUILDER_MODEL="${BUILDER_MODEL:-sonnet}"
JUDGE_MODEL="${JUDGE_MODEL:-opus}"
JUDGE_CMD="${JUDGE_CMD:-}"
RUNS="${RUNS:-3}"
# Tool lists are '|'-separated so patterns like Bash(git status:*) survive. Tools not listed are denied
# (there are no permission prompts in -p mode).
BUILDER_TOOLS="${BUILDER_TOOLS:-Read|Glob|Grep}"
AGENT_TOOLS="${AGENT_TOOLS:-Read|Glob|Grep|Edit|Write|Bash(git status:*)|Bash(git diff:*)|Bash(git add:*)|Bash(git commit:*)|Bash(ls:*)}"

# tools_args VAR_VALUE -> sets TOOLS_ARGS array: (--allowedTools t1 t2 ...)
TOOLS_ARGS=()
tools_args() {
  local -a t
  IFS='|' read -ra t <<<"$1"
  TOOLS_ARGS=(--allowedTools "${t[@]}")
}

die()  { echo "error: $*" >&2; exit 1; }
warn() { echo "warning: $*" >&2; }
need() { command -v "$1" >/dev/null 2>&1 || die "missing dependency: $1"; }

# Print the leading comment block of a script as usage text.
usage_from_header() { sed -n '2,/^[^#]/{/^#/s/^# \{0,1\}//p}' "$1"; }

# Sum floats safely: fsum 0.1 0.2 -> 0.3
fsum() { awk 'BEGIN{s=0} {for(i=1;i<=NF;i++) s+=$i} END{printf "%.4f", s}' <<<"$*"; }

# claude_call MODEL PROMPT CWD [extra claude args...]
# Sets CALL_TEXT, CALL_COST (usd), CALL_MS. Prompt goes via stdin (no arg-length limits).
# Returns non-zero if the CLI fails.
CALL_TEXT=""; CALL_COST=0; CALL_MS=0
claude_call() {
  local model="$1" prompt="$2" cwd="$3"; shift 3
  local raw
  CALL_TEXT=""; CALL_COST=0; CALL_MS=0
  if ! raw=$(cd "$cwd" && printf '%s' "$prompt" | "$CLAUDE_BIN" -p --model "$model" \
        --output-format json --no-session-persistence "$@" 2>/dev/null); then
    return 1
  fi
  if jq -e . >/dev/null 2>&1 <<<"$raw"; then
    CALL_TEXT=$(jq -r '.result // ""' <<<"$raw")
    CALL_COST=$(jq -r '.total_cost_usd // 0' <<<"$raw")
    CALL_MS=$(jq -r '.duration_ms // 0' <<<"$raw")
  else
    CALL_TEXT="$raw"   # CLI (or a stub) that returned plain text
  fi
}

# extract_json TEXT -> prints compact JSON object found in TEXT (handles ``` fences and prose), or fails.
extract_json() {
  local t="$1" out
  if out=$(printf '%s\n' "$t" | sed '/^```/d' | jq -c . 2>/dev/null) && [ -n "$out" ]; then
    printf '%s\n' "$out"; return 0
  fi
  if out=$(printf '%s' "$t" | tr '\n' ' ' | sed 's/^[^{]*//; s/[^}]*$//' | jq -c . 2>/dev/null) && [ -n "$out" ]; then
    printf '%s\n' "$out"; return 0
  fi
  return 1
}
