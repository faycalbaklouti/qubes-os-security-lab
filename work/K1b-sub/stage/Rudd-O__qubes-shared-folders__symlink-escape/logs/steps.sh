#!/bin/bash
# K1b shared-folders test steps after the grant (ALLOW_ALWAYS for e2e-k1b-sfcli -> e2e-k1b-sfsrv:/home/user/shared). usage: sf-steps.sh <variant>
K=$1; cd /root/e2e/K1b/sf
S=e2e-k1b-sfsrv; C=e2e-k1b-sfcli
c() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u root "$1" "$2" < /dev/null; echo "  (rc=$?)"; }
dialogs() { su - user -c "DISPLAY=:0 timeout 5 xdotool search --name 'Folder share request'" 2>/dev/null | wc -l; }
echo "##### [$K] $(date -u +%T) server package:"; c $S 'rpm -q qubes-shared-folders; sha256sum /etc/qubes-rpc/ruddo.ConnectToFolder; ls -la /home/user/shared'
echo "##### [$K] 1. request a folder through the symlink in the share: /home/user/shared/link/private (link -> /home/user/outside)"
c $C "umount /mnt/x 2>/dev/null; timeout 60 qvm-mount-folder $S /home/user/shared/link/private /mnt/x > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=\$?; cat /tmp/qmf.log; mount | grep ' /mnt/x '; cat /mnt/x/key.txt && echo written-by-client > /mnt/x/client-wrote.txt && echo write-ok"
echo "open dom0 prompts after step 1: $(dialogs)"
c $S 'ls -la /home/user/outside/private'
echo "##### [$K] 2. rename the existing symlink over a shared directory through the granted mount (clients cannot create symlinks, but can rename them), then ask for a folder below it"
c $C "cd /mnt/a && mv proj proj.real && mv link proj && ls -la /mnt/a"
c $C "umount /mnt/y 2>/dev/null; timeout 60 qvm-mount-folder $S /home/user/shared/proj/private /mnt/y > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=\$?; cat /tmp/qmf.log; mount | grep ' /mnt/y '; ls -la /mnt/y; cat /mnt/y/key.txt"
echo "open dom0 prompts after step 2: $(dialogs)"
c $C "umount /mnt/y 2>/dev/null; cd /mnt/a && mv proj link && mv proj.real proj && ls /mnt/a"
echo "##### [$K] 3. regression: mount a real subfolder, read, write, unmount, remount"
c $C "umount /mnt/s 2>/dev/null; timeout 60 qvm-mount-folder $S /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=\$?; cat /tmp/qmf.log; cat /mnt/s/file.txt; echo $K-write > /mnt/s/new-$K.txt && cat /mnt/s/new-$K.txt; umount /mnt/s; echo umount-rc=\$?; timeout 60 qvm-mount-folder $S /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo remount-rc=\$?; cat /tmp/qmf.log; ls /mnt/s; umount /mnt/s"
c $S "cat /home/user/shared/sub/new-$K.txt"
echo "##### [$K] 4. regression: the granted root mount still lists and writes"
c $C "ls /mnt/a; echo root-$K > /mnt/a/root-$K.txt && cat /mnt/a/root-$K.txt; umount /mnt/x 2>/dev/null; true"
