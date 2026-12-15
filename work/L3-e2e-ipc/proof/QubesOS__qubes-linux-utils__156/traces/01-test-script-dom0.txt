#!/bin/bash
# PR QubesOS/qubes-linux-utils#156: qrexec-lib file copy (slicing-by-4 CRC-32, 64 KiB chunks).
set -u
L=/root/e2e/L3/log156; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
grep Filecopy /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-fs e2e-l3-fp e2e-l3-fs2 e2e-l3-fp2; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
# fs/fs2: stock qubes-utils 4.3.19; fp/fp2: PR build (v4.3.19 + the 2 PR commits)
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 e2e-l3-fs
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 e2e-l3-fs2
qvm-create -q -C AppVM -t e2e-l3-t156 -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 e2e-l3-fp
qvm-create -q -C AppVM -t e2e-l3-t156 -l red --prop netvm= --prop memory=1000 --prop maxmem=1000 --prop vcpus=2 e2e-l3-fp2
for v in e2e-l3-fs e2e-l3-fs2 e2e-l3-fp e2e-l3-fp2; do
  qvm-tags $v add e2e-l3; qvm-volume resize $v:private 4GiB; qvm-start -q $v
  echo "$v: $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-utils-libs; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2 | cut -c1-16')"
done
for v in e2e-l3-fs e2e-l3-fp; do
  qvm-run -q --pass-io $v 'head -c 536870912 /dev/urandom > ~/big.bin; sha256sum ~/big.bin; mkdir -p ~/tree; for d in 1 2 3 4; do mkdir -p ~/tree/d$d/sub; for f in $(seq 50); do head -c $((f*997)) /dev/urandom > ~/tree/d$d/f$f; done; ln -sf f1 ~/tree/d$d/link; head -c 70000 /dev/urandom > ~/tree/d$d/sub/x; done; (cd ~/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum)' | sed "s/^/$v source: /"
done
busy() { qvm-run -q --pass-io $1 "awk '/^cpu /{print \$2+\$3+\$4+\$7+\$8}' /proc/stat"; }
echo "== 512 MiB copy, 3 runs per pair (qube CPU = user+nice+system+irq+softirq jiffies/100 over the copy, whole qube)"
for pair in "e2e-l3-fs e2e-l3-fs2" "e2e-l3-fp e2e-l3-fp2" "e2e-l3-fs e2e-l3-fp2" "e2e-l3-fp e2e-l3-fs2"; do
  set -- $pair; src=$1 dst=$2
  for r in 1 2 3; do
    qvm-run -q --pass-io $dst 'rm -rf ~/QubesIncoming'
    a0=$(busy $src); b0=$(busy $dst); s=$(date +%s.%N)
    qvm-run -q --pass-io $src "qvm-copy-to-vm $dst ~/big.bin" ; rc=$?
    e=$(date +%s.%N); a1=$(busy $src); b1=$(busy $dst)
    sum=$(qvm-run -q --pass-io $dst "sha256sum ~/QubesIncoming/$src/big.bin | cut -c1-16")
    echo "$src -> $dst run $r: exit=$rc wall=$(awk -v a=$s -v b=$e 'BEGIN{printf "%.2f", b-a}') s sender_cpu=$(awk -v a=$a0 -v b=$a1 'BEGIN{printf "%.2f",(b-a)/100}') s receiver_cpu=$(awk -v a=$b0 -v b=$b1 'BEGIN{printf "%.2f",(b-a)/100}') s sha256=$sum"
  done
done
echo "== regression: directory tree copy, qvm-move, interrupted copy"
for pair in "e2e-l3-fs e2e-l3-fp2" "e2e-l3-fp e2e-l3-fs2" "e2e-l3-fp e2e-l3-fp2"; do
  set -- $pair; src=$1 dst=$2
  qvm-run -q --pass-io $dst 'rm -rf ~/QubesIncoming'
  qvm-run -q --pass-io $src "qvm-copy-to-vm $dst ~/tree"; rc=$?
  echo "$src -> $dst tree: exit=$rc digest=$(qvm-run -q --pass-io $dst "cd ~/QubesIncoming/$src/tree && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum | cut -c1-16") symlink=$(qvm-run -q --pass-io $dst "readlink ~/QubesIncoming/$src/tree/d1/link")"
  qvm-run -q --pass-io $src 'head -c 1000000 /dev/urandom > ~/mv.bin; sha256sum ~/mv.bin | cut -c1-16'
  qvm-run -q --pass-io $src "qvm-move-to-vm $dst ~/mv.bin; echo move-exit=\$? source-still-exists=\$(test -e ~/mv.bin && echo yes || echo no)"
  qvm-run -q --pass-io $dst "sha256sum ~/QubesIncoming/$src/mv.bin | cut -c1-16"
  qvm-run -q --pass-io $src "qvm-copy-to-vm $dst ~/big.bin & sleep 1.5; pkill -9 -f qfile-agent; wait; echo interrupted-copy-exit=\$?" 2>&1 | tail -2
  qvm-run -q --pass-io $dst "ls -la ~/QubesIncoming/$src/ 2>&1 | grep big; journalctl -q --since -1min | grep -iE 'qfile|unpack|filecopy' | tail -2"
done
for v in e2e-l3-fs e2e-l3-fs2 e2e-l3-fp e2e-l3-fp2; do qvm-shutdown -q --wait $v; done
echo "== done $(date -u +%FT%TZ)"
