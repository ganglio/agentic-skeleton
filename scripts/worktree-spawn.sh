#!/usr/bin/env bash
# Give an agent its own git worktree for one brief, so parallel agents never touch each other's files.
#
# Usage: scripts/worktree-spawn.sh <brief.md> [--base BRANCH] [--dry-run]
#
# Creates ../<repo>-<slug> on a new branch <slug> (slug = brief filename without .md).
# Copies the brief into the worktree as .brief.md. Prints the worktree path on stdout.
# Reuses the worktree if it already exists. Never deletes anything.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need git

brief=""; base=""; dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --base) base="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    -*) die "unknown flag: $1" ;;
    *) brief="$1"; shift ;;
  esac
done
[ -n "$brief" ] || { usage_from_header "${BASH_SOURCE[0]}" >&2; exit 1; }
[ -f "$brief" ] || die "no such brief: $brief"
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "not a git repo (git init)"

slug=$(basename "$brief" .md | tr '[:upper:] _' '[:lower:]--' | sed 's/[^a-z0-9-]//g')
[ -n "$slug" ] || die "could not derive a slug from $brief"
wt="$(dirname "$ROOT")/$(basename "$ROOT")-$slug"
[ -n "$base" ] || base=$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)

if [ "$dry" = 1 ]; then echo "dry-run: would run: git worktree add $wt -b $slug $base" >&2; echo "$wt"; exit 0; fi

if [ -d "$wt" ]; then
  warn "worktree already exists, reusing: $wt"
else
  git -C "$ROOT" rev-parse HEAD >/dev/null 2>&1 || die "repo has no commits yet; commit once first"
  if git -C "$ROOT" show-ref --verify --quiet "refs/heads/$slug"; then
    git -C "$ROOT" worktree add "$wt" "$slug" >&2
  else
    git -C "$ROOT" worktree add "$wt" -b "$slug" "$base" >&2
  fi
fi
cp "$brief" "$wt/.brief.md"
echo "$wt"
