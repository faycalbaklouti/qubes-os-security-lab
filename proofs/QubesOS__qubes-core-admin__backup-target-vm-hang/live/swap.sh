#!/bin/bash
# run under: flock /root/e2e/LOCK bash swap.sh
D=/root/e2e/sec-track-a-9739
L=$D/logs/swap.log
exec > >(tee -a "$L") 2>&1
ts() { date -u +%FT%T.%3NZ; }
run() { echo "### $(ts) \$ $*"; "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
FIX=$D/qubes-core-dom0-4.3.53-1.fix9739.fc41.noarch.rpm
STOCK=$D/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
echo "===== LOCK acquired $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
run xl list
run sha256sum $FIX $STOCK
run rpm -q qubes-core-dom0
run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
echo "$(date -u +%FT%TZ) sec-track-a-9739 START qubes-core-dom0 4.3.53-1.fc41 -> 4.3.53-1.fix9739.fc41 (QubesOS/qubes-issues#9739 backup hang fix test; revert to stock signed 4.3.53-1.fc41)" >> /root/e2e/SWAP.log
run rpm -Uvh --oldpackage $FIX
run rpm -q qubes-core-dom0
run systemctl restart qubesd
run systemctl is-active qubesd
sleep 3
run qvm-ls --raw-data --fields NAME,STATE e2e-9739-dest e2e-9739-hang e2e-9739-ok
run python3 -c 'import qubes.backup,inspect; s=inspect.getsource(qubes.backup); print("patched" if "put_task = asyncio.ensure_future(to_send.put(QUEUE_ERROR))" in s else "STOCK")'

bash $D/scen.sh after

echo "===== REVERT $(ts)"
run rpm -Uvh --oldpackage $STOCK
run systemctl restart qubesd
run systemctl is-active qubesd
sleep 3
run rpm -q qubes-core-dom0
run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
run rpm -q --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SIGMD5} %{SIZE} %{RSAHEADER:pgpsig}\n" qubes-core-dom0
run python3 -c 'import qubes.backup,inspect; s=inspect.getsource(qubes.backup); print("patched" if "put_task = asyncio.ensure_future(to_send.put(QUEUE_ERROR))" in s else "STOCK")'
run qvm-ls --raw-data --fields NAME,STATE
echo "$(date -u +%FT%TZ) sec-track-a-9739 END qubes-core-dom0 reverted to $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ') (same pre-existing /var/run/qubes mode drift as before swap)" >> /root/e2e/SWAP.log
echo "===== releasing LOCK $(ts)"
