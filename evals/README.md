# Evals

An eval is a test for your agent: a job where you already know what a great answer looks like, and a way to score what comes back. Change one thing, run it again, keep the change only if the score went up.

## Layout (one folder per skill)

```
evals/<skill>/
  cases/<id>/        ~15 cases used while tuning
    input.md           what I asked for, plus the files it needed
    great.md           the version I actually used
    notes.md           why this one was good
    (any other files the input refers to)
  holdout/<id>/      ~5 cases never looked at while tuning
  grader.md          3-6 pass/fail questions
  review.md          the pass/fail log of the last 30 real runs
  log.md             improvement attempts and what happened
  results/<date>.md  one table per run
```

Scaffold with `scripts/new-eval.sh <skill>`. Build it with the `eval-build` skill. Run with `scripts/eval-run.sh <skill>`.

## Rules of thumb (from the guide)

1. **Read before you test.** Review 30 real sessions and mark pass/fail first. The same few failures repeat, and they are what your grader must catch.
2. **Real cases, a third hard.** Include cases the agent got wrong before. If everything is easy, everything passes and you learn nothing.
3. **Pass/fail, not 1-5.** Three to six questions, each from an observed failure. Score = percent of checks passed.
4. **A different model judges.** Models go easy on their own output. Set `JUDGE_MODEL` or `JUDGE_CMD` (see `scripts/lib.sh`).
5. **Check the judge against you.** Grade ten by hand, compare, rewrite the rubric until you mostly match.
6. **Run each case three times.** A skill that passes once and fails once has a problem an average hides.
7. **Write cost and time next to the score.** A small lift that doubles the bill may not be worth it.
8. **Hold back five.** Run them every few weeks to check the skill got better at the job, not only at your examples.
9. **Pairwise for taste.** For writing and design, show the judge old and new output unlabeled and ask which is better and why (not automated yet; do it in a chat for now).
10. **Use it to delete.** Run with a step on and off. Keep only steps that earn their place.
11. **Re-run on new models** to see whether the new one is better for your work.
12. **Lock the test.** The improvement loop may edit only the skill, never the cases, holdout or grader.

## Config (env vars)

| Var | Default | Meaning |
|---|---|---|
| `CLAUDE_BIN` | `claude` | CLI used for builder and (default) judge |
| `BUILDER_MODEL` | `sonnet` | model that runs the skill |
| `JUDGE_MODEL` | `opus` | model that grades. Must differ from builder |
| `JUDGE_CMD` | unset | command that reads a prompt on stdin and prints text (e.g. another lab's CLI). Overrides `JUDGE_MODEL` |
| `RUNS` | `3` | runs per case |
