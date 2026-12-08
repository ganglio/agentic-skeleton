#!/usr/bin/env bash
# PreToolUse hook (Edit|Write). While an improvement loop runs (IMPROVE_LOOP=1), the agent may edit only
# the skill file and the eval log. Editing the cases, holdout or grader would let it make the test easier
# instead of making the skill better. Exit 2 blocks the edit and shows the message to the agent.
#
# Usage: configured in .claude/settings.json; reads the tool JSON on stdin.
#   IMPROVE_LOOP=1             turn the guard on
#   IMPROVE_SKILL=<skill>      (optional) allow ONLY skills/<skill>/SKILL.md and evals/<skill>/log.md
#   Without IMPROVE_SKILL, the guard blocks edits to evals/*/cases, evals/*/holdout and evals/*/grader.md.

[ "${IMPROVE_LOOP:-0}" = 1 ] || exit 0
command -v jq >/dev/null 2>&1 || { echo "guard-evals: jq is required" >&2; exit 2; }

input=$(cat)
f=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input" 2>/dev/null || true)
[ -n "$f" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
rel="${f#"$root"/}"

if [ -n "${IMPROVE_SKILL:-}" ]; then
  case "$rel" in
    "skills/$IMPROVE_SKILL/SKILL.md"|"evals/$IMPROVE_SKILL/log.md") exit 0 ;;
    *) echo "Blocked: during the improvement loop you may edit only skills/$IMPROVE_SKILL/SKILL.md (and the eval log). Not $rel." >&2; exit 2 ;;
  esac
fi

case "$rel" in
  evals/*/cases/*|evals/*/holdout/*|evals/*/grader.md)
    echo "Blocked: $rel is part of the locked test. During the improvement loop, change the skill, never the cases, holdout or grader." >&2
    exit 2 ;;
esac
exit 0
