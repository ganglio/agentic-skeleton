---
name: new-skill
description: Turn the job we just did into a one-page skill at skills/<name>/SKILL.md. Use when I say "make this a skill", "turn that into a skill" or "save how we did this".
---

1. Look back at this session: what the task was, the steps in the order that worked, the checks that mattered, and every mistake I corrected you on.
2. Pick a short kebab-case name for one job. If the session did two jobs, make two skills.
3. Copy `skills/_template/SKILL.template.md` to `skills/<name>/SKILL.md` and fill it in:
   - `description`: one sentence plus the phrases I actually say when I ask for it. The agent decides whether to use a skill from this line alone.
   - Steps in order, each with its reason ("never estimate a number, because people forward this email"). A reason lets a future agent make a good call in a case we didn't foresee.
   - What finished looks like.
   - "Before you finish" checks.
   - "Mistakes to avoid", each dated, from my corrections today.
4. If I showed you an example I loved, copy it into the skill folder (`examples/`) and reference it. Three examples teach more than another paragraph of rules.
5. Keep it to one page. Cut what doesn't change the output.
6. Tell me how to test it: open a fresh session and ask for the job. If I find myself adding context in chat, that context belongs in the file.

Done looks like: a skill file under one page with a clear description, ordered steps with reasons, checks, and dated mistakes.

Before you finish:
- It has one job.
- A stranger with only this file could do the job.
- No secret, password or private data was copied in.
