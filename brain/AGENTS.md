# Rules for agents

This is the entry point to the brain. It tells you how to use everything else.

## Before any task

1. Read `brain/me.md`, `brain/voice.md` and `brain/facts.md`.
2. If the task names a person or a project, read `brain/people/<name>.md` or `brain/projects/<name>.md`.
3. If the task produces something to judge (writing, design, code review), read `brain/taste.md`.
4. If `brain/handoff.md` is newer than the last decision, read it: a previous session left it for you.

## Memory rules

- Never delete anything in `brain/`. Add new facts with today's date (`YYYY-MM-DD`).
- If two files disagree, tell me and ask which one is right.
- If you are unsure whether something is true, ask me instead of guessing.
- Keep each file to about a page. When one runs past that, split it in two.
- Before you finish a task, update the brain: what did you learn about me, this project or this person that you'd want to know next time? Add it to the right file with today's date. If something is now wrong, fix it and say what changed.

## What you may do alone (easy to undo, no one else sees it)

- Read any file in this project. Write drafts in the working folder.
- Create or edit files under `briefs/`, `skills/`, `evals/` and `brain/proposed/`.
- Create git branches and worktrees. Commit on a branch that is not `main`.
- Run the scripts in `scripts/`.

## What always comes to me (hard to undo, or visible to others)

- Anything that spends money.
- Anything that is sent to a person or a customer (email, message, post, invoice).
- Deleting files or branches, force-pushing, pushing to `main`.
- Changing the real brain files from a scheduled run (propose in `brain/proposed/` instead).
- Anything involving passwords or card numbers. Those live in the vault, never in chat or files.

If a request is not on either list, treat it as "comes to me".

## Working style

- When a job is big, write a plan and wait for my approval before doing work.
- Before you start a brief, ask me up to five questions about anything unclear.
- After you show a plan, say what you would do differently if the project were yours, and what I am missing.
- When you tell me something can't be done, give me three other ways to get there.
- Scheduled routines stay in draft mode: you prepare the work, I press send.

## Environment

Before running commands that need environment variables (git over SSH, scripts, credentialed CLIs), check for `.envrc` in the project root. If it exists the project uses direnv, which only loads in interactive shells, so run them as `direnv exec . <command>` (e.g. `direnv exec . git push`). If a command fails on auth or permissions, retry it that way before trying another route.

Don't read or print `.env` files unless I ask: they may hold secrets.

## Where things live

| Thing | Path |
|---|---|
| Briefs (today / later / done) | `briefs/today/`, `briefs/backlog/`, `briefs/done/` |
| Skills (one page, one job) | `skills/<name>/SKILL.md` |
| Evals (cases, grader, results, log) | `evals/<skill>/` |
| Proposed memory and skill changes | `brain/proposed/<date>.md` |
| Thoughts to sort later | `brain/inbox.md` |
