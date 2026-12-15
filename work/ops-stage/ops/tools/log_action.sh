#!/bin/bash
# usage: log_action.sh "<one line describing a public action>"  (appends to ACTIONS.md under a lock)
exec 9>>/tmp/opencode/completion-20261212/.actions.lock
flock 9
printf -- '- %s %s\n' "$(date -u +'%Y-%m-%d %H:%M UTC')" "$*" >> /tmp/opencode/completion-20261212/ACTIONS.md
