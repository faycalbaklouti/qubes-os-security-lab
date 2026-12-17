#!/bin/sh
cd /srv/qubes-lab/repos
echo "=== release4.3 vs main policy diffs"
for d in qubes-core-admin qubes-core-admin-linux qubes-gui-daemon qubes-core-qrexec qubes-app-linux-usb-proxy qubes-core-agent-linux qubes-desktop-linux-common qubes-video-companion qubes-app-u2f qubes-app-linux-input-proxy qubes-core-admin-addon-whonix; do
  [ -d $d ] || { echo "MISSING $d"; continue; }
  if git -C $d rev-parse -q --verify origin/release4.3 >/dev/null; then
    echo "--- $d: $(git -C $d rev-parse --short origin/release4.3) vs $(git -C $d rev-parse --short origin/main)"
    git -C $d diff --stat origin/release4.3 origin/main -- qubes-rpc-policy policy.d common/90-default-gui-daemon.policy qubes-rpc qubes-rpc-policy 2>/dev/null | tail -3
    git -C $d diff origin/release4.3 origin/main -- '*.policy' qubes-rpc-policy policy.d 2>/dev/null | grep -E '^[+-][^+-]' | grep -v -E '^[+-]\s*#' | head -20
  else echo "--- $d: no release4.3 branch (main $(git -C $d rev-parse --short HEAD))"; fi
done
echo "=== policy lines installed by salt, spec, or python (outside policy dirs)"
grep -rIn --exclude-dir=.git --exclude-dir=tests --exclude-dir=test -E "^(qubes|admin|u2f|ctap|policy|qvc|whonix|sdwdate)\.[A-Za-z.]+[[:space:]]+[*+][^ ]*[[:space:]]+[@$]" qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-base* qubes-app-linux-usb-proxy qubes-app-u2f qubes-core-admin-client qubes-desktop-linux-manager qubes-app-linux-input-proxy qubes-gui-daemon qubes-core-agent-linux qubes-mgmt-salt-dom0-update 2>/dev/null | grep -v '\.policy:' | cut -c1-220 | head -80
echo "=== qubes.USB / Input / RegisterArgument policy mentions"
grep -rIn --exclude-dir=.git -E "qubes\.USB|qubes\.Input(Mouse|Keyboard|Tablet)|RegisterArgument" qubes-mgmt-salt-dom0-virtual-machines qubes-app-linux-usb-proxy qubes-app-u2f qubes-core-admin-client qubes-desktop-linux-manager 2>/dev/null | grep -v -E "/tests?/|test_" | cut -c1-220 | head -60

