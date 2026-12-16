#!/bin/bash
# run.sh <fedora|debian> <stock|fix|revert> <genuine|tampered>: run one install.sh variant, unchanged, as root in dom0.
# It runs in a private mount namespace: /usr/lib/qubes gets a placeholder qubes-windows-tools.iso (install.sh only
# checks that the file exists; QWT is not installed on this host and qubes have no internet), and /usr/bin is an
# overlay whose upper directory receives the file install.sh writes, so the shared host's dom0 stays unchanged.
F=$1; V=$2; M=$3; D=/root/e2e/install-sh-test
T=e2e-rv3w-${F:0:1}tpl; R=e2e-rv3w-${F:0:1}-$V-$M; N=$D/ns/$F-$V-$M; LOG=$D/logs/install-$F-$V-$M.log
rm -rf "$N"; mkdir -p "$N/bin-upper" "$N/bin-work" $D/logs
bash $D/prep-tpl.sh "$T" "$M" > $D/logs/prep-$F-$V-$M.log 2>&1 < /dev/null
{
echo "=== install.sh $V (sha256 $(sha256sum $D/install.$V | cut -c1-64)); default template $T ($F); clone URL served by the $M mirror; resources qube $R"
echo "=== $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "--- before: dom0 /usr/bin/qvm-create-windows-qube: $(ls /usr/bin/qvm-create-windows-qube 2>&1)"
echo "--- dom0# RESOURCES_QUBE=$R bash install.sh e2e-rv3w-net"
} > "$LOG"
E2E_DEFAULT_TEMPLATE=$T unshare --mount --propagation private bash -c '
  mount -t overlay overlay -o lowerdir='"$D"'/qwt:/usr/lib/qubes /usr/lib/qubes &&
  mount -t overlay overlay -o lowerdir=/usr/bin,upperdir='"$N"'/bin-upper,workdir='"$N"'/bin-work /usr/bin || exit 99
  cd /root && PATH='"$D"'/bin:$PATH RESOURCES_QUBE='"$R"' bash '"$D"'/install.'"$V"' e2e-rv3w-net
  echo "--- install.sh exit code: $?"' < /dev/null >> "$LOG" 2>&1
I=$N/bin-upper/qvm-create-windows-qube
{
if [ -f "$I" ]; then
  echo "--- after: install.sh wrote /usr/bin/qvm-create-windows-qube, sha256 $(sha256sum "$I" | cut -c1-64) (upstream file at 3da35c5: $(sha256sum $D/upstream-qvm-create-windows-qube | cut -c1-64)); first 2 lines:"
  head -2 "$I"
else
  echo "--- after: install.sh wrote no /usr/bin/qvm-create-windows-qube"
fi
echo "--- after: dom0 /usr/bin/qvm-create-windows-qube outside the run's namespace: $(ls /usr/bin/qvm-create-windows-qube 2>&1)"
echo "--- after: $R netvm: '$(qvm-prefs $R netvm 2>&1)'"
} >> "$LOG"
qvm-kill $R >/dev/null 2>&1 < /dev/null; qvm-remove -f $R >/dev/null 2>&1 < /dev/null
sed -i 's/\x1b\[[0-9;]*m//g' "$LOG"; cat "$LOG"
