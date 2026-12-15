#!/bin/bash
set -u
# Retry kit for EXP-U11-ver-xenvif-gso-rx-rfc. Run on the dispVM (hydroxide is local), ONE attempt only.
# Usage: scp aws:/srv/qubes-lab/runs/completion-20261212/JQ11-U11/send-xenvif.patch DIR/ ; bash send.sh DIR
# On 554 do not loop; restore runs from the EXIT trap. On success: log_action.sh + append to sent-ids.txt.
D=${1:-/tmp/opencode/JQ11-U11-retry}; mkdir -p "$D"; cd "$D" || exit 1; test -f send-xenvif.patch || { echo "copy send-xenvif.patch into $D first"; exit 1; }
M=/home/user/perf2/mail
exec 8>/tmp/opencode/completion-20261212/.mail.lock
flock -w 900 8 || { echo LOCK_TIMEOUT; exit 2; }
setsid "$M/hydroxide-serve.sh" > serve.log 2>&1 &
SP=$!
cleanup() {
  sleep 1
  PID=$(pgrep -f '/home/user/.local/bin/hydroxide .* serve$' | head -n1)
  "$M/hydroxide-restore.sh" "${PID:-$SP}"
}
trap cleanup EXIT
for i in $(seq 1 120); do ss -ltn | grep -q '127.0.0.1:1025 ' && break; sleep 0.5; done
ss -ltn | grep -q '127.0.0.1:1025 ' || { echo NO_SMTP; cat serve.log; exit 3; }
python3 "$M/hsend.py" --to win-pv-devel@lists.xenproject.org \
  --cc 'Owen Smith <owen.smith@citrix.com>' \
  --cc 'Tu Dinh <ngoc-tu.dinh@vates.tech>' \
  --cc 'Césaire Mounah <cesaire.mounah@vates.tech>' \
  --out-dir sent send-xenvif.patch
RC=$?
echo "hsend rc=$RC"
sleep 8
python3 - <<'PY'
import imaplib, email
pw = open('/home/user/.config/hydroxide/bridge.pass').read().strip()
mid = open('sent/sent-0.eml','rb').read()
msg = email.message_from_bytes(mid)
want = msg['Message-ID']
for attempt in range(6):
    try:
        c = imaplib.IMAP4('127.0.0.1', 1143); c.login('uugzozefng@proton.me', pw)
        c.select('Sent', readonly=True)
        typ, data = c.search(None, 'HEADER', 'Message-ID', want.strip('<>'))
        print('SENT_SEARCH', want, data)
        c.logout()
        if data and data[0]: break
    except Exception as e:
        print('imap err', e)
    import time; time.sleep(5)
PY
exit $RC
