---
name: manager
description: Run several agents in parallel - one per brief in briefs/today, each in its own git worktree - then run the matching eval and taste review and send one summary. Use when I say "run today's briefs", "start the agents" or "manage these".
disable-model-invocation: true
---

Start with two or three agents. The thing that runs short is my time to review, and I only find my limit by adding one at a time. Pick briefs with a clear finish line and an eval behind them; keep fuzzy, judgment-heavy work for the session I'm sitting in.

1. Read `brain/AGENTS.md` and every brief in `briefs/today/`. If there are more than three, run three and leave the rest for the next round.
2. For each brief, create a worktree so agents can't touch each other's files: `scripts/worktree-spawn.sh briefs/today/<brief>.md`. For work that isn't code, it uses a separate folder instead.
3. Start one agent per brief in its worktree, with the brief as its task. `scripts/run-agents.sh` does steps 2-4 headlessly; in a live session, use subagents. Use a faster, cheaper model for the bulk of the work and the strongest for planning and review.
4. Each agent writes progress to `logs/<slug>.log`. Check logs in batches, not every time one finishes.
5. When an agent finishes, run the matching eval (`scripts/eval-run.sh <skill>`) if there is one, and the `taste-review` skill through the `reviewer` subagent, which should be a different model from the builder.
6. Send me one summary: what shipped, what failed, what needs my decision. Move finished briefs to `briefs/done/`. Don't merge, push or send anything.
7. Do not ask me anything until all agents are finished or stuck.

Done looks like: one summary with three sections (shipped, failed, needs decision), each item linking to its branch and log.

Before you finish:
- Every agent worked in its own worktree.
- Nothing was pushed, merged, sent or deleted.
- Stuck agents are listed with where they got stuck.
