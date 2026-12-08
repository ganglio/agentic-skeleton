#!/usr/bin/env bash
# Scaffold evals/<skill>/ from evals/_template/.
#
# Usage: scripts/new-eval.sh <skill> [--dry-run]

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

skill=""; dry=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    -h|--help) usage_from_header "${BASH_SOURCE[0]}"; exit 0 ;;
    -*) die "unknown flag: $a" ;;
    *) skill="$a" ;;
  esac
done
[ -n "$skill" ] || { usage_from_header "${BASH_SOURCE[0]}" >&2; exit 1; }
case "$skill" in *[!a-z0-9-]*|-*|'') die "skill name must be kebab-case (a-z, 0-9, -)" ;; esac
[ -d "$ROOT/skills/$skill" ] || warn "skills/$skill/ does not exist yet. Create the skill first (new-skill), or the eval can't run."

dest="$ROOT/evals/$skill"
[ ! -e "$dest" ] || die "evals/$skill already exists. Not overwriting."
if [ "$dry" = 1 ]; then echo "dry-run: would create evals/$skill/ from evals/_template/"; exit 0; fi

mkdir -p "$dest/cases" "$dest/holdout" "$dest/results"
cp "$ROOT/evals/_template/grader.md" "$ROOT/evals/_template/review.md" "$ROOT/evals/_template/log.md" "$dest/"
cp -R "$ROOT/evals/_template/cases/_example" "$dest/cases/_example"
touch "$dest/holdout/.gitkeep" "$dest/results/.gitkeep"
echo "created evals/$skill/. Next: use the eval-build skill to fill it (review.md, ~15 cases, 5 holdout, grader.md)."
