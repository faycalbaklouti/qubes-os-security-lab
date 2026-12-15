#!/bin/bash
set -u
cd /tmp/opencode/GX-misc-send
exec 8>/tmp/opencode/completion-20261212/.mail.lock
flock 8
M=/home/user/perf2/mail
SERVE_PID=
cleanup() {
  if [ -n "$SERVE_PID" ]; then bash "$M/hydroxide-restore.sh" "$SERVE_PID"; fi
}
trap cleanup EXIT
setsid bash "$M/hydroxide-serve.sh" > serve.log 2>&1 &
SERVE_PID=$!
for i in $(seq 1 120); do ss -ltn | grep -q '127.0.0.1:1025 ' && break; sleep 0.5; done
ss -ltn | grep -q '127.0.0.1:1025 ' || { echo "SMTP not up"; cat serve.log; exit 1; }
sleep 2
python3 "$M/hsend.py" --to "Juergen Gross <jgross@suse.com>" --to "Stefano Stabellini <sstabellini@kernel.org>" \
  --cc "Oleksandr Tyshchenko <oleksandr_tyshchenko@epam.com>" --cc xen-devel@lists.xenproject.org \
  --cc linux-kernel@vger.kernel.org --out-dir sent-gnt 0001-xen-gnt*.patch
python3 "$M/hsend.py" --to "Juergen Gross <jgross@suse.com>" --to "Thomas Gleixner <tglx@kernel.org>" \
  --to "Ingo Molnar <mingo@redhat.com>" --to "Borislav Petkov <bp@alien8.de>" \
  --to "Dave Hansen <dave.hansen@linux.intel.com>" --to x86@kernel.org \
  --cc "Boris Ostrovsky <boris.ostrovsky@oracle.com>" --cc '"H. Peter Anvin" <hpa@zytor.com>' \
  --cc xen-devel@lists.xenproject.org --cc linux-kernel@vger.kernel.org --out-dir sent-x86 0001-x86*.patch
sleep 15
python3 - <<'PY'
import imaplib, glob, email
pw = open('/home/user/.config/hydroxide/bridge.pass').read().strip()
ids = [email.message_from_bytes(open(f,'rb').read())['Message-ID'] for f in sorted(glob.glob('sent-*/sent-0.eml'))]
m = imaplib.IMAP4('127.0.0.1', 1143); m.login('uugzozefng@proton.me', pw)
m.select('Sent', readonly=True)
for mid in ids:
    typ, d = m.search(None, 'HEADER', 'Message-ID', mid.strip('<>'))
    print('SENT_FOLDER', mid, 'found' if d and d[0].split() else 'NOT_FOUND')
m.logout()
PY
