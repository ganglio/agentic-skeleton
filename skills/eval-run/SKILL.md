---
name: eval-run
description: Run a skill's eval, grade it with a different model and report the pass rate, spread, cost and the worst cases. Use when I say "run the eval for <skill>", "score <skill>" or "how good is <skill> now".
---

1. Run `scripts/eval-run.sh <skill>`. By default it runs every case in `evals/<skill>/cases/` three times, because agents don't give the same answer twice and a skill that passes once and fails once has a problem an average hides. Add `--holdout` only when I ask, or at the end of an improvement loop.
2. The script grades each output with `evals/<skill>/grader.md` using a judge that is a different model from the builder, because models go easy on their own work. Don't grade it yourself.
3. Read `evals/<skill>/results/<date>.md` and report:
   - the pass rate, and the spread (lowest and highest run),
   - cost and time next to the score. A change that lifts the score a little and doubles the bill may not be worth keeping,
   - the three worst cases, with why each failed,
   - one change to the skill that would fix the most failures.
4. Do not change the skill, the cases or the grader in this skill. Suggest only.

Done looks like: a short report with pass rate, spread, cost, time, three worst cases and one proposed change.

Before you finish:
- The judge model differs from the builder model (shown at the top of the results file).
- If the pass rate is 100% on easy cases only, say the eval is too easy.
- If a case failed on one run and passed on another, call it out as unstable.
