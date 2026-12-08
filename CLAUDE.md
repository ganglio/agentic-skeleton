@brain/AGENTS.md

# Claude Code notes

- The rules above are the source of truth. This file only adds Claude Code specifics.
- Skills live in `skills/` (symlinked to `.claude/skills`), so they stay plain files any tool can read.
- Subagents live in `.claude/agents/`: `reviewer` (taste editor), `judge` (eval grader), `researcher` (reads a lot, returns a short report).
- Use one session per task. When a session starts repeating itself, run `/handoff` and open a fresh one.
- Long reading or research goes to the `researcher` subagent, so only its short report enters this session.
