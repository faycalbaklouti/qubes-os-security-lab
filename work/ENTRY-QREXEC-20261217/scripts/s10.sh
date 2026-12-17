#!/bin/sh
cd /srv/qubes-lab/repos/sdwdate-gui
for f in usr/lib/systemd/system/sdwdate-gui-qubes@.socket usr/lib/systemd/system/sdwdate-gui-qubes@.service usr/lib/systemd/system/sdwdate-gui-qubes-proxy-helper.service usr/libexec/sdwdate-gui/sdwdate-gui-qubes-proxy usr/libexec/sdwdate-gui/sdwdate-gui-qubes-proxy-helper; do echo "== $f"; cat -n $f | grep -v -E '^\s+[0-9]+\s+##' ; done
echo "== server code that reads client data"; grep -rn -l -E "socket|recv|readline|sdwdate-gui.Connect" --include=*.py . | head; find . -name "*.py" | head -20; ls usr/libexec/sdwdate-gui/ usr/bin 2>/dev/null
echo "##### whonix-gateway-18 installed rpc"; T=/srv/qubes-lab/tracker/proofs/QubesOS__templates__debian-minimal-gnome-comparison/inventory; grep -E "sdwdate|whonix|NewStatus|Connect" $T/whonix-gateway-18/rpc-hashes.txt; echo "-- ws"; grep -E "sdwdate|whonix|NewStatus|Connect" $T/whonix-workstation-18/rpc-hashes.txt

