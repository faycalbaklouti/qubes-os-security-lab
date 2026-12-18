#!/bin/bash
# Swap the mail watcher's IMAP-only hydroxide for "hydroxide serve" (IMAP and SMTP on the same ports), so hsend.py can
# send. Run it as a background session and end that session after the sends; watch_mail.py then starts its own
# IMAP-only bridge again once port 1143 is free.
set -u
BIN=/home/user/.local/bin/hydroxide
old=$(pgrep -f -x "$BIN -imap-host 127.0.0.1 -imap-port 1143 imap" || true)
if [ -n "$old" ]; then
  echo "replaced watcher hydroxide $old (parent $(ps -o ppid= -p "$old" | tr -d ' '))"
  kill $old
fi
for _ in $(seq 50); do
  (exec 3<>/dev/tcp/127.0.0.1/1143) 2>/dev/null || break
  sleep 0.1
done
exec "$BIN" -imap-host 127.0.0.1 -imap-port 1143 -smtp-host 127.0.0.1 -smtp-port 1025 serve
