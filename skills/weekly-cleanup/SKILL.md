---
name: weekly-cleanup
description: Audit brain/ for stale, contradictory and duplicated facts and sort inbox.md. Use when I say "clean up the brain", "weekly cleanup" or "sort my inbox".
---

1. Read every file in `brain/`, including `inbox.md`.
2. List, with file and line:
   - anything that looks out of date (dated facts about things that change, finished projects marked active),
   - anything two files disagree about,
   - anything written down twice,
   - files past about a page, with a proposed split.
3. Sort each line in `inbox.md` into the right file with today's date. Show me the mapping before moving anything.
4. Ask me about each item before you change it, one at a time. Memory is only useful if it's trusted, and a silent "fix" breaks that trust.
5. After I answer, apply only what I approved. Don't delete: mark replaced facts as superseded with a date and a pointer.

Done looks like: a short report (what was found, what I approved, what changed), `inbox.md` empty or each remaining line explained.

Before you finish:
- Run `scripts/check-brain-size.sh` and report anything over a page.
- Nothing was changed that I didn't approve.
