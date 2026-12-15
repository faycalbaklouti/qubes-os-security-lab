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
  --to 'Juergen Gross <jgross@suse.com>' --to 'Stefano Stabellini <sstabellini@kernel.org>' \
  --to 'Andrew Lunn <andrew+netdev@lunn.ch>' --to 'David S. Miller <davem@davemloft.net>' \
  --to 'Eric Dumazet <edumazet@kernel.org>' --to 'Jakub Kicinski <kuba@kernel.org>' \
  --to 'Paolo Abeni <pabeni@redhat.com>' \
  --cc security@xenproject.org --cc 'Oleksandr Tyshchenko <oleksandr_tyshchenko@epam.com>' \
  --cc 'Jan Beulich <jbeulich@suse.com>' --cc xen-devel@lists.xenproject.org --cc netdev@vger.kernel.org \
  xen-netfront/0001-*.patch || exit 2
python3 $M/hsend.py --out-dir /tmp/opencode/gxns/sent-netback \
  --to 'Wei Liu <wei.liu@kernel.org>' --to 'Paul Durrant <paul@xen.org>' \
  --to 'Andrew Lunn <andrew+netdev@lunn.ch>' --to 'David S. Miller <davem@davemloft.net>' \
  --to 'Eric Dumazet <edumazet@kernel.org>' --to 'Jakub Kicinski <kuba@kernel.org>' \
  --to 'Paolo Abeni <pabeni@redhat.com>' \
  --cc security@xenproject.org --cc 'Juergen Gross <jgross@suse.com>' \
  --cc xen-devel@lists.xenproject.org --cc netdev@vger.kernel.org \
  xen-netback/0001-*.patch || exit 3
echo SEND_DONE
