#!/bin/bash
# dom0: qube-side checks for one pair: vm_test.sh <patched|stock>
# 1. qvm-copy-to-vm of a 3 MiB file with checksums; 2. K1 with qrexec-client-vm as the client.
set -u
L=$1
case "$L" in
  patched) A=e2e-u21-a B=e2e-u21-b ;;
  stock) A=e2e-u21-sa B=e2e-u21-sb ;;
  *) echo "usage: $0 patched|stock" >&2; exit 2 ;;
esac
D=/root/completion-20261212/EXP-U21
LOG=$D/vm-$L.log
exec > >(tee "$LOG") 2>&1
echo "== qube-side test label=$L host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
qvm-start --skip-if-running "$A"; qvm-start --skip-if-running "$B"
for q in "$A" "$B"; do
  qvm-run -p -u root "$q" 'rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm; sha256sum /usr/lib64/libqrexec-utils.so.*'
done
qvm-run -p -u root "$A" 'cat > /usr/local/bin/u21-k1-client && chmod 755 /usr/local/bin/u21-k1-client' < "$D/u21-k1-client"
qvm-run -p -u root "$A" 'cat > /usr/local/bin/u21-k1-check && chmod 755 /usr/local/bin/u21-k1-check' < "$D/u21-k1-check"
qvm-run -p -u root "$B" 'printf "#!/bin/sh\nexec cat /dev/zero\n" > /etc/qubes-rpc/u21.Zero && chmod 755 /etc/qubes-rpc/u21.Zero'
echo "-- 1. qvm-copy-to-vm $A -> $B, 3 MiB"
qvm-run -p "$A" "head -c 3145728 /dev/urandom > /home/user/u21.bin; echo \"source sha256 \$(sha256sum < /home/user/u21.bin | cut -c1-64)\"; qvm-copy-to-vm $B /home/user/u21.bin; echo \"qvm-copy-to-vm exit status \$?\""
qvm-run -p "$B" "echo \"target sha256 \$(sha256sum < /home/user/QubesIncoming/$A/u21.bin | cut -c1-64)\""
echo "-- 2. K1 on the qube side: reader gone, then the target qube is killed"
qvm-run -p "$A" "u21-k1-client $B"
sleep 6
echo "killing $B at $(date -u +%T)"
qvm-kill "$B"
t0=$(date +%s)
for i in $(seq 1 60); do qvm-run -p "$A" "u21-k1-check $B" > /dev/null || break; sleep 1; done
t1=$(date +%s)
if qvm-run -p "$A" "u21-k1-check $B"; then
  echo "RESULT: qrexec-client-vm in $A STILL RUNNING $((t1 - t0)) s after $B was killed"
else
  echo "RESULT: qrexec-client-vm in $A exited $((t1 - t0)) s after $B was killed"
fi
echo "== end $(date -u +%FT%TZ)"
