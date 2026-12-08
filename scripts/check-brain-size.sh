#!/usr/bin/env bash
# Warn when a brain file runs past about a page. Agents read these files on every task:
# the longer a file gets, the likelier something in it is missed. Split it in two.
#
# Usage: scripts/check-brain-size.sh [--strict]    # --strict: exit 1 if any file is too long
#        scripts/check-brain-size.sh --hook         # as a PostToolUse hook; reads the tool JSON on stdin
#
# MAX_LINES (default 60) sets the limit. Templates and brain/proposed/ are ignored.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
MAX_LINES="${MAX_LINES:-60}"

check_file() { # prints a message and returns 1 if too long
  local f="$1" n
  n=$(wc -l <"$f" | tr -d ' ')
  if [ "$n" -gt "$MAX_LINES" ]; then
    echo "${f#"$ROOT"/} is $n lines (limit $MAX_LINES). Split it in two so it stays about a page."
    return 1
  fi
  return 0
}

case "${1:-}" in
  --hook)
    need jq
    f=$(jq -r '.tool_input.file_path // empty' 2>/dev/null || true)
    case "$f" in "$ROOT"/brain/*.md|"$ROOT"/brain/*/*.md) ;; *) exit 0 ;; esac
    case "$f" in */proposed/*|*/_template.md) exit 0 ;; esac
    [ -f "$f" ] || exit 0
    if ! msg=$(check_file "$f"); then echo "$msg" >&2; exit 2; fi
    exit 0 ;;
  -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
esac

bad=0
for f in "$ROOT"/brain/*.md "$ROOT"/brain/people/*.md "$ROOT"/brain/projects/*.md; do
  [ -f "$f" ] || continue
  case "$f" in */_template.md) continue ;; esac
  check_file "$f" || bad=1
done
[ "$bad" = 0 ] && echo "ok: every brain file is within $MAX_LINES lines"
[ "${1:-}" = "--strict" ] && exit "$bad"
exit 0
