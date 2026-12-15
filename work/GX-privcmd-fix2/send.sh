#!/bin/bash
set -u
cd /tmp/opencode/completion-20261212/GX-privcmd-fix2
exec 8>/tmp/opencode/completion-20261212/.mail.lock
flock -w 1800 8 || { echo "LOCK_TIMEOUT"; exit 2; }
echo "lock acquired $(date -u +%T)"
bash /home/user/perf2/mail/hydroxide-serve.sh > serve.log 2>&1 &
SERVE=$!
cleanup() {
  sleep 1
  PID=$(pgrep -f '^/home/user/.local/bin/hydroxide .* serve$' | head -n 1)
  bash /home/user/perf2/mail/hydroxide-restore.sh "${PID:-$SERVE}"
}
trap cleanup EXIT
for i in $(seq 1 60); do ss -ltn | grep -q '127.0.0.1:1025 ' && break; sleep 1; done
ss -ltn | grep -q '127.0.0.1:1025 ' || { echo "SMTP_NOT_UP"; cat serve.log; exit 3; }
python3 /home/user/perf2/mail/hsend.py \
  --to "Juergen Gross <jgross@suse.com>" --to "Stefano Stabellini <sstabellini@kernel.org>" \
  --cc "Oleksandr Tyshchenko <oleksandr_tyshchenko@epam.com>" --cc "Jan Beulich <jbeulich@suse.com>" \
  --cc security@xenproject.org --cc xen-devel@lists.xenproject.org --cc linux-kernel@vger.kernel.org \
  --out-dir sent send-mmap-resource.patch
echo "hsend exit $?"
