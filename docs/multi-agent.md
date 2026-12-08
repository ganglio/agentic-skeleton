# Run more than one agent (part 6)

By now your setup knows your business, does the work your way, and can show when it's improving. The next step is to run more than one agent at a time.

## First try

1. Write three briefs for three tasks that don't depend on each other. Put them in `briefs/today/` (use the `brief` skill).
2. Each agent gets its own space: a separate git worktree for code, a separate folder for anything else.
3. A reviewer on a **different model** checks each result against `brain/taste.md` and the eval before you see it.
4. You read one summary and decide: approve, send back, or cancel.

```sh
scripts/run-agents.sh --dry-run      # see what would start
scripts/run-agents.sh                # start up to 3 agents, one per brief
# -> logs/<slug>.log per agent, logs/summary-<date>.md for you
```

Add a line `Eval: <skill>` to a brief and the manager runs that skill's eval on finish.

What a worktree is: a separate copy of the project on its own branch, so three agents can edit at once without touching each other's files.

```sh
scripts/worktree-spawn.sh briefs/today/pricing-page.md     # = git worktree add ../<repo>-pricing-page -b pricing-page
git worktree list
git worktree remove ../<repo>-pricing-page                 # to cancel (this asks you first)
```

## Habits that make it work

- **Start with two or three agents.** What runs short is your time to review, and you only find your limit by adding one at a time.
- **Good fits:** tasks with a clear finish line and an eval behind them. Keep fuzzy, judgment-heavy work for the session you're sitting in.
- **Review in batches.** If you check every time one finishes, you never get to think. Agents log to `logs/`; look at everything twice a day.
- **Keep a backlog** of briefs in `briefs/backlog/`. Agents finish at odd times; with a backlog the manager can hand out the next job without waiting for you. Fill it at the end of the day, by voice, while the work is still in your head.
- **Right model for the job.** Strongest for planning and review, faster and cheaper for the bulk. Set `BUILDER_MODEL`, `REVIEW_MODEL`.
- **Reviewer ≠ builder.** Models go easy on their own output. To use another lab's model as reviewer or judge, set `JUDGE_CMD` (see `scripts/lib.sh`).

## Hitting your usage limit?

Ask whether your agents are waiting on the limit or waiting on you. If they're waiting on you, another subscription won't change anything and better briefs will. If they really are waiting on the limit, add a plan from a **second lab** first, so the reviewer is a different model from the builder. After that, add seats of whichever one does most of the work. Top plans run a couple hundred dollars a month each, so stacking many only pays off when you have that much clearly written work ready to hand out.

Whatever you pay for, keep memory, skills and evals as plain files in your own folder. The best model keeps changing; plain files let you point whichever one is best at everything you've built.
