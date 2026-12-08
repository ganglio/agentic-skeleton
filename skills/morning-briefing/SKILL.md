---
name: morning-briefing
description: Draft a morning briefing from my inbox and calendar - three emails to reply to with drafts, today's meetings with prep, and anything still open. Draft only. Use when I say "morning briefing" or when scheduled by scripts/morning-briefing.sh.
disable-model-invocation: true
---

Draft only. Do not send, reply, accept, decline or create anything in any external tool. The connectors should be read-only; if one is not, still don't write to it.

1. Read my inbox and my calendar through the connected tools (see `docs/connectors.md`). If none are connected, say so in the output and stop, rather than inventing a briefing.
2. Read `brain/me.md`, `brain/voice.md` and `brain/facts.md`, plus the page for anyone or anything named in the emails.
3. Write the briefing:
   - **Reply needed**: the three emails that most need a reply from me, each with a draft in my voice. Why three: more than that and none get done.
   - **Today**: each meeting with one line of prep.
   - **Still open**: anything from yesterday that's unresolved (check `brain/handoff.md` and yesterday's briefing).
4. Save it to `logs/briefing-<YYYY-MM-DD>.md`. That folder is gitignored, so email content stays out of git, and it keeps the briefing from being mistaken for a brief in `briefs/today/`.
5. Don't state a fact about me or the company that isn't in `brain/facts.md`.

Done looks like: one file, under a page, with drafts only and nothing sent.

Before you finish:
- Nothing was sent or changed in an external tool.
- Each draft follows `voice.md`.
- No password, card number or private link was copied into the file.

This routine stays in draft mode for the first couple of weeks. Once I've agreed with its drafts ten times in a row, I may let it run without me.
