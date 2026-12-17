#!/bin/bash
# wbuild.sh: build Whonix-Installer master and this branch for win64 with the payloads of the official <public-ip> release
set -e
E=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; D=$E/deps
cd $D
$E/venv/bin/python $E/wextract.py Whonix-LXQt-<public-ip>.exe res > extract.log
tail -c +1880561 res/overlay.ova > whonix.ova
cp res/VBOX VirtualBox-Win.exe; cp res/VCREDIST VC_redist.x64.exe; cp res/STARTER WhonixStarterInstaller.msi
sha256sum whonix.ova VirtualBox-Win.exe VC_redist.x64.exe WhonixStarterInstaller.msi license.txt > payload.sha256
cd $E
[ -d src ] || git clone -q https://github.com/Whonix/Whonix-Installer src
git -C src fetch -q $E/pr5.bundle fix/harden-exe-lookup-and-process-args:rework
for v in base:44fea807192570900bbb8ceccac0596f7cdd807f pr5:$1; do
  n=${v%%:*}; c=${v#*:}
  rm -rf b-$n; git -C src worktree prune; git -C src worktree add -f -q $E/b-$n $c
  cd b-$n
  sed -i 's#--lazarusdir=/usr/lib/lazarus/4.0#--lazarusdir=/usr/lib/lazarus/3.0#' build.sh
  export TARGET_SYSTEM=WINDOWS VERSION_FULL=LXQt-<public-ip>.e2e-$n skip_fpc_windows_dependencies_check=true
  export FILE_LICENSE=$D/license.txt FILE_WHONIX_OVA=$D/whonix.ova FILE_WHONIX_STARTER_MSI=$D/WhonixStarterInstaller.msi
  export FILE_VCREDIST_INST_EXE=$D/VC_redist.x64.exe FILE_VBOX_INST_EXE=$D/VirtualBox-Win.exe
  export FILE_INSTALLER_BINARY_FINAL=$E/WhonixInstaller-$n.exe
  nice -n 19 ./build.sh > $E/logs/build-$n.log 2>&1 || { echo "build $n failed"; tail -20 $E/logs/build-$n.log; exit 1; }
  git -C $E/b-$n log --oneline -1
  cd $E
done
sha256sum $E/WhonixInstaller-*.exe | tee $E/logs/installers.sha256
