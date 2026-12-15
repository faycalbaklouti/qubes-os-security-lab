#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: Debian (classic zlib) and Fedora (zlib-ng) copies for the qubes-linux-utils#156 revision, throwaway qubes only.
set -u
D=/root/e2e/luw2
exec >> "$D/run-deb.log" 2>&1
q() { echo "e2e-luw2-$1"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run) xen $(xl info | awk '/xen_version/{print $3}')"
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-linux-utils-w2 NOTE START: throwaway qubes e2e-luw2-* (clones of debian-13-xfce and fedora-44-xfce with test builds of the file copy library, and AppVMs of them, no netvm) for a qubes-linux-utils file copy test; no dom0 package or policy change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
sha256sum "$D"/pkgs/*

for t in td tf; do qvm-check -q "$(q $t)" 2>/dev/null && qvm-remove -f "$(q $t)"; done
qvm-clone -q debian-13-xfce "$(q td)" && qvm-tags "$(q td)" add e2e-luw2 && qvm-start -q "$(q td)"
qvm-run -q -u root --pass-io "$(q td)" 'cat > /root/f.deb' < "$D"/pkgs/libqubes-rpc-filecopy2_4.3.19+luw21_amd64.deb
qvm-run -q -u root --pass-io "$(q td)" 'dpkg-query -W libqubes-rpc-filecopy2 qubes-core-agent zlib1g; dpkg -i /root/f.deb 2>&1 | tail -1; dpkg-query -W libqubes-rpc-filecopy2; sha256sum /usr/lib/libqubes-rpc-filecopy.so.2; ldd /usr/lib/libqubes-rpc-filecopy.so.2 | grep -E "libz|pure"' | sed "s/^/$(q td): /"
qvm-shutdown -q --wait "$(q td)"
qvm-clone -q fedora-44-xfce "$(q tf)" && qvm-tags "$(q tf)" add e2e-luw2 && qvm-start -q "$(q tf)"
qvm-run -q -u root --pass-io "$(q tf)" 'cat > /root/f.rpm' < "$D"/pkgs/qubes-utils-libs-4.3.19-1.fc44.luw2both.x86_64.rpm
qvm-run -q -u root --pass-io "$(q tf)" 'rpm -q qubes-utils-libs zlib-ng-compat; rpm -Uvh /root/f.rpm 2>&1 | tail -1; rpm -q qubes-utils-libs; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2; ldd /usr/lib64/libqubes-rpc-filecopy.so.2 | grep -E "libz|pure"' | sed "s/^/$(q tf): /"
qvm-shutdown -q --wait "$(q tf)"
for p in "d1 td" "f1 tf" "fs fedora-44-xfce"; do
    set -- $p; v=$(q "$1"); t=$2; [ "$t" = td ] || [ "$t" = tf ] && t=$(q "$t")
    qvm-check -q "$v" 2>/dev/null && qvm-remove -f "$v"
    qvm-create -q -C AppVM -t "$t" -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 "$v"
    qvm-tags "$v" add e2e-luw2; qvm-volume resize "$v:private" 4GiB; qvm-start -q "$v"
    echo "$v: template $t"
done
for v in d1 f1 fs; do
    qvm-run -q --pass-io "$(q $v)" 'rm -rf ~/tree ~/QubesIncoming; head -c 67108864 /dev/urandom > ~/big.bin; for d in 1 2; do mkdir -p ~/tree/d$d/sub; for f in $(seq 30); do head -c $((f*997)) /dev/urandom > ~/tree/d$d/f$f; done; ln -sf f1 ~/tree/d$d/link; head -c 70000 /dev/urandom > ~/tree/d$d/sub/x; done; : > ~/tree/d1/empty; head -c 65537 /dev/urandom > ~/tree/d2/x64k1; sha256sum ~/big.bin | cut -d" " -f1; cd ~/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum | cut -c1-16' > "$D/sums-$v"
done

xfer() {
    local src=$1 dst=$2 what=$3 tmp rc
    tmp=$(mktemp -d); mkfifo "$tmp/r"
    qvm-run -q --pass-io "$(q "$dst")" 'rm -rf ~/QubesIncoming'
    qvm-run -q --no-gui --pass-io "$(q "$src")" "/usr/lib/qubes/qfile-agent -- /home/user/$what" < "$tmp/r" |
        qvm-run -q --no-gui --pass-io --service -- "$(q "$dst")" qubes.Filecopy > "$tmp/r"; rc=$?
    rm -rf "$tmp"; echo "$rc"
}
echo "== copies through the real qfile-agent and qubes.Filecopy service, joined in dom0 like dom0's qvm-copy-to-vm"
for p in "d1 f1" "f1 d1" "d1 fs" "fs d1"; do
    set -- $p; src=$1 dst=$2
    rc=$(xfer "$src" "$dst" big.bin)
    got=$(qvm-run -q --pass-io "$(q "$dst")" 'sha256sum ~/QubesIncoming/dom0/big.bin | cut -d" " -f1')
    echo "$src->$dst 64 MiB file: exit=$rc sha256=$([ "$got" = "$(sed -n 1p "$D/sums-$src")" ] && echo match || echo MISMATCH)"
    rc=$(xfer "$src" "$dst" tree)
    got=$(qvm-run -q --pass-io "$(q "$dst")" 'cd ~/QubesIncoming/dom0/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum | cut -c1-16')
    echo "$src->$dst tree: exit=$rc digest=$([ "$got" = "$(sed -n 2p "$D/sums-$src")" ] && echo match || echo MISMATCH) symlink=$(qvm-run -q --pass-io "$(q "$dst")" 'readlink ~/QubesIncoming/dom0/tree/d1/link')"
done
echo "== CRC-32 alone in the patched Debian 13 qube (its zlib1g), CPU s/GiB, 1 GiB in 64 KiB pieces"
qvm-run -q --pass-io "$(q d1)" 'cat > ~/crcprobe; chmod +x ~/crcprobe' < "$D/crcprobe-deb13"
qvm-run -q --pass-io "$(q d1)" 'dpkg-query -W zlib1g; ~/crcprobe 5'
for v in d1 f1 fs; do qvm-shutdown -q --wait "$(q $v)"; done
echo "== done $(date -u +%FT%TZ)"
