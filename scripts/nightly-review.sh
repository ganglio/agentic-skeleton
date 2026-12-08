#!/usr/bin/env bash
# Scheduled nightly review: reads today's Claude Code sessions for this project and writes proposals to
# brain/proposed/<date>.md. It may not change anything else. You approve in the morning.
#
# Usage: scripts/nightly-review.sh [--dry-run]
#
# Schedule it with cron or launchd (see schedules/README.md). Keep it in this draft-only mode.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need jq

dry=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $a" ;;
  esac
done

today=$(date +%Y-%m-%d)
# Claude Code stores transcripts in ~/.claude/projects/<project path with / and . replaced by ->/
tdir="${TRANSCRIPT_DIR:-$HOME/.claude/projects/$(printf '%s' "$ROOT" | sed 's#[/.]#-#g')}"
[ -d "$tdir" ] || die "no transcripts at $tdir (set TRANSCRIPT_DIR if your sessions live elsewhere)"
# macOS: -mtime -1 = modified in last 24h. Today's files only.
sessions=$(find "$tdir" -maxdepth 1 -name '*.jsonl' -newermt "$today 00:00:00" 2>/dev/null | sort)
if [ -z "$sessions" ]; then echo "no sessions today ($tdir). Nothing to review."; exit 0; fi

prompt="Use the nightly-review skill. Today is $today.
Transcript files from today:
$sessions
Write your proposals to brain/proposed/$today.md and change nothing else."

echo "nightly review: $(echo "$sessions" | wc -l | tr -d ' ') session(s) -> brain/proposed/$today.md" >&2
if [ "$dry" = 1 ]; then echo "dry-run: would call $CLAUDE_BIN with the prompt above (writes limited to brain/proposed/)." >&2; exit 0; fi

# Only write access: brain/proposed/. Reads and jq/find to parse transcripts.
claude_call "$BUILDER_MODEL" "$prompt" "$ROOT" --permission-mode acceptEdits \
  --allowedTools "Read" "Glob" "Grep" "Write(brain/proposed/**)" "Edit(brain/proposed/**)" "Bash(jq:*)" "Bash(ls:*)" "Bash(find:*)" "Bash(git status:*)" \
  || die "claude call failed"
printf '%s\n' "$CALL_TEXT"
[ -f "$ROOT/brain/proposed/$today.md" ] || warn "no proposals file was written"
