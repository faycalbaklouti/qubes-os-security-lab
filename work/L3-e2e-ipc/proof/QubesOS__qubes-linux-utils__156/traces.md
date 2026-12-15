<details><summary>Test script (dom0)</summary>

```sh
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
```

</details>

<details><summary>Versions and test files</summary>

```
== 2026-12-12T10:04:09Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes.Filecopy * @tag:e2e-l3 @tag:e2e-l3 allow
e2e-l3-fs: qubes-utils-libs-4.3.19-1.fc44.x86_64
e9ed46ba02597baa
e2e-l3-fs2: qubes-utils-libs-4.3.19-1.fc44.x86_64
e9ed46ba02597baa
e2e-l3-fp: qubes-utils-libs-4.3.19-1.fc44.l3pr156.x86_64
ef41b52f7e762b8f
e2e-l3-fp2: qubes-utils-libs-4.3.19-1.fc44.l3pr156.x86_64
ef41b52f7e762b8f
e2e-l3-fs source: b4487f0e150008b8dd0d8da4ad15ec2583c34d961ccb6002e4fe3358347b5967  /home/user/big.bin
e2e-l3-fs source: 57658db75484f97a23ad74a8da457a5d00be3db61e303820d46ae42c5304a562  -
e2e-l3-fp source: 3065f4ae5f43f81b8ad790d2c8568588b39ba0340d821f9c006c079874d54400  /home/user/big.bin
e2e-l3-fp source: 9e047381ae9391018894a2d85fec5692e3749ad0c2881b058a67394fa8b99358  -
```

</details>

<details><summary>Before and after: 512 MiB copies (stock/stock, PR/PR, mixed)</summary>

```
== 512 MiB copy, 3 runs per pair (qube CPU = user+nice+system+irq+softirq jiffies/100 over the copy, whole qube)
e2e-l3-fs -> e2e-l3-fs2 run 1: exit=0 wall=2.70 s sender_cpu=1.83 s receiver_cpu=1.90 s sha256=b4487f0e150008b8
e2e-l3-fs -> e2e-l3-fs2 run 2: exit=0 wall=2.59 s sender_cpu=1.76 s receiver_cpu=1.76 s sha256=b4487f0e150008b8
e2e-l3-fs -> e2e-l3-fs2 run 3: exit=0 wall=2.90 s sender_cpu=1.91 s receiver_cpu=1.92 s sha256=b4487f0e150008b8
e2e-l3-fp -> e2e-l3-fp2 run 1: exit=0 wall=2.76 s sender_cpu=0.97 s receiver_cpu=1.01 s sha256=3065f4ae5f43f81b
e2e-l3-fp -> e2e-l3-fp2 run 2: exit=0 wall=1.77 s sender_cpu=0.89 s receiver_cpu=1.00 s sha256=3065f4ae5f43f81b
e2e-l3-fp -> e2e-l3-fp2 run 3: exit=0 wall=1.82 s sender_cpu=0.94 s receiver_cpu=0.99 s sha256=3065f4ae5f43f81b
e2e-l3-fs -> e2e-l3-fp2 run 1: exit=0 wall=2.97 s sender_cpu=1.86 s receiver_cpu=1.28 s sha256=b4487f0e150008b8
e2e-l3-fs -> e2e-l3-fp2 run 2: exit=0 wall=3.09 s sender_cpu=1.98 s receiver_cpu=1.36 s sha256=b4487f0e150008b8
e2e-l3-fs -> e2e-l3-fp2 run 3: exit=0 wall=2.65 s sender_cpu=1.83 s receiver_cpu=1.32 s sha256=b4487f0e150008b8
e2e-l3-fp -> e2e-l3-fs2 run 1: exit=0 wall=2.58 s sender_cpu=1.02 s receiver_cpu=2.07 s sha256=3065f4ae5f43f81b
e2e-l3-fp -> e2e-l3-fs2 run 2: exit=0 wall=2.75 s sender_cpu=0.98 s receiver_cpu=2.03 s sha256=3065f4ae5f43f81b
e2e-l3-fp -> e2e-l3-fs2 run 3: exit=0 wall=2.67 s sender_cpu=0.93 s receiver_cpu=1.94 s sha256=3065f4ae5f43f81b
```

</details>

<details><summary>Regression: directory tree, qvm-move, interrupted copy</summary>

```
== regression: directory tree copy, qvm-move, interrupted copy
e2e-l3-fs -> e2e-l3-fp2 tree: exit=0 digest=57658db75484f97a symlink=f1
5f05d2e59523decd
move-exit=0 source-still-exists=no
5f05d2e59523decd
/usr/bin/qvm-copy-to-vm: line 112:  1315 Killed                     "$scriptdir/qubes/qrexec-client-vm" --filter-escape-chars-stderr -- "$VM" "$service" "$scriptdir/qubes/qfile-agent" ${ignore_symlinks} -- "${SOURCE[@]}"
interrupted-copy-exit=0
e2e-l3-fp -> e2e-l3-fs2 tree: exit=0 digest=9e047381ae939101 symlink=f1
90e200c9358c1677
move-exit=0 source-still-exists=no
90e200c9358c1677
/usr/bin/qvm-copy-to-vm: line 112:  1327 Killed                     "$scriptdir/qubes/qrexec-client-vm" --filter-escape-chars-stderr -- "$VM" "$service" "$scriptdir/qubes/qfile-agent" ${ignore_symlinks} -- "${SOURCE[@]}"
interrupted-copy-exit=0
e2e-l3-fp -> e2e-l3-fp2 tree: exit=0 digest=9e047381ae939101 symlink=f1
be9792beb07534be
move-exit=0 source-still-exists=no
be9792beb07534be
interrupted-copy-exit=0
/usr/bin/qvm-copy-to-vm: line 112:  1362 Killed                     "$scriptdir/qubes/qrexec-client-vm" --filter-escape-chars-stderr -- "$VM" "$service" "$scriptdir/qubes/qfile-agent" ${ignore_symlinks} -- "${SOURCE[@]}"
== done 2026-12-12T10:06:46Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-linux-utils#156 head 97b92690cc274a8cd0407161711f7d854a051045
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-linux-utils/-/pipelines/3175570988
```

</details>
