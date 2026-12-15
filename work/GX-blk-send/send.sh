#!/bin/bash
set -u
cd /tmp/opencode/gxbs/final
M=/home/user/perf2/mail
exec 8>/tmp/opencode/completion-20261212/.mail.lock
flock 8
SERVE=""
restore() {
  if [ -n "$SERVE" ]; then bash $M/hydroxide-restore.sh "$SERVE"; fi
}
trap restore EXIT
bash $M/hydroxide-serve.sh > /tmp/opencode/gxbs/serve.log 2>&1 &
SERVE=$!
for i in $(seq 1 60); do ss -ltn | grep -q '127.0.0.1:1025 ' && break; sleep 1; done
ss -ltn | grep -q '127.0.0.1:1025 ' || { echo "SMTP not up"; cat /tmp/opencode/gxbs/serve.log; exit 1; }
SERVE=$(pgrep -f '^/home/user/.local/bin/hydroxide .* serve$' | head -1)
echo "serve pid $SERVE"
python3 $M/hsend.py --out-dir /tmp/opencode/gxbs/sent-front \
  --to 'Juergen Gross <jgross@suse.com>' --to 'Stefano Stabellini <sstabellini@kernel.org>' \
  --to 'Roger Pau Monné <roger@xenproject.org>' --to 'Jens Axboe <axboe@kernel.dk>' \
  --cc 'Oleksandr Tyshchenko <oleksandr_tyshchenko@epam.com>' --cc 'Jan Beulich <jbeulich@suse.com>' \
  --cc xen-devel@lists.xenproject.org --cc linux-block@vger.kernel.org \
  xen-blkfront/0000-cover-letter.patch xen-blkfront/0001-*.patch xen-blkfront/0002-*.patch || exit 2
python3 $M/hsend.py --out-dir /tmp/opencode/gxbs/sent-back \
  --to 'Roger Pau Monné <roger@xenproject.org>' --to 'Jens Axboe <axboe@kernel.dk>' \
  --cc 'Juergen Gross <jgross@suse.com>' --cc xen-devel@lists.xenproject.org --cc linux-block@vger.kernel.org \
  xen-blkback/0001-*.patch || exit 3
echo SEND_DONE
