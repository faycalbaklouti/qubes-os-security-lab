#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: end-to-end file copy test of the qubes-linux-utils#156 revision, throwaway qubes only.
set -u
D=/root/e2e/luw2
exec >> "$D/run.log" 2>&1
q() { echo "e2e-luw2-$1"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run) xen $(xl info | awk '/xen_version/{print $3}') dom0 kernel $(uname -r)"
rpm -q qubes-utils-libs qubes-core-dom0-linux qubes-core-admin-client zlib-ng-compat
cat /etc/qubes/policy.d/30-e2e-luw2.policy
sha256sum "$D"/rpms/*.rpm

mk_tpl() {
    local t=$1 rpm=$2
    qvm-check -q "$t" 2>/dev/null && qvm-remove -f "$t"
    qvm-clone -q fedora-44-xfce "$t" && qvm-tags "$t" add e2e-luw2
    qvm-start -q "$t"
    qvm-run -q -u root --pass-io "$t" "cat > /root/$(basename "$rpm")" < "$rpm"
    qvm-run -q -u root --pass-io "$t" "rpm -Uvh /root/$(basename "$rpm") 2>&1 | tail -1; rpm -q qubes-utils-libs; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2; ldd /usr/lib64/libqubes-rpc-filecopy.so.2 | grep -E 'libz|pure'" | sed "s/^/$t: /"
    qvm-shutdown -q --wait "$t"
}
mk_app() {
    local v=$1 t=$2
    qvm-check -q "$v" 2>/dev/null && qvm-remove -f "$v"
    qvm-create -q -C AppVM -t "$t" -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 "$v"
    qvm-tags "$v" add e2e-luw2
    qvm-volume resize "$v:private" 4GiB
}
echo "== template clones with one locally built qubes-utils-libs each"
mk_tpl "$(q t-crc)" "$D"/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2crc.x86_64.rpm
mk_tpl "$(q t-both)" "$D"/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64.rpm
mk_tpl "$(q t-rev)" "$D"/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2rev.x86_64.rpm
for p in "c1 t-crc" "c2 t-crc" "b1 t-both" "b2 t-both" "r1 t-rev" "r2 t-rev"; do set -- $p; mk_app "$(q "$1")" "$(q "$2")"; done
echo "free_memory before start: $(xl info | awk '/free_memory/{print $3}') MB"
for v in s1 s2 c1 c2 b1 b2 r1 r2; do
    qvm-start -q "$(q $v)"
    echo "$(q $v): template $(qvm-prefs "$(q $v)" template) $(qvm-run -q -u root --pass-io "$(q $v)" 'rpm -q qubes-utils-libs; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2 | cut -c1-16' | tr '\n' ' ')"
done
echo "== other domains running on the host during the test"
xl list | awk 'NR>1{print $1, $4" vcpus"}' | grep -v '^e2e-luw2'
for v in s1 c1 b1 r1; do
    qvm-run -q --pass-io "$(q $v)" 'head -c 536870912 /dev/urandom > ~/big.bin; sha256sum ~/big.bin | cut -d" " -f1' > "$D/sum-$v"
done
for v in s1 b1; do
    qvm-run -q --pass-io "$(q $v)" 'rm -rf ~/tree; for d in 1 2 3 4; do mkdir -p ~/tree/d$d/sub; for f in $(seq 50); do head -c $((f*997)) /dev/urandom > ~/tree/d$d/f$f; done; ln -sf f1 ~/tree/d$d/link; head -c 70000 /dev/urandom > ~/tree/d$d/sub/x; done; : > ~/tree/d1/empty; head -c 65536 /dev/urandom > ~/tree/d2/x64k; head -c 65537 /dev/urandom > ~/tree/d2/x64k1; cd ~/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum | cut -c1-16' > "$D/tree-$v"
done

busy() { qvm-run -q --pass-io "$(q "$1")" "awk '/^cpu /{print \$2+\$3+\$4+\$7+\$8}' /proc/stat"; }
copy() {
    local tag=$1 src=$2 dst=$3 r=$4 rc a0 b0 a1 b1 s e got
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming'
    a0=$(busy "$src"); b0=$(busy "$dst"); s=$(date +%s.%N)
    qvm-run -q --pass-io "$(q "$src")" "qvm-copy-to-vm $(q "$dst") ~/big.bin"; rc=$?
    e=$(date +%s.%N); a1=$(busy "$src"); b1=$(busy "$dst")
    got=$(qvm-run -q --pass-io "$(q "$dst")" "sha256sum ~/QubesIncoming/$(q "$src")/big.bin | cut -d' ' -f1")
    echo "$tag round $r $src->$dst: exit=$rc wall=$(awk -v a="$s" -v b="$e" 'BEGIN{printf "%.2f", b-a}') s sender_cpu=$(awk -v a="$a0" -v b="$a1" 'BEGIN{printf "%.2f",(b-a)/100}') s receiver_cpu=$(awk -v a="$b0" -v b="$b1" 'BEGIN{printf "%.2f",(b-a)/100}') s sha256=$([ "$got" = "$(cat "$D/sum-$src")" ] && echo match || echo MISMATCH)"
}
echo "== 512 MiB copy, 5 interleaved rounds (qube CPU = user+nice+system+irq+softirq jiffies/100 over the copy, whole qube)"
pairs=("stock s1 s2" "crc-only c1 c2" "both b1 b2" "reverted r1 r2" "stock->both s1 b2" "both->stock b1 s2")
for r in 1 2 3 4 5; do
    for i in 0 1 2 3 4 5; do
        p=${pairs[$(( (i + r) % 6 ))]}; set -- $p; copy "$1" "$2" "$3" "$r"
    done
done

echo "== regression: directory tree with symlink, empty and 64 KiB boundary files, qvm-move, interrupted copy"
for p in "b1 b2" "s1 b2" "b1 s2"; do
    set -- $p; src=$1 dst=$2
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming'
    qvm-run -q --pass-io "$(q "$src")" "qvm-copy-to-vm $(q "$dst") ~/tree"; rc=$?
    got=$(qvm-run -q --pass-io "$(q "$dst")" "cd ~/QubesIncoming/$(q "$src")/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum | cut -c1-16")
    echo "$src->$dst tree: exit=$rc digest=$([ "$got" = "$(cat "$D/tree-$src")" ] && echo match || echo MISMATCH) symlink=$(qvm-run -q --pass-io "$(q "$dst")" "readlink ~/QubesIncoming/$(q "$src")/tree/d1/link") empty=$(qvm-run -q --pass-io "$(q "$dst")" "stat -c %s ~/QubesIncoming/$(q "$src")/tree/d1/empty") x64k1=$(qvm-run -q --pass-io "$(q "$dst")" "stat -c %s ~/QubesIncoming/$(q "$src")/tree/d2/x64k1")"
    want=$(qvm-run -q --pass-io "$(q "$src")" 'head -c 1000000 /dev/urandom > ~/mv.bin; sha256sum ~/mv.bin | cut -c1-16')
    qvm-run -q --pass-io "$(q "$src")" "qvm-move-to-vm $(q "$dst") ~/mv.bin; echo '$src->$dst move:' exit=\$? source-still-exists=\$(test -e ~/mv.bin && echo yes || echo no)"
    echo "$src->$dst move: received $([ "$(qvm-run -q --pass-io "$(q "$dst")" "sha256sum ~/QubesIncoming/$(q "$src")/mv.bin | cut -c1-16")" = "$want" ] && echo match || echo MISMATCH)"
    qvm-run -q --pass-io "$(q "$src")" "qvm-copy-to-vm $(q "$dst") ~/big.bin & sleep 0.5; pkill -9 -f qfile-agent; wait; echo '$src->$dst interrupted:' exit=\$?" 2>&1 | grep interrupted
    echo "$src->$dst interrupted: left in receiver: $(qvm-run -q --pass-io "$(q "$dst")" "ls ~/QubesIncoming/$(q "$src")/ 2>/dev/null | grep -c big.bin")"
done

echo "== dom0 side: dom0 qvm-copy-to-vm and backup restore, with dom0's own library and with the patched fc41 library"
rm -rf "$D/lib"; mkdir -p "$D/lib"
(cd "$D/lib" && rpm2cpio "$D"/rpms/qubes-utils-libs-4.3.19-1.fc41.luw2both.x86_64.rpm | cpio -idm --quiet ./usr/lib64/libqubes-rpc-filecopy.so.2 && mv usr/lib64/libqubes-rpc-filecopy.so.2 . && rm -rf usr)
sha256sum "$D/lib/libqubes-rpc-filecopy.so.2" /usr/lib64/libqubes-rpc-filecopy.so.2
echo "loader without LD_LIBRARY_PATH: $(ldd /usr/lib/qubes/qfile-dom0-agent | grep filecopy)"
echo "loader with LD_LIBRARY_PATH:    $(LD_LIBRARY_PATH=$D/lib ldd /usr/lib/qubes/qfile-dom0-agent | grep -E 'filecopy|libz' | tr '\n' ' ')"
echo "unpacker with LD_LIBRARY_PATH:  $(LD_LIBRARY_PATH=$D/lib ldd /usr/libexec/qubes/qfile-dom0-unpacker | grep -E 'filecopy|libz' | tr '\n' ' ')"
head -c 67108864 /dev/urandom > "$D/d0.bin"; d0sum=$(sha256sum "$D/d0.bin" | cut -d' ' -f1)
d0copy() {
    local label=$1 dst=$2 rc got; shift 2
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming'
    env "$@" qvm-copy-to-vm "$(q "$dst")" "$D/d0.bin"; rc=$?
    got=$(qvm-run -q --pass-io "$(q "$dst")" "sha256sum ~/QubesIncoming/dom0/d0.bin | cut -d' ' -f1")
    echo "$label: exit=$rc sha256=$([ "$got" = "$d0sum" ] && echo match || echo MISMATCH)"
}
d0copy "dom0 (own library) -> both qube" b1
d0copy "dom0 (patched library) -> stock qube" s1 LD_LIBRARY_PATH="$D/lib"
d0copy "dom0 (patched library) -> both qube" b1 LD_LIBRARY_PATH="$D/lib"
qvm-check -q "$(q bk)" 2>/dev/null || { qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= "$(q bk)"; qvm-tags "$(q bk)" add e2e-luw2; }
printf 'luw2-test-passphrase\n' > "$D/pass"
for v in b1 s1; do
    qvm-run -q --pass-io "$(q $v)" 'rm -rf ~/bk; mkdir ~/bk'
    qvm-backup -y -p "$D/pass" -d "$(q $v)" /home/user/bk "$(q bk)" > "$D/backup-$v.log" 2>&1; echo "backup of $(q bk) into $v: exit=$? $(tail -1 "$D/backup-$v.log")"
done
restore() {
    local label=$1 v=$2 f rc; shift 2
    f=$(qvm-run -q --pass-io "$(q "$v")" 'ls ~/bk/' | head -1)
    env "$@" qvm-backup-restore --verify-only -d "$(q "$v")" -p "$D/pass" "/home/user/bk/$f" > "$D/restore.log" 2>&1; rc=$?
    echo "$label: exit=$rc"; sed 's/^/    /' "$D/restore.log" | tail -4
}
restore "restore --verify-only, tar2qfile in a both qube, dom0's own unpacker library" b1
restore "restore --verify-only, tar2qfile in a both qube, dom0 unpacker with the patched library" b1 LD_LIBRARY_PATH="$D/lib"
restore "restore --verify-only, tar2qfile in a stock qube, dom0 unpacker with the patched library" s1 LD_LIBRARY_PATH="$D/lib"

echo "== CRC-32 alone in the stock Fedora 44 qube (its zlib-ng-compat), CPU s/GiB, 1 GiB in 64 KiB pieces"
qvm-run -q --pass-io "$(q s1)" 'cat > ~/crcprobe; chmod +x ~/crcprobe' < "$D/crcprobe-fc44"
qvm-run -q --pass-io "$(q s1)" 'rpm -q zlib-ng-compat | head -1; ~/crcprobe 5'
for v in s1 s2 c1 c2 b1 b2 r1 r2; do qvm-shutdown -q --wait "$(q $v)"; done
echo "== done $(date -u +%FT%TZ)"
