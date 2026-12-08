# Using a cloud bot instead (Grok Bot and similar)

The article describes two kinds of agent tool. This skeleton is written for the first kind (local, folder-based: Claude Code, Codex, Hermes Agent, OpenClaw). The second kind runs in the cloud and stays on when your laptop is closed. The parts map over cleanly:

| Skeleton | Cloud bot |
|---|---|
| `brain/AGENTS.md` rules | The bot's description / instructions |
| `brain/` memory files | The bot's memory. Each bot keeps its own, so give every bot the facts it needs, or keep a shared file they all read |
| `skills/` | Skills (shared across all your bots) |
| `scripts/nightly-review.sh`, `morning-briefing.sh` | **Routines** (the cloud tool's schedule) |
| `scripts/run-agents.sh`, worktrees | A group chat: one bot routes the work, one whose only job is to check it |
| `reviewer` / `judge` agents | The checking bot, on a different model from the builders |
| `evals/` | Same files. Run them wherever you can run the skill |

Pick the one you'll open every day. If you're not technical, a cloud bot is the easier place to start.

**Whichever you choose, keep a copy of your memory, skills and evals as plain files**, so you can move when something better comes along. That is the point of keeping this skeleton in git.
