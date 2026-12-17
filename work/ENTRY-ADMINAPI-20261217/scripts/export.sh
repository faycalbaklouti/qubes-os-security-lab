
set -u
L=/srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217
mkdir -p $L/src
cd /srv/qubes-lab/repos
for d in qubes-core-admin qubes-core-qrexec qubes-mgmt-salt qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-base qubes-mgmt-salt-dom0-qvm qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-admin-addon-bridge-device qubes-gui-daemon qubes-desktop-linux-manager qubes-core-admin-linux qubes-remote-desktop qubes-app-linux-usb-proxy qubes-core-admin-client qubes-core-agent-linux qubes-gui-agent-linux; do
  for br in main master release4.3; do
    git -C $d rev-parse -q --verify origin/$br >/dev/null 2>&1 || continue
    out=$L/src/$d@$br
    [ -d $out ] && continue
    mkdir -p $out
    git -C $d archive origin/$br | tar -x -C $out
    echo "$d@$br $(git -C $d rev-parse origin/$br)" >> $L/src/HEADS.txt
  done
done
du -sh $L/src
cat $L/src/HEADS.txt | wc -l
echo ---- policy files
cd $L/src
grep -rlE '^[^#]*admin\.' --include='*.policy' --include='*-ro' --include='*-rwx' . 2>/dev/null | sort | head -100
echo ---- include dirs
find . -path '*policy*' -type f | grep -vE '\.py$|\.rst$|\.md$|/tests?/' | sort | head -150
