---
name: improve-skill
description: Let the agent improve one skill file by looping on its eval, keeping only changes that raise the pass rate. Use when I say "improve <skill>", "tune <skill>" or "run the improvement loop".
disable-model-invocation: true
---

Your job is to improve `skills/<skill>/SKILL.md`. That is the only file you may edit. Never touch the cases, the holdout or the grader: if you can change the test you will make it easier instead of making the skill better. (When `IMPROVE_LOOP=1`, a hook blocks those edits.)

Preconditions: this is a git repo with a clean working tree, and `evals/<skill>/` has cases and a grader. If not, stop and say what is missing.

Repeat up to 20 times:

1. Run `scripts/eval-run.sh <skill>` and record the pass rate.
2. Read the failures and pick the most common one.
3. Make one small change to the skill that should fix it. One change at a time, so you know what caused the result.
4. Run the eval again. If the pass rate went up, commit the change on the current branch (`git commit -m "improve <skill>: <what>"`). If it didn't, undo it (`git checkout -- skills/<skill>/SKILL.md`).
5. Add a line to `evals/<skill>/log.md`: what you tried, the before and after pass rate, cost and time.

Stop early if the pass rate reaches 95%. Then run the holdout once (`scripts/eval-run.sh <skill> --holdout`) and report the result next to the tuning score. A big gap means the skill learned the examples, not the job.

Done looks like: a log of attempts, a final pass rate, the holdout score, and the diff of the skill.

Before you finish:
- Only `skills/<skill>/SKILL.md` and `evals/<skill>/log.md` changed (check `git status`).
- Mention any step you added that did not earn its place. The same eval can show whether removing a step changes the score.

For an unattended run, use `scripts/improve-loop.sh <skill>`: same loop, driven from the shell.
