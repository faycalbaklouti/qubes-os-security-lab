
set -u
cd /srv/qubes-lab/repos
for d in qubes-core-admin qubes-core-qrexec qubes-core-admin-client qubes-mgmt-salt qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-base qubes-mgmt-salt-dom0-qvm qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-admin-addon-bridge-device qubes-gui-daemon qubes-desktop-linux-manager qubes-core-admin-linux qubes-gui-agent-linux qubes-remote-desktop qubes-app-linux-usb-proxy qubes-core-agent-linux qubes-linux-utils; do
  [ -d $d ] || { echo "MISSING $d"; continue; }
  b=$(git -C $d rev-parse --abbrev-ref HEAD 2>/dev/null)
  m=$(git -C $d rev-parse --short=12 origin/main 2>/dev/null || git -C $d rev-parse --short=12 origin/master 2>/dev/null)
  r43=$(git -C $d rev-parse --short=12 origin/release4.3 2>/dev/null || echo none)
  fetch=$(stat -c %y $d/.git/FETCH_HEAD 2>/dev/null | cut -c1-16)
  echo "$d head=$b main=$m release4.3=$r43 fetched=$fetch"
done
