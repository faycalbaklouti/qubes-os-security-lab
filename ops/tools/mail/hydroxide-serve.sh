#!/bin/bash
set -u
H=/home/user/.local/bin/hydroxide
WANT="$H -imap-host 127.0.0.1 -imap-port 1143 imap"
OLD=$(pgrep -fx "$WANT" || true)
if [ -n "$OLD" ] && [ "$(printf '%s\n' "$OLD" | wc -l)" = 1 ]; then
  PARENT=$(ps -o ppid= -p "$OLD" | tr -d ' ')
  if ps -o args= -p "$PARENT" | grep -q 'watch_mail.py'; then
    kill -TERM "$OLD"
    for i in $(seq 1 60); do kill -0 "$OLD" 2>/dev/null || break; sleep 0.05; done
    echo "replaced watcher hydroxide $OLD (parent $PARENT)"
  else
    echo "IMAP hydroxide $OLD has an unexpected parent $PARENT; not touching it"
    exit 3
  fi
fi
exec "$H" -imap-host 127.0.0.1 -imap-port 1143 -smtp-host 127.0.0.1 -smtp-port 1025 -disable-carddav serve
