---
name: handoff
description: Write brain/handoff.md so a fresh session can continue this work. Use when I say "handoff", "we'll continue in a new session", or when the session starts repeating itself or forgetting things.
---

Long sessions rot: old instructions, dead ends and tool output pile up and answers get worse. The fix is a fresh session, which only works if the next one can pick up where this one stopped.

Overwrite `brain/handoff.md` with, in this order and under one page:

- **Date** (today).
- **What we decided, and why.** The why matters, because the next session will be tempted to relitigate.
- **What's finished and what's left.**
- **Files that matter.** Paths only, with a few words each.
- **What we tried that didn't work.** So it isn't tried again.

Then tell me to open a new session, and the exact first line to say ("Read brain/handoff.md and continue").

Done looks like: a handoff a stranger could act on, and no information only in this chat.

Before you finish:
- Run `update-brain` first if there are durable facts in this session that belong in other files.
- Nothing in the handoff contradicts `decisions.md`.
