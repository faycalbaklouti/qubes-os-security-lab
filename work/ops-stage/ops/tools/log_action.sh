#!/bin/bash
# usage: log_action.sh "<one line describing a public action>"  (appends to ACTIONS.md under a lock)
exec 9>>/tmp/opencode/completion-20261212/.actions.lock
flock 9
# One entry per line: a folded mail header in the text once split an entry and the digest posted half of it (17 Dec).
printf -- '- %s %s\n' "$(date -u +'%Y-%m-%d %H:%M UTC')" "$(printf '%s' "$*" | tr '\r\n' '  ' | tr -s ' ')" >> /tmp/opencode/completion-20261212/ACTIONS.md
