#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: follow-up runs for the qubes-linux-utils#156 revision (old sender CPU, interrupted copy), throwaway qubes only.
set -u
D=/root/e2e/luw2
exec >> "$D/run2.log" 2>&1
q() { echo "e2e-luw2-$1"; }
qwait() { local i; for i in $(seq 240); do qvm-check -q dom0 2>/dev/null && return 0; sleep 5; done; echo "qubesd did not answer for 20 minutes"; exit 1; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run)"
qwait
for v in s1 s2 c2 b1 b2; do qvm-start -q "$(q $v)" 2>/dev/null; done
echo "== other domains running on the host during the test"
xl list | awk 'NR>1{print $1, $4" vcpus"}' | grep -v '^e2e-luw2'
busy() { qvm-run -q --pass-io "$(q "$1")" "awk '/^cpu /{print \$2+\$3+\$4+\$7+\$8}' /proc/stat"; }
copy() {
    local n
    for n in 1 2 3; do
        qwait
        copy1 "$@" "$n" && return 0
    done
}
copy1() {
    local tag=$1 src=$2 dst=$3 r=$4 n=$5 rc a0 b0 a1 b1 s e got line
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming'
    a0=$(busy "$src"); b0=$(busy "$dst"); s=$(date +%s.%N)
    qvm-run -q --pass-io "$(q "$src")" "qvm-copy-to-vm $(q "$dst") ~/big.bin" 2>/dev/null; rc=$?
    e=$(date +%s.%N); a1=$(busy "$src"); b1=$(busy "$dst")
    got=$(qvm-run -q --pass-io "$(q "$dst")" "sha256sum ~/QubesIncoming/$(q "$src")/big.bin | cut -d' ' -f1")
    line="$tag round $r $src->$dst: exit=$rc wall=$(awk -v a="$s" -v b="$e" 'BEGIN{printf "%.2f", b-a}') s sender_cpu=$(awk -v a="$a0" -v b="$a1" 'BEGIN{printf "%.2f",(b-a)/100}') s receiver_cpu=$(awk -v a="$b0" -v b="$b1" 'BEGIN{printf "%.2f",(b-a)/100}') s sha256=$([ "$got" = "$(cat "$D/sum-$src")" ] && echo match || echo MISMATCH)"
    if [ "$rc" = 0 ] && [ -n "$a0" ] && [ -n "$a1" ] && [ -n "$b0" ] && [ -n "$b1" ] && qvm-check -q dom0 2>/dev/null; then
        echo "$line"; return 0
    fi
    echo "attempt $n discarded (qubesd or qvm-run failed during it): $line"; return 1
}
echo "== stock sender into a stock, a checksum-only and a both receiver, 512 MiB, 5 interleaved rounds"
pairs=("stock s1 s2" "stock->crc-only s1 c2" "stock->both s1 b2")
for r in 1 2 3 4 5; do
    for i in 0 1 2; do p=${pairs[$(( (i + r) % 3 ))]}; set -- $p; copy "$1" "$2" "$3" "$r"; done
done
echo "== interrupted copy of a 2 GiB file, sender killed after 0.5 s"
for p in "b1 b2" "s1 s2"; do
    set -- $p; src=$1 dst=$2
    qwait
    qvm-run -q --pass-io "$(q "$src")" 'test -s ~/huge.bin || head -c 2147483648 /dev/urandom > ~/huge.bin; ls -la ~/huge.bin'
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming; df -B1M --output=used ~ | tail -1' | sed "s/^/$dst used MiB before: /"
    qvm-run -q --pass-io "$(q "$src")" "qvm-copy-to-vm $(q "$dst") ~/huge.bin 2>/tmp/progress & sleep 0.5; pkill -9 -f qfile-agent; wait; echo 'exit of qvm-copy-to-vm:' \$?; grep -a sent /tmp/progress | tail -1" | sed "s/^/$src->$dst interrupted: /"
    sleep 2
    qvm-run -q --pass-io "$(q "$dst")" "ls -la ~/QubesIncoming/$(q "$src")/ 2>&1; df -B1M --output=used ~ | tail -1" | sed "s/^/$dst after: /"
    qvm-run -q --pass-io "$(q "$src")" 'rm -f ~/huge.bin'
done
for v in s1 s2 c2 b1 b2; do qvm-shutdown -q --wait "$(q $v)"; done
echo "== done $(date -u +%FT%TZ)"
