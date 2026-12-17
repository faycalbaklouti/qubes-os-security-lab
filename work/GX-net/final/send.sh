#!/bin/bash
# For the judge worker only. Copy final/ to /tmp/opencode/gxns/final on the local qube first.
# Sends two separate single-patch threads. Do not run before 2026-12-12T21:00:00Z.
set -u
cd /tmp/opencode/gxns/final
M=/home/user/perf2/mail
exec 8>/tmp/opencode/completion-20261212/.mail.lock
flock 8
SERVE=""
restore() {
  if [ -n "$SERVE" ]; then bash $M/hydroxide-restore.sh "$SERVE"; fi
}
trap restore EXIT
bash $M/hydroxide-serve.sh > /tmp/opencode/gxns/serve.log 2>&1 &
SERVE=$!
for i in $(seq 1 60); do ss -ltn | grep -q '127.0.0.1:1025 ' && break; sleep 1; done
ss -ltn | grep -q '127.0.0.1:1025 ' || { echo "SMTP not up"; cat /tmp/opencode/gxns/serve.log; exit 1; }
SERVE=$(pgrep -f '^/home/user/.local/bin/hydroxide .* serve$' | head -1)
echo "serve pid $SERVE"
python3 $M/hsend.py --out-dir /tmp/opencode/gxns/sent-netfront \
  --to 'Juergen Gross <email>' --to 'Stefano Stabellini <email>' \
  --to 'Andrew Lunn <email>' --to 'David S. Miller <email>' \
  --to 'Eric Dumazet <email>' --to 'Jakub Kicinski <email>' \
  --to 'Paolo Abeni <email>' \
  --cc security@xenproject.org --cc 'Oleksandr Tyshchenko <email>' \
  --cc 'Jan Beulich <email>' --cc xen-devel@lists.xenproject.org --cc netdev@vger.kernel.org \
  xen-netfront/0001-*.patch || exit 2
python3 $M/hsend.py --out-dir /tmp/opencode/gxns/sent-netback \
  --to 'Wei Liu <email>' --to 'Paul Durrant <email>' \
  --to 'Andrew Lunn <email>' --to 'David S. Miller <email>' \
  --to 'Eric Dumazet <email>' --to 'Jakub Kicinski <email>' \
  --to 'Paolo Abeni <email>' \
  --cc security@xenproject.org --cc 'Juergen Gross <email>' \
  --cc xen-devel@lists.xenproject.org --cc netdev@vger.kernel.org \
  xen-netback/0001-*.patch || exit 3
echo SEND_DONE
