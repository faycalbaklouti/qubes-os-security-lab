#!/bin/bash
# ev.sh <xdotool args...>: xdotool in the user session, each event logged with a UTC timestamp
echo "$(date -u +%FT%T.%3NZ) xdotool $*" >> /root/completion-20261212/IF3/events.log
/root/completion-20261212/IF3/u.sh xdotool "$@"
