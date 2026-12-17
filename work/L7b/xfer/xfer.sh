#!/bin/bash
# xfer.sh: copy the Whonix-Installer#5 test inputs from the main AWS host to aws4 (temporary key, removed afterwards)
W=/srv/qubes-lab/runs/completion-20261212/L7b/whonix
B=/srv/qubes-lab/runs/completion-20261212/L7-e2e-windows
X=/srv/qubes-lab/runs/completion-20261212/L7b/xfer
DST=/srv/qubes-lab/runs/completion-20261212/L7b/whonix
S="ssh -i $X/k -o BatchMode=yes -o UserKnownHostsFile=$X/kh"
$S ubuntu@<host-ip> "mkdir -p $DST/vm $DST/iso"
rsync -a -e "$S" $B/iso/win11-26h2-enterprise-eval-en-us.iso $B/iso/win11.sha256 ubuntu@<host-ip>:$DST/iso/
rsync -a -e "$S" $W/vm/answers.iso $W/vm/win-build.key ubuntu@<host-ip>:$DST/vm/
rsync -a -e "$S" $W/WhonixInstaller-base.exe $W/WhonixInstaller-pr5.exe $W/VBoxManage-planted.exe $W/planted.c $W/qmp.py $W/wbuild.sh $W/build-base.log $W/build-pr5.log $W/deps/payload.sha256 $W/deps/Whonix-LXQt-<public-ip>.exe.sha512sums $W/deps/check.txt ubuntu@<host-ip>:$DST/
$S ubuntu@<host-ip> "cd $DST && sha256sum WhonixInstaller-*.exe VBoxManage-planted.exe iso/*.iso"
echo xfer done
