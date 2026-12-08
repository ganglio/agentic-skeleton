#!/usr/bin/env bash
# Stand-in for the `claude` CLI so the eval/loop plumbing can be tested with no API spend.
# Used via CLAUDE_BIN=tests/stub-claude.sh. Reads the prompt on stdin, ignores flags.
#   STUB_BAD=1   builder output contains "Excited to share" (the grader then fails check 4)
#   STUB_JUDGE_FAIL=1   judge returns unparseable text
#   STUB_IMPROVES=1     builder is bad until skills/weekly-update/SKILL.md contains the stub's edit
prompt=$(cat)
emit() { jq -cn --arg r "$1" '{type:"result",result:$r,total_cost_usd:0.01,duration_ms:100}'; }
if grep -q 'Reply with ONLY a JSON object' <<<"$prompt"; then
  [ "${STUB_JUDGE_FAIL:-0}" = 1 ] && { emit "I refuse to answer in JSON"; exit 0; }
  n=$(grep -cE '^[0-9]+\.' <<<"$prompt")
  out=$(sed -n '/--- OUTPUT TO GRADE ---/,/--- EXAMPLE OF A GREAT ANSWER ---/p' <<<"$prompt")
  bad=0; grep -q 'Excited to share' <<<"$out" && bad=1
  res='['; for i in $(seq 1 "$n"); do
    p=true; [ "$i" = 4 ] && [ "$bad" = 1 ] && p=false
    res="$res{\"n\":$i,\"pass\":$p,\"reason\":\"stub\"}"; [ "$i" -lt "$n" ] && res="$res,"
  done; res="$res]"
  emit "\`\`\`json
{\"results\":$res}
\`\`\`"
elif grep -q 'improve skills/' <<<"$prompt"; then
  f=$(sed -nE 's/^Your job is to improve (skills\/[^ ]+\/SKILL.md).*/\1/p' <<<"$prompt")
  echo "- Added by stub: $(date +%s%N)" >>"$f"
  emit "Added a line to the skill"
else
  if [ "${STUB_IMPROVES:-0}" = 1 ] && grep -q 'Added by stub' skills/weekly-update/SKILL.md 2>/dev/null; then emit "Numbers: 1 signed deal."
  elif [ "${STUB_BAD:-0}" = 1 ] || [ "${STUB_IMPROVES:-0}" = 1 ]; then emit "Excited to share this week's numbers: 1 signed deal."; else emit "Numbers: 1 signed deal."; fi
fi
