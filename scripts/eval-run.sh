#!/usr/bin/env bash
# Run a skill's eval: each case N times, graded by a different model.
#
# Usage: scripts/eval-run.sh <skill> [-n RUNS] [--holdout] [--case ID] [--dry-run]
#
#   -n RUNS      runs per case (default 3, or $RUNS)
#   --holdout    use evals/<skill>/holdout/ instead of cases/ (only when tuning is done)
#   --case ID    run a single case
#   --dry-run    show what would run; make no model calls
#
# Output: evals/<skill>/results/<date>.md, and these lines on stdout for other scripts:
#   PASS_RATE=0.833  COST=1.23  SECONDS=87  RESULT_FILE=...

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need jq; need awk

skill=""; runs="$RUNS"; set_name="cases"; only_case=""; dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    -n) runs="${2:?-n needs a number}"; shift 2 ;;
    --holdout) set_name="holdout"; shift ;;
    --case) only_case="${2:?--case needs an id}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    -*) die "unknown flag: $1" ;;
    *) skill="$1"; shift ;;
  esac
done
[ -n "$skill" ] || { usage_from_header "${BASH_SOURCE[0]}" >&2; exit 1; }
case "$runs" in ''|*[!0-9]*|0) die "-n must be a positive integer" ;; esac

evdir="$ROOT/evals/$skill"
[ -d "$evdir" ] || die "no eval for '$skill'. Create one: scripts/new-eval.sh $skill"
[ -f "$evdir/grader.md" ] || die "missing $evdir/grader.md"
[ -f "$ROOT/skills/$skill/SKILL.md" ] || die "missing skills/$skill/SKILL.md"
if [ -z "$JUDGE_CMD" ] && [ "$JUDGE_MODEL" = "$BUILDER_MODEL" ] && [ "${ALLOW_SAME_JUDGE:-0}" != 1 ]; then
  die "judge and builder are both '$BUILDER_MODEL'. Models go easy on their own work: set JUDGE_MODEL or JUDGE_CMD (or ALLOW_SAME_JUDGE=1 to override)."
fi

cases=()
for d in "$evdir/$set_name"/*/; do
  [ -d "$d" ] || continue
  id=$(basename "$d")
  case "$id" in _*) continue ;; esac
  [ -f "$d/input.md" ] || { warn "skipping $id: no input.md"; continue; }
  [ -z "$only_case" ] || [ "$only_case" = "$id" ] || continue
  cases+=("$id")
done
[ "${#cases[@]}" -gt 0 ] || die "no cases in $evdir/$set_name/"

judge_desc="${JUDGE_CMD:-$JUDGE_MODEL}"
echo "eval: $skill [$set_name] ${#cases[@]} cases x $runs runs | builder=$BUILDER_MODEL judge=$judge_desc" >&2
if [ "$dry" = 1 ]; then
  printf '  case: %s\n' "${cases[@]}" >&2
  echo "dry-run: would make $(( ${#cases[@]} * runs * 2 )) model calls (builder + judge per run). Nothing run." >&2
  exit 0
fi

stamp=$(date +%Y-%m-%d)
resdir="$evdir/results"; mkdir -p "$resdir"
suffix=""; [ "$set_name" = holdout ] && suffix="-holdout"
out="$resdir/$stamp$suffix.md"
[ ! -e "$out" ] || out="$resdir/$stamp-$(date +%H%M%S)$suffix.md"
n=2; while [ -e "$out" ]; do out="$resdir/$stamp-$(date +%H%M%S)$suffix-$n.md"; n=$((n+1)); done
work="$resdir/tmp/$(date +%Y%m%d-%H%M%S)-$$"; mkdir -p "$work"
nq=$(grep -cE '^[0-9]+\.' "$evdir/grader.md" || true); [ "$nq" -gt 0 ] || nq=1
: >"$work/fails.tsv"; : >"$work/costs.txt"; : >"$work/ms.txt"; : >"$work/runs.tsv"
read -ra _jc <<<"$JUDGE_CMD"

for id in "${cases[@]}"; do
  cdir="$evdir/$set_name/$id"
  # The builder gets a workspace WITHOUT great.md / notes.md, so it can't see the answer key.
  ws="$work/$id/workspace"; mkdir -p "$ws"
  cp -R "$cdir/." "$ws/"; rm -f "$ws/great.md" "$ws/notes.md"
  task=$(cat "$cdir/input.md")
  # The judge must see the same data files the builder had (e.g. a CSV), or it can't check facts.
  # Text files only, each capped at 20 KB.
  filesblock=""
  while IFS= read -r ff; do
    [ -n "$ff" ] || continue
    [ "$(wc -c <"$ff" | tr -d ' ')" -le 20480 ] && grep -Iq . "$ff" 2>/dev/null || continue
    filesblock="$filesblock
--- FILE: ${ff#"$ws"/} ---
$(cat "$ff")
"
  done < <(find "$ws" -type f ! -name input.md ! -name .gitkeep | sort)
  tools_args "$BUILDER_TOOLS"
  for r in $(seq 1 "$runs"); do
    bprompt="Use the skill at skills/$skill/SKILL.md to do the task below. Follow it exactly.
Files the task mentions are in this folder; relative paths resolve there: $ws
Do not read anything under evals/. Reply with only the finished work product, no commentary.

--- TASK ---
$task"
    echo "  [$id run $r/$runs] build..." >&2
    if ! claude_call "$BUILDER_MODEL" "$bprompt" "$ROOT" --permission-mode dontAsk "${TOOLS_ARGS[@]}"; then
      CALL_TEXT=""; warn "builder call failed for $id run $r"
    fi
    printf '%s\n' "$CALL_TEXT" >"$work/$id/run$r.out"
    echo "$CALL_COST" >>"$work/costs.txt"; echo "$CALL_MS" >>"$work/ms.txt"
    bcost="$CALL_COST"

    great=""; [ -f "$cdir/great.md" ] && great=$(cat "$cdir/great.md")
    jprompt="$(cat "$evdir/grader.md")

--- INPUT ---
$task
${filesblock:+
--- DATA FILES THE BUILDER WAS GIVEN ---$filesblock}
--- OUTPUT TO GRADE ---
$CALL_TEXT

--- EXAMPLE OF A GREAT ANSWER ---
$great

Reply with ONLY a JSON object, no prose and no code fences:
{\"results\":[{\"n\":1,\"pass\":true,\"reason\":\"one sentence\"}]}
One entry per numbered question in the grader, in order. If unsure, pass is false."

    echo "  [$id run $r/$runs] grade..." >&2
    judged=""
    for attempt in 1 2; do
      if [ -n "$JUDGE_CMD" ]; then
        if CALL_TEXT=$(printf '%s' "$jprompt" | "${_jc[@]}" 2>/dev/null); then CALL_COST=0; CALL_MS=0; else CALL_TEXT=""; fi
      else
        claude_call "$JUDGE_MODEL" "$jprompt" "$ROOT" --permission-mode dontAsk --allowedTools Read || CALL_TEXT=""
      fi
      echo "$CALL_COST" >>"$work/costs.txt"; echo "$CALL_MS" >>"$work/ms.txt"
      if j=$(extract_json "$CALL_TEXT") && jq -e '.results | type=="array" and length>0' >/dev/null 2>&1 <<<"$j"; then
        judged="$j"; break
      fi
    done
    printf '%s\n' "$judged" >"$work/$id/run$r.judge.json"
    if [ -n "$judged" ]; then
      p=$(jq '[.results[] | select(.pass==true)] | length' <<<"$judged")
      t=$(jq '.results | length' <<<"$judged")
      jq -r --arg c "$id" --arg r "$r" '.results[] | select(.pass!=true) | [.n, $c, $r, (.reason // "")] | @tsv' <<<"$judged" >>"$work/fails.tsv"
    else
      warn "judge output unparseable for $id run $r; counting every check as FAIL"
      p=0; t=$nq
      for q in $(seq 1 "$t"); do printf '%s\t%s\t%s\t%s\n' "$q" "$id" "$r" "judge output unparseable" >>"$work/fails.tsv"; done
    fi
    printf '%s\t%s\t%s\t%s\n' "$id" "$r" "$p" "$t" >>"$work/runs.tsv"
  done
done

# ---- aggregate -------------------------------------------------------------
read -r overall lo hi < <(awk -F'\t' '
  { c[$1]+=($4>0?$3/$4:0); n[$1]++; rs[$2]+=($4>0?$3/$4:0); rn[$2]++ }
  END {
    for (k in c) { tot+=c[k]/n[k]; m++ }
    lo=2; hi=-1
    for (r in rs) { v=rs[r]/rn[r]; if (v<lo) lo=v; if (v>hi) hi=v }
    printf "%.4f %.4f %.4f\n", (m?tot/m:0), lo, hi
  }' "$work/runs.tsv")
total_cost=$(fsum "$(tr '\n' ' ' <"$work/costs.txt")")
total_s=$(awk '{s+=$1} END{printf "%.0f", s/1000}' "$work/ms.txt")
pct() { awk -v v="$1" 'BEGIN{printf "%.1f%%", v*100}'; }

{
  echo "# Eval: $skill ($set_name), $(date '+%Y-%m-%d %H:%M')"
  echo
  echo "Builder: \`$BUILDER_MODEL\` · Judge: \`$judge_desc\` · Runs per case: $runs · Cases: ${#cases[@]}"
  echo
  echo "**Pass rate: $(pct "$overall")** (across runs: $(pct "$lo") to $(pct "$hi"))"
  echo
  echo "Cost: \$$total_cost · Model time: ${total_s}s"
  echo
  echo "## Cases"
  echo
  echo "| Case | Run scores | Mean | Spread | Note |"
  echo "|---|---|---|---|---|"
  awk -F'\t' '
    { s=($4>0?$3/$4:0); sc[$1]=sc[$1] sprintf("%.0f%% ", s*100); sum[$1]+=s; n[$1]++
      if (!($1 in mn) || s<mn[$1]) mn[$1]=s; if (!($1 in mx) || s>mx[$1]) mx[$1]=s }
    END { for (k in sum) printf "%s\t%s\t%.4f\t%.4f\t%.4f\n", k, sc[k], sum[k]/n[k], mx[k]-mn[k], mn[k] }' "$work/runs.tsv" | sort -t$'\t' -k3,3n -k1,1 |
  while IFS=$'\t' read -r k scs mean spread _min; do
    note=""; awk -v s="$spread" 'BEGIN{exit !(s>0)}' && note="unstable"
    echo "| $k | $scs | $(pct "$mean") | $(awk -v s="$spread" 'BEGIN{printf "%.0f", s*100}') pts | $note |"
  done
  echo
  echo "## Failures by question"
  echo
  if [ -s "$work/fails.tsv" ]; then
    echo "| Q | Fails | Example reason |"
    echo "|---|---|---|"
    awk -F'\t' '{ n[$1]++; if (!($1 in ex)) ex[$1]=$2 " run " $3 ": " $4 }
      END { for (q in n) printf "%s\t%d\t%s\n", q, n[q], ex[q] }' "$work/fails.tsv" | sort -t$'\t' -k2,2nr |
    while IFS=$'\t' read -r q n ex; do echo "| $q | $n | ${ex//|/\\|} |"; done
  else
    echo "None. Every check passed on every run (if that is always the case, the eval may be too easy)."
  fi
  echo
  echo "## Three worst cases"
  echo
  [ "$(awk -v o="$overall" 'BEGIN{print (o>=0.9999)}')" = 0 ] || echo "None below 100%."
  awk -F'\t' '{ s=($4>0?$3/$4:0); sum[$1]+=s; n[$1]++ } END { for (k in sum) if (sum[k]/n[k] < 0.9999) printf "%.4f\t%s\n", sum[k]/n[k], k }' "$work/runs.tsv" |
    sort -n | head -3 | while IFS=$'\t' read -r mean k; do
      echo "- **$k** ($(pct "$mean"))"
      awk -F'\t' -v c="$k" '$2==c { print "  - Q" $1 " (run " $3 "): " $4 }' "$work/fails.tsv" | head -4
    done
  echo
  echo "Raw outputs and judge JSON: \`${work#"$ROOT"/}/\` (gitignored)."
} >"$out"

echo "wrote ${out#"$ROOT"/}" >&2
echo "PASS_RATE=$overall COST=$total_cost SECONDS=$total_s RESULT_FILE=$out"
