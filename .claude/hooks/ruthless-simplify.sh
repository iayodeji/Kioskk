#!/usr/bin/env bash
# Runs the ruthless-simplify skill once at the end of any Claude Code session that changed code.
#   start: remember the commit and working tree the session began with.
#   stop:  if either changed, block the stop once and ask Claude to run the skill.
set -u
id=$(sed -n 's/.*"session_id" *: *"\([^"]*\)".*/\1/p')
state="${TMPDIR:-/tmp}/ruthless-simplify-${id:-unknown}"

case "${1:-}" in
  start)
    [ -e "$state.head" ] && exit 0
    git rev-parse HEAD > "$state.head" 2>/dev/null
    git status --porcelain > "$state.tree" 2>/dev/null
    ;;
  stop)
    [ -e "$state.done" ] && exit 0
    base=$(cat "$state.head" 2>/dev/null)
    [ "$(git rev-parse HEAD 2>/dev/null)" = "$base" ] &&
      git status --porcelain 2>/dev/null | cmp -s - "$state.tree" && exit 0
    touch "$state.done"
    printf '{"decision":"block","reason":"End of session: run the ruthless-simplify skill on the code this session changed (git diff %s). Then re-run the build and tests, commit and push as usual. If nothing is worth cutting, say so in one line and stop."}\n' "${base:-origin/HEAD}"
    ;;
esac
