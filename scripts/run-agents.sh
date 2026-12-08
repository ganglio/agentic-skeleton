#!/usr/bin/env bash
# Manager: one headless agent per brief in briefs/today/, each in its own worktree, then a review and one summary.
#
# Usage: scripts/run-agents.sh [--max 3] [--dry-run]
#
# For each brief: scripts/worktree-spawn.sh -> `claude -p` in the worktree (log: logs/<slug>.log).
# When all finish: runs the matching eval if the brief has a line `Eval: <skill>`, and has a different
# model review each branch against brain/taste.md. Writes logs/summary-<date>.md.
# Never pushes, merges, sends or deletes. Start with 2-3 agents; review the summary twice a day, not on every finish.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need git; need jq

max=3; dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --max) max="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

REVIEW_MODEL="${REVIEW_MODEL:-opus}"
briefs=()
for f in "$ROOT"/briefs/today/*.md; do
  [ -f "$f" ] || continue
  b=$(basename "$f"); case "$b" in _*|briefing-*) continue ;; esac
  briefs+=("$f")
done
[ "${#briefs[@]}" -gt 0 ] || die "no briefs in briefs/today/. Write one with the brief skill."
if [ "${#briefs[@]}" -gt "$max" ]; then
  warn "${#briefs[@]} briefs but --max is $max. Running the first $max; the rest wait."
  briefs=("${briefs[@]:0:$max}")
fi

mkdir -p "$ROOT/logs"
stamp=$(date +%Y-%m-%d)
tools_args "$AGENT_TOOLS"

pids=(); slugs=(); wts=(); files=()
for f in "${briefs[@]}"; do
  slug=$(basename "$f" .md | tr '[:upper:] _' '[:lower:]--' | sed 's/[^a-z0-9-]//g')
  if [ "$dry" = 1 ]; then
    echo "dry-run: would spawn worktree + agent for $slug (builder=$BUILDER_MODEL)" >&2; continue
  fi
  wt=$("$ROOT/scripts/worktree-spawn.sh" "$f") || die "worktree failed for $slug"
  prompt="Read brain/AGENTS.md first, then do the brief in .brief.md in this folder.
Work only in this folder. Ask no questions: if something is unclear, make the most reasonable assumption and list it at the end.
Do not push, merge, send or delete anything. When finished, commit your work on this branch and reply with a short summary."
  echo "start: $slug in $wt" >&2
  (
    cd "$wt" && printf '%s' "$prompt" | "$CLAUDE_BIN" -p --model "$BUILDER_MODEL" --no-session-persistence \
      "${TOOLS_ARGS[@]}" --permission-mode acceptEdits >"$ROOT/logs/$slug.log" 2>&1
  ) &
  pids+=($!); slugs+=("$slug"); wts+=("$wt"); files+=("$f")
done
[ "$dry" = 1 ] && exit 0

for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then status[$i]="finished"; else status[$i]="stuck or failed"; fi
done

summary="$ROOT/logs/summary-$stamp.md"
{
  echo "# Summary $stamp"
  echo
  for i in "${!slugs[@]}"; do
    s="${slugs[$i]}"; wt="${wts[$i]}"; f="${files[$i]}"
    echo "## $s: ${status[$i]}"
    echo "- Branch \`$s\` in \`$wt\`; log: \`logs/$s.log\`"
    skill=$(sed -nE 's/^Eval:[[:space:]]*([a-z0-9-]+).*/\1/p' "$f" | head -1)
    if [ -n "${skill:-}" ] && [ -d "$ROOT/evals/$skill" ]; then
      echo "- Eval ($skill): $("$ROOT/scripts/eval-run.sh" "$skill" 2>/dev/null | grep '^PASS_RATE=' | tail -1 || echo 'failed to run')"
    fi
    if [ "${status[$i]}" = finished ]; then
      rprompt="Use the reviewer subagent approach: read brain/taste.md (and brain/voice.md if writing), then review the work on branch '$s' in $wt against the brief at $f. Use git diff to see the changes. Return a verdict (ship, fix, start over) and quote each miss with the rule it breaks. Do not edit anything."
      tools_args "Read|Glob|Grep|Bash(git diff:*)|Bash(git log:*)|Bash(git -C:*)"
      if claude_call "$REVIEW_MODEL" "$rprompt" "$ROOT" --permission-mode dontAsk --add-dir "$wt" "${TOOLS_ARGS[@]}"; then
        echo "- Review ($REVIEW_MODEL):"; printf '%s\n' "$CALL_TEXT" | sed 's/^/  > /'
      else
        echo "- Review: failed to run"
      fi
    fi
    echo
  done
  echo "Decide for each: approve (merge by hand), send back (edit the brief, re-run), or cancel (\`git worktree remove\`)."
} >"$summary"
cat "$summary"
echo "summary: ${summary#"$ROOT"/}" >&2
