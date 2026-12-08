---
name: nightly-review
description: Read today's sessions and propose memory and skill changes in brain/proposed/ without changing anything real. Use when I say "nightly review", "what did you learn today" or when scheduled by scripts/nightly-review.sh.
disable-model-invocation: true
---

This is what makes the setup improve over time. You propose; I approve in the morning. You never change the real files.

1. Find today's sessions. Claude Code keeps transcripts as `.jsonl` files in `~/.claude/projects/<this project's path with / replaced by ->/`. The scheduler passes the exact path; otherwise pick files modified today. To read them quickly, extract the user messages with `jq -r 'select(.type=="user") | .message.content | if type=="string" then . else map(select(.type=="text") | .text) | join("\n") end' file.jsonl`, then read the assistant turns around anything interesting. Skip sessions that are themselves scheduled runs.
2. List, with the session and a short quote:
   - every **correction** I made,
   - anything I had to **ask for twice**,
   - any job I did **more than once** (a skill candidate).
3. For each one, write an exact proposed change: the file (a brain file or a skill), the lines to add or alter, and why. "Be more concise" is not a proposal; "add to voice.md: never open with 'Excited to share' (corrected 2026-12-08)" is.
4. Write everything to `brain/proposed/<YYYY-MM-DD>.md`. Group by target file. For a new skill, include a draft of the SKILL.md in the proposal.
5. Do not edit anything else. I'll approve in the morning, and approved items get applied (by me, or by you when I ask).

Done looks like: one file, `brain/proposed/<date>.md`, with exact changes and the evidence for each, and no other file touched.

Before you finish:
- `git status` shows only `brain/proposed/<date>.md` changed.
- Every proposal cites a correction, repeat or repeated job from today.
- If there was nothing to learn, say so in the file instead of inventing proposals.
- Don't copy secrets, passwords or card numbers from a transcript into the file.
