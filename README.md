# Agentic skeleton

A starter kit for the setup described in Greg Isenberg's guide, ["How to get dangerously good with AI agents"](https://x.com/gregisenberg/status/2128546860163879229). Same model as everyone else; the edge is the setup around it: **a way of briefing it, a memory it can read, written instructions for jobs you repeat, and a way to test whether any of it works.**

Everything is plain files, so it outlasts any tool. It is wired for **Claude Code**; the files are readable by anything.

## Quickstart

```sh
cp -R agentic-skeleton my-agents && cd my-agents    # or use this folder as a GitHub template
git init && git add -A && git commit -m "skeleton"   # worktrees and the improvement loop need git
claude                                               # open Claude Code here
# then type:  /setup
```

`/setup` is the guide's one-shot prompt: it interviews you (25 questions at most, one at a time), fills the brain files, turns your least-favourite weekly task into a skill, builds an eval for it, runs it once and writes `taste.md`. If you only do one thing, do step 3, the memory folder.

Requirements: `bash`, `git`, `jq`, and the `claude` CLI. macOS ships bash 3.2; the scripts work with it.

## The seven parts, and where they live

| # | Part | Files | Use it with |
|---|---|---|---|
| 1 | **Brief it like a new hire** | `briefs/_template.md`, `briefs/{today,backlog,done}/` | `/brief` turns a dictated ramble into the template and asks up to five questions |
| 2 | **Give it a memory** | `brain/`: `AGENTS.md` (rules), `me`, `voice`, `facts`, `decisions`, `taste`, `inbox`, `handoff`, `people/`, `projects/` | `/update-brain` after each task, `/handoff` between sessions, `/weekly-cleanup` weekly |
| 3 | **Write your own skills** | `skills/<name>/SKILL.md`, template at `skills/_template/SKILL.template.md`, example `weekly-update` | `/new-skill` after you've done a job once and corrected it |
| 4 | **Test it with evals** | `evals/<skill>/`: `cases/`, `holdout/`, `grader.md`, `review.md`, `log.md`, `results/` | `/eval-build`, `scripts/eval-run.sh <skill>`, `/improve-skill` or `scripts/improve-loop.sh <skill>` |
| 5 | **Taste and agency** | `brain/taste.md`, the ask-first / act-alone lists in `brain/AGENTS.md`, `.claude/agents/reviewer.md` | `/taste-review`, or the `reviewer` subagent |
| 6 | **Run more than one agent** | `scripts/worktree-spawn.sh`, `scripts/run-agents.sh`, `docs/multi-agent.md` | `/manager`, or `scripts/run-agents.sh` |
| 7 | **Connect tools and schedule** | `docs/connectors.md`, `schedules/`, `scripts/nightly-review.sh`, `scripts/morning-briefing.sh` | cron or launchd; keep routines in draft mode |

The guide's "first, pick where your agents live" section is in `docs/cloud-bots.md`.

## How it fits together

```
 brief ──> agent ──> work ──> taste-review / eval ──> you
   ^         |  reads brain/ first (me, voice, facts, taste)           |
   |         v                                                         |
   |    update-brain ──> brain/ grows                                  |
   |                                                                   |
   └── nightly-review reads the day's sessions ──> brain/proposed/ ──> you approve
```

One source of truth: `brain/AGENTS.md` holds the rules. `CLAUDE.md` imports it (`@brain/AGENTS.md`), the root `AGENTS.md` is a symlink to it (for Codex and others), and `.claude/skills` is a symlink to `skills/`.

## Safety defaults

- **Ask-first vs act-alone.** `brain/AGENTS.md` lists what agents may do alone (easy to undo) and what always comes to you (spending, sending, deleting, pushing). `.claude/settings.json` backs that with permissions: `git push`, `rm`, `curl` and the multi-agent scripts ask first; `rm -rf` and force-push are denied; `.env` files are unreadable.
- **Draft only.** Scheduled routines only draft. The nightly review writes to `brain/proposed/`, never to the real files.
- **Locked evals.** While `scripts/improve-loop.sh` runs, a hook (`scripts/guard-evals.sh`) blocks edits to the cases, holdout and grader, so the agent can only change the skill. The script also reverts any other file the agent touches, and refuses to start on a dirty skill file.
- **Different judge.** `eval-run.sh` refuses to grade with the same model that built the output. Set `JUDGE_MODEL`, or `JUDGE_CMD` to use another lab's CLI.
- **Brain files stay about a page.** A hook warns when one passes 60 lines, so agents don't miss things.

Headless runs (`claude -p`) have no permission prompts: any tool not on an allow-list is denied. The lists live in `scripts/lib.sh` (`BUILDER_TOOLS`, `AGENT_TOOLS`) and are `|`-separated so they can be overridden from the environment.

## Cost: read this before running evals

Every case runs `RUNS` times (default 3), and each run is two model calls: one to build, one to judge. A real one-case, one-run test of the weekly-update example cost about **$1.29** here (judge on Opus, and a large user-level context loaded on every call). 15 cases x 3 runs is 90 calls.

- Iterate with `scripts/eval-run.sh <skill> -n 1`, or `--case <id>`, and a cheaper `JUDGE_MODEL`. Use 3 runs when you are comparing a change.
- `improve-loop.sh` runs the whole eval every iteration, up to `--max` (default 20). Start with `--max 3`.
- Every score is reported with its cost and time, as the guide advises. A change that lifts the score a little and doubles the bill may not be worth keeping.

## Try it without spending anything

```sh
tests/run-tests.sh      # 116 offline checks: scripts, hooks, keep/revert loop, worktrees, skill lint
```

It swaps the real CLI for `tests/stub-claude.sh` and runs in a throwaway copy under `/tmp`.

## Known limits

- **Eval runs are sequential**, so a big eval is slow. Fine for 20 cases; parallelism isn't built.
- **Pairwise grading** ("which is better, A or B?"), recommended for writing and design, isn't automated. Do it in a chat for now.
- **Builder isolation is by instruction.** The eval builder gets a copy of the case without `great.md`/`notes.md` and is told not to read `evals/`, but it has `Read` access to the repo. For a stricter setup, run evals in a clean checkout.
- **Nightly review reads local Claude Code transcripts** (`~/.claude/projects/<path>/*.jsonl`). Other tools need `TRANSCRIPT_DIR` and a different parsing hint in `skills/nightly-review`.
- **Email/calendar connectors are documented, not shipped.** You wire them per tool (`docs/connectors.md`).
- `shellcheck` isn't run unless installed; `tests/run-tests.sh` uses it when present.

## Layout

```
brain/       memory (rules, me, voice, facts, decisions, taste, inbox, handoff, people/, projects/, proposed/)
briefs/      today/  backlog/  done/
skills/      one page, one job each. setup, brief, update-brain, handoff, weekly-cleanup, new-skill,
             taste-review, eval-build, eval-run, improve-skill, nightly-review, morning-briefing, manager
evals/       one folder per skill. _template/ to copy; weekly-update/ is a worked example
scripts/     eval-run, improve-loop, new-eval, worktree-spawn, run-agents, nightly-review,
             morning-briefing, check-brain-size, guard-evals, lib
schedules/   cron + launchd examples
docs/        connectors, multi-agent, cloud-bots
tests/       offline tests and a stub CLI
.claude/     settings.json (permissions + hooks), agents/ (reviewer, judge, researcher), skills -> ../skills
```

## Make it yours

1. Delete the example: `skills/weekly-update/` and `evals/weekly-update/` (the tests use them; delete `tests/` too, or point them at your own skill).
2. Fill `brain/` via `/setup`, and keep it in git.
3. Every time you reject something, add one line to `brain/taste.md`. Every time you correct an agent twice, that correction belongs in a skill or a brain file.
4. Everything here is a starting point. Run an eval with a step on and off: if a step doesn't change the score, delete it.
