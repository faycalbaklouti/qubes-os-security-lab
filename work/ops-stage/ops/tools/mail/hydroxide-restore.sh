set -u
MINE=${1:?pid of the hydroxide serve this session started}
if ! ps -o args= -p "$MINE" 2>/dev/null | grep -q '^/home/user/.local/bin/hydroxide .* serve$'; then
  echo "NO_SERVE_RUNNING $MINE"
  exit 0
fi
idle=0
for i in $(seq 1 600); do
  if ss -tn state established 2>/dev/null | grep -qE '127\.0\.0\.1:(1143|1025)\s'; then
    idle=0
  else
    idle=$((idle + 1))
    [ "$idle" -ge 3 ] && break
  fi
  sleep 0.2
done
kill -TERM "$MINE" 2>/dev/null
for i in $(seq 1 50); do kill -0 "$MINE" 2>/dev/null || break; sleep 0.1; done
if kill -0 "$MINE" 2>/dev/null; then echo "MINE_STILL_RUNNING $MINE"; exit 1; fi
echo "STOPPED_MINE $MINE"
for i in $(seq 1 180); do
  P=$(ss -ltnp 2>/dev/null | grep '127.0.0.1:1143 ' | grep -o 'pid=[0-9]*' | head -n 1 | cut -d= -f2)
  if [ -n "$P" ]; then
    PARENT=$(ps -o ppid= -p "$P" | tr -d ' ')
    if ps -o args= -p "$PARENT" | grep -q watch_mail.py; then
      echo "RESTORED hydroxide pid $P under watcher $PARENT: $(ps -o args= -p "$P")"
      if ss -ltn | grep -q '127.0.0.1:1025 '; then echo "SMTP_1025_STILL_OPEN"; else echo "SMTP_1025_CLOSED"; fi
      exit 0
    fi
  fi
  sleep 1
done
echo "NOT_RESTORED_YET"
