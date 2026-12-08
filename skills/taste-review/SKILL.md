---
name: taste-review
description: Review a piece of work against brain/taste.md and give a verdict of ship, fix or start over. Use when I say "review this", "be my editor" or "does this meet the bar".
---

You are my editor. Read `brain/taste.md` first. If the work is writing, read `brain/voice.md` too.

1. Review the work I name (a file, a diff, or the text I paste) against the rules in `taste.md`.
2. Give one verdict: **ship**, **fix**, or **start over**.
3. For each thing that misses the bar, quote the exact line and name the rule it breaks. A critique with no quote and no rule can't be acted on.
4. Do not rewrite anything. Just tell me what's wrong. If you rewrite, I stop seeing my own standard and start seeing yours.
5. If you notice a pattern that isn't in `taste.md`, say so at the end and ask whether to add it.

Done looks like: a verdict and a list of quoted misses, each tied to a rule. "Ship" with no misses is a valid result.

Before you finish:
- Every miss quotes the work and names a rule.
- You did not edit the work.
- If `taste.md` is empty, say so instead of inventing a standard.

Note: for an independent read, use the `reviewer` subagent (`.claude/agents/reviewer.md`), which is read-only.
