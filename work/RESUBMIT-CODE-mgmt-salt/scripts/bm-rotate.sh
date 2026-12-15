set -u
cd /root/e2e/RESUBMIT-CODE-mgmt-salt/logs
[ "$(cat /proc/sys/kernel/random/boot_id)" = "2b9452b8-8c8e-474c-81a2-e988c10e27da" ] || { echo WRONG_HOST; exit 1; }
mkdir -p attempt1
for f in chain-base.out chain-base2.out prep-restore.log restore-.log window-restore.log; do
  [ -f "$f" ] && mv "$f" attempt1/
done
ls -la . attempt1
pgrep -af 'RESUBMIT-CODE-mgmt-salt' | grep -v pgrep | cut -c1-200
echo ROTATE_DONE
