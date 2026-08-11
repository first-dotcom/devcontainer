#!/bin/sh
# Inventory of the docs+memory corpus managed by the docs-memory-cleanup skill.
# Run from the repo root.
#   inventory.sh             lines | budget | terminal-markers | path
#   inventory.sh --headings  every ##/### heading in the corpus incl. archives,
#                            sorted. Snapshot before and after an apply; the
#                            diff must be empty apart from renames the dry-run
#                            plan lists.
set -eu

MEMDIRS=".claude/memory backend/.claude/memory frontend/.claude/memory"

managed() {
  {
    for f in CLAUDE.md backend/CLAUDE.md frontend/CLAUDE.md; do
      [ -f "$f" ] && printf '%s\n' "$f"
    done
    for d in $MEMDIRS .claude/audits; do
      [ -d "$d" ] && find "$d" -maxdepth 1 -name '*.md'
    done
    find docs -name '*.md' -not -path '*/archive/*'
  } | sort -u
}

if [ "${1:-}" = "--headings" ]; then
  find $MEMDIRS .claude/audits docs -name '*.md' 2>/dev/null | sort -u \
    | xargs grep -h -E '^#{2,3} ' 2>/dev/null | sort
  exit 0
fi

budget() {
  case "$1" in
    CLAUDE.md|backend/CLAUDE.md|frontend/CLAUDE.md) echo 120 ;;
    docs/PROD-STATE.md) echo 150 ;;
    .claude/memory/*|backend/.claude/memory/*|frontend/.claude/memory/*) echo 150 ;;
    docs/superpowers/*|.claude/audits/*) echo "-" ;;
    docs/*) echo 500 ;;
    *) echo "-" ;;
  esac
}

printf '%7s %7s %5s %8s  %s\n' LINES BUDGET OVER MARKERS PATH
managed | while read -r f; do
  lines=$(wc -l < "$f")
  b=$(budget "$f")
  over=""
  [ "$b" != "-" ] && [ "$lines" -gt "$b" ] && over="OVER"
  markers=$(grep -c -E '\b(FIXED|RESOLVED|SUPERSEDED|CORRECTED|SHIPPED|WONT-DO)\b' "$f" || true)
  printf '%7s %7s %5s %8s  %s\n' "$lines" "$b" "$over" "$markers" "$f"
done
managed | xargs wc -l | tail -1
