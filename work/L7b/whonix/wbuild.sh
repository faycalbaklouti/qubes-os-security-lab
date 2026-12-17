#!/bin/bash
# wbuild.sh: build Whonix-Installer base (44fea80) and PR #5 head (0c6ed98) for win64 with the official <public-ip> payloads
set -e
W=/srv/qubes-lab/runs/completion-20261212/L7b/whonix
D=$W/deps
cd $D
[ -s whonix.ova ] || tail -c +1880561 res/overlay.ova > whonix.ova
cmp <(tar tf whonix.ova) <(tar tf whonix.ova) >/dev/null && tar tvf whonix.ova | head -5
cp res/VBOX VirtualBox-Win.exe; cp res/VCREDIST VC_redist.x64.exe; cp res/STARTER WhonixStarterInstaller.msi; cp res/LICENSE license.txt
sha256sum whonix.ova VirtualBox-Win.exe VC_redist.x64.exe WhonixStarterInstaller.msi license.txt > payload.sha256
cd $W
[ -d src ] || git clone -q https://github.com/Whonix/Whonix-Installer src
cd src; git fetch -q origin pull/5/head:pr5; cd ..
for v in base:44fea807192570900bbb8ceccac0596f7cdd807f pr5:0c6ed98ba6d4843985590d9adb4cc488d253dadc; do
  n=${v%%:*}; c=${v#*:}
  rm -rf b-$n; git -C src worktree add -f -q $W/b-$n $c 2>/dev/null || git -C src worktree add -f $W/b-$n $c
  cd b-$n
  sed -i 's#--lazarusdir=/usr/lib/lazarus/4.0#--lazarusdir=/usr/lib/lazarus/3.0#' build.sh
  export TARGET_SYSTEM=WINDOWS VERSION_FULL=LXQt-<public-ip>.e2e-$n skip_fpc_windows_dependencies_check=true
  export FILE_LICENSE=$D/license.txt FILE_WHONIX_OVA=$D/whonix.ova FILE_WHONIX_STARTER_MSI=$D/WhonixStarterInstaller.msi
  export FILE_VCREDIST_INST_EXE=$D/VC_redist.x64.exe FILE_VBOX_INST_EXE=$D/VirtualBox-Win.exe
  export FILE_INSTALLER_BINARY_FINAL=$W/WhonixInstaller-$n.exe
  nice -n 19 ./build.sh > $W/build-$n.log 2>&1 || { echo "build $n failed"; tail -20 $W/build-$n.log; }
  git -C $W/b-$n log --oneline -1
  cd $W
done
ls -la $W/WhonixInstaller-*.exe; sha256sum $W/WhonixInstaller-*.exe $W/b-*/build/WhonixInstaller.exe
