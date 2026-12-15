#!/bin/bash
# K1b shared-folders extra regression with the patched server: remount the granted root, and a second client without a grant gets the prompt.
cd /root/e2e/K1b/sf; S=e2e-k1b-sfsrv; C=e2e-k1b-sfcli; C2=e2e-k1b-sfcli2
c() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u root "$1" "$2" < /dev/null; echo "  (rc=$?)"; }
echo "##### [patched] 5. unmount and remount the granted root (remembered grant, no prompt expected)"
c $C "umount /mnt/a; timeout 60 qvm-mount-folder $S /home/user/shared /mnt/a > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=\$?; cat /tmp/qmf.log; ls /mnt/a; cat /mnt/a/sub/file.txt"
echo "##### [patched] 6. a second client without a grant asks for the same folder: the dom0 prompt appears"
( c $C2 "timeout 100 qvm-mount-folder $S /home/user/shared /mnt/a > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=\$?; cat /tmp/qmf.log; mount | grep -c ' /mnt/a '" > step6-client2.log 2>&1 & )
for i in $(seq 30); do W=$(su - user -c "DISPLAY=:0 timeout 5 xdotool search --name 'Folder share request from $C2'" 2>/dev/null | head -1); [ -n "$W" ] && break; sleep 2; done
echo "prompt window: ${W:-none}"
su - user -c "export DISPLAY=:0; timeout 5 xdotool windowactivate --sync $W; sleep 1; timeout 30 /tmp/k1b-shot.py /tmp/k1b-sf-prompt2.png; timeout 5 xdotool getwindowgeometry $W"
echo "answering with the default choice (Deny access to the folder) and OK"
su - user -c "export DISPLAY=:0; timeout 5 xdotool windowactivate --sync $W; timeout 5 xdotool key --window $W Return" 
sleep 10; cat step6-client2.log
