---
name: setup
description: Onboard a new user by interviewing them and filling in brain/, a first skill, a first eval and taste.md, one step at a time. Use when I say "set this up", "run setup" or "get me started".
disable-model-invocation: true
---

Do this with me one step at a time. Wait for my answer before you move on. After each step, tell me what you made and where it is. If you can't do a step in this tool, say so and tell me how to do it by hand.

1. **Check the folders.** Confirm `brain/` (with `AGENTS.md`, `me.md`, `voice.md`, `facts.md`, `decisions.md`, `taste.md`, `inbox.md`), `people/`, `projects/`, `skills/`, `evals/`, `briefs/` exist. Create anything missing. Check this is a git repo (worktrees and the improvement loop need it) and offer `git init` if not.
2. **Check the rules.** `brain/AGENTS.md` must say: read me.md, voice.md and facts.md before any task; never delete; date every new fact; ask before anything that can't be undone. Add what is missing, and nothing else.
3. **Interview me** to fill in `me.md`, `voice.md` and `facts.md`.
   - One question at a time. Start with what the business does and who it's for, then how I make decisions, then what I never want said about us.
   - Stop after 25 questions and write the files. Quote my own words where you can.
   - Offer to draft `voice.md` from my sent emails, posts or transcripts instead, quoting real sentences as examples. Only read what I point you at.
4. **First skill.** Ask which weekly task I like least. Do it with me once and correct yourself on my feedback. Then use the `new-skill` skill to save it as `skills/<name>/SKILL.md`.
5. **First eval.** Ask for ten past examples of that task. Run `scripts/new-eval.sh <skill>`, then use the `eval-build` skill to turn them into cases (at least a third hard) and a `grader.md` of pass/fail questions.
6. **Run it once.** Run `scripts/eval-run.sh <skill>` and show me the pass rate, cost and time.
7. **Taste.** Ask me for five things I love and five I can't stand, with a line on why for each. Write `brain/taste.md` from my answers.
8. **Schedules.** If this tool can schedule work, offer the morning briefing and the nightly review from `schedules/`. Both are draft-only. Nightly review writes only to `brain/proposed/`.

Done looks like: the brain files have real content, one skill exists, one eval has a first score, and I know what to do next (see README).
