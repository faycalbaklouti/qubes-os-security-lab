#!/bin/bash
D=/root/completion-20261212/EXP-U40
tpl="$1"
L=$D/pipeline-$tpl.log
exec >> "$L" 2>&1
echo "== $tpl pipeline start $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
until qvm-check -q "$tpl" 2>/dev/null; do sleep 20; done
while pgrep -f "run-inv.sh $tpl " >/dev/null; do sleep 10; done
echo "== $tpl present $(date -u +%FT%TZ)"; qvm-prefs "$tpl" qrexec_timeout 900

ensure_up() {
  for attempt in 1 2 3; do
    qvm-start --skip-if-running "$tpl"
    for _ in $(seq 1 90); do
      if qvm-run --no-gui -p -u root "$tpl" true >/dev/null 2>&1; then
        echo "== $tpl up (attempt $attempt) $(date -u +%FT%TZ)"
        return 0
      fi
      sleep 10
    done
    echo "== $tpl not answering, killing (attempt $attempt) $(date -u +%FT%TZ)"
    qvm-kill "$tpl"; sleep 5
  done
  return 1
}

if [ ! -s "$D/inv/fresh/$tpl.tgz.b64" ]; then
  ensure_up || { echo "== $tpl FAILED to start for fresh inventory"; exit 1; }
  "$D/run-inv.sh" "$tpl" fresh
fi
if [ -e "$D/skip-update-$tpl" ]; then
  echo "== $tpl update skipped (fresh inventory only) $(date -u +%FT%TZ)"
  touch "$D/done-$tpl"
  exit 0
fi
echo "== $tpl update start $(date -u +%FT%TZ)"
ensure_up || { echo "== $tpl FAILED to start for update"; exit 1; }
if qvm-run --no-gui -p -u root "$tpl" 'command -v apt-get' >/dev/null 2>&1; then
  qvm-run --no-gui -p -u root "$tpl" 'zcat -f /var/log/apt/history.log* 2>/dev/null | grep -c "^Start-Date" ; sed -i -E "s/^#[[:space:]]*(deb .*securitytesting.*)/\1/" /etc/apt/sources.list.d/qubes-r4.list; grep -n "^deb .*securitytesting" /etc/apt/sources.list.d/qubes-r4.list; apt-get -q update 2>&1 | tail -5; DEBIAN_FRONTEND=noninteractive apt-get -q -y -o Dpkg::Options::=--force-confold dist-upgrade 2>&1 | tail -15; echo "apt_rc=$?"'
else
  qvm-run --no-gui -p -u root "$tpl" 'dnf -y -q --refresh --enablerepo=qubes-vm-r4.3-security-testing upgrade 2>&1 | tail -15; echo "dnf_rc=${PIPESTATUS[0]}"'
fi
qvm-shutdown --wait --timeout 300 "$tpl"
echo "== $tpl update end $(date -u +%FT%TZ)"
ensure_up || { echo "== $tpl FAILED to start for updated inventory"; exit 1; }
"$D/run-inv.sh" "$tpl" updated
echo "== $tpl pipeline done $(date -u +%FT%TZ)"
touch "$D/done-$tpl"
