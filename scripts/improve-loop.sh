#!/usr/bin/env bash
# Karpathy-style loop: an agent may edit ONE file (the skill); keep a change only if the pass rate rises.
#
# Usage: scripts/improve-loop.sh <skill> [--max 20] [--target 0.95] [--dry-run]
#
# Each iteration: run the eval -> agent makes ONE small edit to skills/<skill>/SKILL.md ->
# re-run the eval -> `git commit` if the pass rate went up, `git checkout` if not.
# Appends every attempt to evals/<skill>/log.md. Ends with one holdout run.
# Needs a git repo. Sets IMPROVE_LOOP=1 so .claude/settings.json's hook blocks edits to
# the cases, holdout and grader. Start it before you leave; read the log in the morning.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need jq; need git; need awk

skill=""; max=20; target=0.95; dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --max) max="${2:?}"; shift 2 ;;
    --target) target="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    -*) die "unknown flag: $1" ;;
    *) skill="$1"; shift ;;
  esac
done
[ -n "$skill" ] || { usage_from_header "${BASH_SOURCE[0]}" >&2; exit 1; }

cd "$ROOT"
skillfile="skills/$skill/SKILL.md"; logfile="evals/$skill/log.md"
[ -f "$skillfile" ] || die "missing $skillfile"
[ -f "evals/$skill/grader.md" ] || die "missing evals/$skill/grader.md"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "not a git repo: the loop needs git to keep or undo changes (git init)"
git diff --quiet HEAD -- "$skillfile" "evals/$skill" 2>/dev/null || die "uncommitted changes in $skillfile or evals/$skill. Commit or stash first, so a revert can't lose work."

if [ "$dry" = 1 ]; then
  echo "dry-run: would loop up to $max times on $skillfile (target $target), committing only improvements." >&2
  "$ROOT/scripts/eval-run.sh" "$skill" --dry-run
  exit 0
fi

export IMPROVE_LOOP=1 IMPROVE_SKILL="$skill"
[ -f "$logfile" ] || cp evals/_template/log.md "$logfile"

run_eval() { # sets E_RATE E_COST E_SECS E_FILE
  local line
  line=$("$ROOT/scripts/eval-run.sh" "$skill" "$@" | grep '^PASS_RATE=' | tail -1) || die "eval run failed"
  E_RATE=$(sed -E 's/.*PASS_RATE=([0-9.]+).*/\1/' <<<"$line")
  E_COST=$(sed -E 's/.*COST=([0-9.]+).*/\1/' <<<"$line")
  E_SECS=$(sed -E 's/.*SECONDS=([0-9]+).*/\1/' <<<"$line")
  E_FILE=$(sed -E 's/.*RESULT_FILE=(.*)$/\1/' <<<"$line")
}
pct() { awk -v v="$1" 'BEGIN{printf "%.1f%%", v*100}'; }
gt()  { awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>b)}'; }
ge()  { awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>=b)}'; }
logrow() { printf '| %s | %s | %s | %s | $%s | %ss | %s |\n' "$(date '+%m-%d %H:%M')" "$1" "$2" "$3" "$4" "$5" "$6" >>"$logfile"; }

echo "baseline eval..." >&2
run_eval; best="$E_RATE"; latest="$E_FILE"
echo "baseline: $(pct "$best")" >&2
logrow "(baseline)" "-" "$(pct "$best")" "$E_COST" "$E_SECS" "start"

for i in $(seq 1 "$max"); do
  if ge "$best" "$target"; then echo "target $(pct "$target") reached" >&2; break; fi
  echo "iteration $i/$max (best $(pct "$best"))" >&2

  prompt="Your job is to improve $skillfile. That is the only file you may edit.
Never touch evals/ (cases, holdout, grader) or anything else.
1. Read the latest eval results: ${latest#"$ROOT"/}
2. Read $skillfile.
3. Pick the most common failure.
4. Make ONE small change to $skillfile that should fix it. Add the reason, not only the rule.
Reply with one line describing the change."
  tools_args "Read|Glob|Grep|Edit"
  if ! claude_call "$BUILDER_MODEL" "$prompt" "$ROOT" --permission-mode acceptEdits "${TOOLS_ARGS[@]}"; then
    warn "edit agent failed; stopping"; break
  fi
  desc=$(printf '%s' "$CALL_TEXT" | head -1 | cut -c1-120); [ -n "$desc" ] || desc="(no description)"

  # Enforce "one file": revert anything else the agent touched.
  stray=$(git diff --name-only | grep -vx "$skillfile" | grep -vx "$logfile" || true)
  if [ -n "$stray" ]; then
    warn "agent edited other files; reverting: $stray"
    # shellcheck disable=SC2086
    git checkout -- $stray
  fi
  if git diff --quiet -- "$skillfile"; then
    echo "  no change made" >&2; logrow "$desc" "$(pct "$best")" "$(pct "$best")" "0" "0" "no change"; continue
  fi

  run_eval; new="$E_RATE"
  if gt "$new" "$best"; then
    git add "$skillfile"
    git commit -q -m "improve $skill: $desc ($(pct "$best") -> $(pct "$new"))"
    echo "  kept: $(pct "$best") -> $(pct "$new")" >&2
    logrow "$desc" "$(pct "$best")" "$(pct "$new")" "$E_COST" "$E_SECS" "kept"
    best="$new"; latest="$E_FILE"
  else
    git checkout -- "$skillfile"
    echo "  reverted: $(pct "$new") did not beat $(pct "$best")" >&2
    logrow "$desc" "$(pct "$best")" "$(pct "$new")" "$E_COST" "$E_SECS" "reverted"
    latest="$E_FILE"
  fi
done

echo "final: $(pct "$best")" >&2
if ls "evals/$skill/holdout"/*/input.md >/dev/null 2>&1; then
  echo "holdout run..." >&2
  run_eval --holdout
  echo "holdout: $(pct "$E_RATE") (tuning score $(pct "$best"))" >&2
  logrow "(holdout)" "-" "$(pct "$E_RATE")" "$E_COST" "$E_SECS" "tuning $(pct "$best")"
else
  warn "no holdout cases: can't tell whether the skill improved or only learned the examples"
fi
git add "$logfile" 2>/dev/null && git commit -q -m "log: improve $skill" -- "$logfile" 2>/dev/null || true
echo "done. See $logfile" >&2
