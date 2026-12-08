# Schedules (part 7)

The pattern: do a task by hand once, save it as a skill, then put the skill on a schedule.

| Routine | When | Script | Writes | Rule |
|---|---|---|---|---|
| Morning briefing | weekdays 07:30 | `scripts/morning-briefing.sh` | `logs/briefing-<date>.md` | Draft only. Sends nothing. |
| Nightly review | every day 23:00 | `scripts/nightly-review.sh` | `brain/proposed/<date>.md` | Proposes. Never edits the real files. You approve in the morning. |
| Improvement loop | before you leave | `scripts/improve-loop.sh <skill>` | `evals/<skill>/log.md`, commits | Edits one file only. Read the log next day. |
| Weekly cleanup | weekly, by hand | `/weekly-cleanup` skill | after you answer | Asks before each change. |

## Two rules once agents act on their own

1. **Passwords and card numbers** go in your password manager or the tool's vault. Never in chat, briefs, brain files or scripts.
2. **Anything that can't be undone** (sending, paying, deleting) gets an "ask me first" rule. It is already in `brain/AGENTS.md` and `.claude/settings.json`.

Keep every new routine in **draft mode for the first couple of weeks**: the agent prepares, you press send. Once you've agreed with its drafts ten times in a row, you can let that one run unattended.

## cron

`crontab -e`, with the absolute path to your repo. cron has a minimal `PATH`, so set it so `claude` and `jq` are found (find them with `which claude jq`).

```cron
PATH=/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin
30 7  * * 1-5  cd /ABS/PATH/TO/REPO && MCP_TOOLS='mcp__your_mail__search|mcp__your_cal__list_events' scripts/morning-briefing.sh >> logs/cron.log 2>&1
0  23 * * *    cd /ABS/PATH/TO/REPO && scripts/nightly-review.sh >> logs/cron.log 2>&1
```

## launchd (macOS)

Copy `com.example.nightly-review.plist` to `~/Library/LaunchAgents/`, replace `/ABS/PATH/TO/REPO` and the label, then:

```sh
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.example.nightly-review.plist
launchctl list | grep nightly-review     # confirm it is loaded
launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.example.nightly-review.plist   # to stop it
```

Your Mac must be awake at that time. If it's often asleep, use a cloud tool's scheduler instead (see `docs/cloud-bots.md`).

## Check a routine before you trust it

```sh
scripts/nightly-review.sh --dry-run      # shows what it would read and write
scripts/morning-briefing.sh --dry-run
```

Then run it once for real by hand, and read the output before scheduling.
