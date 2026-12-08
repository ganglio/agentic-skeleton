#!/usr/bin/env bash
# Scheduled morning briefing: drafts only. Reads inbox + calendar through your connected tools and
# writes logs/briefing-<date>.md. Sends nothing.
#
# Usage: scripts/morning-briefing.sh [--dry-run]
#
# Needs read-only email/calendar connectors (docs/connectors.md). Name their read tools in
# MCP_TOOLS ('|'-separated), e.g. MCP_TOOLS='mcp__gmail__search|mcp__gcal__list_events'.
# Without it the run has no way to read your mail and will say so.
# Keep this in draft mode for the first couple of weeks.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dry=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $a" ;;
  esac
done

today=$(date +%Y-%m-%d)
mkdir -p "$ROOT/logs"
[ -n "${MCP_TOOLS:-}" ] || warn "MCP_TOOLS is empty: no connector tools are allowed, so the briefing will be empty"
prompt="Use the morning-briefing skill. Today is $today. Draft only: do not send, reply, accept, decline or create anything.
Save the briefing to logs/briefing-$today.md."

if [ "$dry" = 1 ]; then echo "dry-run: would run the briefing with tools: Read|Glob|Grep|Write(logs/**)|${MCP_TOOLS:-<none>}" >&2; exit 0; fi

tools="Read|Glob|Grep|Write(logs/**)"; [ -z "${MCP_TOOLS:-}" ] || tools="$tools|$MCP_TOOLS"
tools_args "$tools"
claude_call "$BUILDER_MODEL" "$prompt" "$ROOT" --permission-mode acceptEdits "${TOOLS_ARGS[@]}" || die "claude call failed"
printf '%s\n' "$CALL_TEXT"
