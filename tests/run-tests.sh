#!/usr/bin/env bash
# Offline tests for the skeleton. No API calls: the `claude` CLI is replaced by tests/stub-claude.sh.
#
# Usage: tests/run-tests.sh
#
# Runs in a throwaway copy of this folder under /tmp (left in place for inspection; the OS cleans /tmp).
# Needs: bash, git, jq. Uses shellcheck too if installed.

set -uo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d /tmp/agentic-skeleton-test.XXXXXX)"
cp -R "$SRC/." "$TMP/repo"
cd "$TMP/repo" || exit 1
# start from a clean slate: no results from earlier runs in the copy
find evals -path '*/results/*' -type f ! -name .gitkeep -delete 2>/dev/null
find logs -type f ! -name .gitkeep -delete 2>/dev/null
git init -q -b main . && git add -A && git -c user.name=t -c user.email=t@t commit -qm init

pass=0; fail=0
ok()   { pass=$((pass+1)); echo "  ok   $1"; }
bad()  { fail=$((fail+1)); echo "  FAIL $1"; }
check(){ local name="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }
expect_exit() { local want="$1" name="$2"; shift 2; "$@" >/dev/null 2>&1; local got=$?; if [ "$got" = "$want" ]; then ok "$name"; else bad "$name (exit $got, want $want)"; fi; }

export CLAUDE_BIN="$TMP/repo/tests/stub-claude.sh" RUNS=1
echo "== static checks"
for f in scripts/*.sh tests/*.sh; do check "bash -n $f" bash -n "$f"; check "executable $f" test -x "$f"; done
if command -v shellcheck >/dev/null; then for f in scripts/*.sh; do check "shellcheck $f" shellcheck -x -e SC1091 "$f"; done; else echo "  skip shellcheck (not installed)"; fi
check "settings.json is valid JSON" jq -e . .claude/settings.json
check "CLAUDE.md imports the brain rules" grep -q '^@brain/AGENTS.md' CLAUDE.md
check "AGENTS.md symlink resolves" test -f AGENTS.md
check ".claude/skills symlink resolves" test -f .claude/skills/setup/SKILL.md
for d in skills/*/; do
  n=$(basename "$d"); case "$n" in _*) continue ;; esac
  f="$d/SKILL.md"
  check "skill $n has SKILL.md" test -f "$f"
  check "skill $n name matches folder" grep -qx "name: $n" "$f"
  check "skill $n has a description" grep -q '^description: .\{20,\}' "$f"
  check "skill $n is about a page (<=60 lines)" test "$(wc -l <"$f")" -le 60
done
for a in .claude/agents/*.md; do check "agent $(basename "$a") has name+description" bash -c "grep -q '^name: ' '$a' && grep -q '^description: ' '$a'"; done

echo "== eval runner"
expect_exit 0 "dry run makes no calls" scripts/eval-run.sh weekly-update --dry-run
expect_exit 1 "unknown skill errors" scripts/eval-run.sh nope
out=$(scripts/eval-run.sh weekly-update 2>/dev/null); echo "$out" | grep -q 'PASS_RATE=1.0000' && ok "good builder scores 100%" || bad "good builder scores 100%"
out=$(STUB_BAD=1 scripts/eval-run.sh weekly-update 2>/dev/null); echo "$out" | grep -q 'PASS_RATE=0.7500' && ok "bad builder scores 75% (one check fails)" || bad "bad builder scores 75%"
out=$(STUB_JUDGE_FAIL=1 scripts/eval-run.sh weekly-update 2>/dev/null); echo "$out" | grep -q 'PASS_RATE=0.0000' && ok "unparseable judge counts as FAIL" || bad "unparseable judge counts as FAIL"
JUDGE_MODEL=sonnet BUILDER_MODEL=sonnet expect_exit 1 "same builder/judge model is refused" scripts/eval-run.sh weekly-update
expect_exit 1 "empty holdout is refused" scripts/eval-run.sh weekly-update --holdout

echo "== scaffold + brain size"
expect_exit 0 "new-eval scaffolds" scripts/new-eval.sh demo
check "scaffold has grader.md and holdout/" bash -c 'test -f evals/demo/grader.md && test -d evals/demo/holdout'
expect_exit 1 "new-eval won't overwrite" scripts/new-eval.sh demo
expect_exit 1 "new-eval rejects bad names" scripts/new-eval.sh Bad_Name
cp brain/facts.md /tmp/facts.bak.$$; for i in $(seq 1 70); do echo "l$i" >>brain/facts.md; done
expect_exit 1 "oversized brain file fails --strict" scripts/check-brain-size.sh --strict
echo "{\"tool_input\":{\"file_path\":\"$PWD/brain/facts.md\"}}" >hook.json
expect_exit 2 "size hook blocks (exit 2) on oversized brain file" bash -c 'scripts/check-brain-size.sh --hook <hook.json'
cp /tmp/facts.bak.$$ brain/facts.md

echo "== guard hook"
g="{\"tool_input\":{\"file_path\":\"$PWD/evals/weekly-update/grader.md\"}}"; echo "$g" >g.json
expect_exit 0 "guard off: grader edit allowed" bash -c 'scripts/guard-evals.sh <g.json'
IMPROVE_LOOP=1 expect_exit 2 "guard on: grader edit blocked" bash -c 'scripts/guard-evals.sh <g.json'
echo "{\"tool_input\":{\"file_path\":\"$PWD/evals/weekly-update/cases/x/input.md\"}}" >c.json
IMPROVE_LOOP=1 expect_exit 2 "guard on: case edit blocked" bash -c 'scripts/guard-evals.sh <c.json'
echo "{\"tool_input\":{\"file_path\":\"$PWD/skills/weekly-update/SKILL.md\"}}" >s.json
IMPROVE_LOOP=1 IMPROVE_SKILL=weekly-update expect_exit 0 "guard on: the skill file is editable" bash -c 'scripts/guard-evals.sh <s.json'
echo "{\"tool_input\":{\"file_path\":\"$PWD/brain/me.md\"}}" >m.json
IMPROVE_LOOP=1 IMPROVE_SKILL=weekly-update expect_exit 2 "guard on+skill: anything else blocked" bash -c 'scripts/guard-evals.sh <m.json'
rm -f hook.json g.json c.json s.json m.json

echo "== improvement loop (git keep/revert)"
git add -A && git -c user.name=t -c user.email=t@t commit -qm "tests: scaffold" 2>/dev/null
out=$(STUB_IMPROVES=1 scripts/improve-loop.sh weekly-update --max 3 2>&1)
echo "$out" | grep -q 'kept: 75.0% -> 100.0%' && ok "improvement is kept" || bad "improvement is kept"
[ "$(git log --format=%s | grep -c 'improve weekly-update')" -ge 1 ] && ok "kept change is committed" || bad "kept change is committed"
git reset -q --hard HEAD~2
out=$(STUB_BAD=1 scripts/improve-loop.sh weekly-update --max 1 2>&1)
echo "$out" | grep -q 'reverted' && ok "non-improvement is reverted" || bad "non-improvement is reverted"
check "reverted skill is unchanged" git diff --quiet -- skills/weekly-update/SKILL.md
echo x >>skills/weekly-update/SKILL.md
expect_exit 1 "loop refuses a dirty skill file" scripts/improve-loop.sh weekly-update
git checkout -q -- skills/

echo "== worktrees + manager"
printf 'Goal: x\n' >briefs/today/pricing-page.md
wt=$(scripts/worktree-spawn.sh briefs/today/pricing-page.md 2>/dev/null)
check "worktree-spawn creates a worktree with the brief" test -f "$wt/.brief.md"
check "worktree is on its own branch" git show-ref --verify --quiet refs/heads/pricing-page
expect_exit 0 "run-agents dry run" scripts/run-agents.sh --dry-run
out=$(scripts/run-agents.sh 2>/dev/null); echo "$out" | grep -q '## pricing-page: finished' && ok "run-agents writes a summary" || bad "run-agents writes a summary"

echo "== scheduled wrappers (dry)"
expect_exit 0 "morning-briefing dry run" scripts/morning-briefing.sh --dry-run
TRANSCRIPT_DIR="$TMP" expect_exit 0 "nightly-review exits cleanly with no sessions" scripts/nightly-review.sh --dry-run

echo
echo "passed: $pass  failed: $fail   (work dir: $TMP/repo)"
[ "$fail" = 0 ]
