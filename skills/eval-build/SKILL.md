---
name: eval-build
description: Build an eval for one skill from past runs - read the last 30 sessions, log pass/fail, collect about 20 real cases and write a pass/fail grader. Use when I say "build an eval for <skill>", "test this skill" or "make cases for <skill>".
---

An eval is a test for the agent: a job where I already know what great looks like, and a way to score what comes back. Build it around one skill. Work in `evals/<skill>/` (create it with `scripts/new-eval.sh <skill>` if missing).

1. **Read before you write a test.** Open the last 30 times the agent did this job: sessions, files or outputs I point you at, including the steps it took. For each, write PASS or FAIL and one line on what went wrong, into `evals/<skill>/review.md`. This is the least glamorous step and the most important: after 30 you will see the same four or five failures repeating, and those failures are what the test has to catch. If fewer than 30 exist, use what there is and say so.
2. **Collect about 20 real cases** from work already done. Each is a folder `cases/<YYYY-MM-DD or slug>/` with `input.md` (what I asked for plus the files it needed), `great.md` (the version I actually used) and `notes.md` (why it was good). At least a third must be hard, including cases where the agent got it wrong before. If every case is easy everything passes and I learn nothing.
3. **Hold back five.** Move five of the cases, mixed easy and hard, into `holdout/`. They are never used while tuning. They check later whether the skill got better at the job or only at my examples.
4. **Write `grader.md`**: three to six yes/no questions, each from a failure you saw in step 1. Use PASS or FAIL, not a 1-5 scale, because "3 out of 5" doesn't say what to fix and two judges disagree about what 3 means. Start from `evals/_template/grader.md`.
5. **Calibrate the judge.** Ask me to grade ten results by hand. Compare with the judge's. Where we disagree, rewrite the rubric until we mostly match.
6. Tell me to run `scripts/eval-run.sh <skill>`.

Done looks like: `evals/<skill>/` with about 15 cases, 5 holdout cases, a grader of 3-6 questions each traceable to an observed failure, and `review.md`.

Before you finish:
- A third of the cases are hard.
- Nothing in `holdout/` is referenced in the grader or the skill.
- No secret or private customer data is in a case unless I agreed.
