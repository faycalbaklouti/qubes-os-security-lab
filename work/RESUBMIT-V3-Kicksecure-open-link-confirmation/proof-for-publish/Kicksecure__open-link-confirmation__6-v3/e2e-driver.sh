#!/bin/bash
## Runs in dom0. Stock, patched and reverted arms of open-link-confirmation in
## one throwaway Whonix-Workstation 18 qube, plus normal-use regression checks.
set -u
Q="${Q:-test-ws}"
D="${D:-/root/e2e}"
S="${D}/screens"
mkdir -p "${S}"
TBD='/home/user/.tb/tor-browser/Browser/TorBrowser/Data/Browser'

run_root() { echo "[test-ws:root]\$ $1"; timeout 1800 qvm-run -p -u root "${Q}" "$1" 2>&1; echo "[rc=$?]"; }
run_user() { echo "[test-ws:user]\$ $1"; timeout 1800 qvm-run -p -u user "${Q}" "$1" 2>&1; echo "[rc=$?]"; }

shot() {
   DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 timeout 60 xfce4-screenshooter -f -s "/tmp/e2e-$1.png" 2>&1
   mv "/tmp/e2e-$1.png" "${S}/$1.png" 2>&1
   ls -la "${S}/$1.png" 2>&1
}

install_deb() {
   echo "--- install $1 build"
   timeout 1800 qvm-run -p -u root "${Q}" "cat > /tmp/olc.deb" < "${D}/$1.deb"
   run_root "dpkg -i /tmp/olc.deb >/dev/null && dpkg -l open-link-confirmation | tail -1 && sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation"
}

check_profile() {
   run_user "grep -n -A 3 'Name=$1\$' ${TBD}/profiles.ini || echo NO_PROFILE_$1; ls -d ${TBD}/*.$1 2>/dev/null || true"
}

dialog_off_arm() {
   echo "--- dialog off (link_confirmation_for_links=0): x-www-browser -CreateProfile $1"
   run_user "link_confirmation_for_links=0 timeout 120 x-www-browser -CreateProfile $1 >/dev/null 2>&1; echo x-www-browser-rc=\$?"
   check_profile "$1"
}

gui_arm() {
   echo "--- default settings, GUI on dom0 :0: x-www-browser $2"
   timeout 1800 qvm-run -u user "${Q}" "x-www-browser $2 >/tmp/gui.out 2>&1; echo \$? >/tmp/gui.rc" >/dev/null 2>&1 &
   sleep 150
   shot "$1"
   run_user "pkill -f generic_gui_message.py; sleep 5; echo gui-rc=\$(cat /tmp/gui.rc 2>/dev/null); cat /tmp/gui.out 2>/dev/null"
   wait
}

echo "=== open-link-confirmation#6 v3 e2e $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0 xen
run_root "cat /etc/debian_version; uname -r; dpkg -l helper-scripts msgcollector tb-starter | tail -3; readlink -f /usr/bin/x-www-browser"
echo "--- prep: same helper-scripts 3:55.8-1 and msgcollector 3:18.2-1 (built from upstream master) for every arm; the qube has no network, so uuid-runtime with its matching libuuid1 and libsmartcols1 comes from Debian trixie, Tor Browser copied to the user's home"
if ! timeout 1800 qvm-run -p -u root "${Q}" "dpkg-query -W helper-scripts msgcollector msgcollector-gui" 2>/dev/null | grep -q '3:18.2-1'; then
   tar -C "${D}/extra" -cf - . | timeout 1800 qvm-run -p -u root "${Q}" "mkdir -p /tmp/extra && tar -C /tmp/extra -xf -"
   for p in helper-scripts msgcollector msgcollector-gui; do
      timeout 1800 qvm-run -p -u root "${Q}" "cat > /tmp/${p}.deb" < "${D}/${p}.deb"
   done
   run_root "dpkg -i /tmp/extra/*.deb /tmp/helper-scripts.deb /tmp/msgcollector.deb /tmp/msgcollector-gui.deb >/dev/null 2>&1"
fi
run_root "dpkg -l uuid-runtime libuuid1 libsmartcols1 helper-scripts msgcollector msgcollector-gui | tail -6; ls /usr/libexec/msgcollector/generic_gui_message.py; dpkg --audit; echo audit-rc=\$?"
run_user "[ -d /home/user/.tb/tor-browser ] || cp -a /var/cache/tb-binary/.tb /home/user/; ls -d /home/user/.tb/tor-browser"
run_user "rm -rf ${TBD}/*.olcv3_* 2>/dev/null; sed -i '/olcv3_/,+4d' ${TBD}/profiles.ini 2>/dev/null; true"

echo "##### ARM 1: stock (base 064fb33)"
install_deb base
dialog_off_arm olcv3_base
gui_arm 1-base-dialog "-CreateProfile olcv3_base_gui"

echo "##### ARM 2: patched (new head)"
install_deb head
dialog_off_arm olcv3_head
echo "--- later argument: x-www-browser https://check.torproject.org/ -CreateProfile olcv3_head_later"
run_user "link_confirmation_for_links=0 timeout 120 x-www-browser https://check.torproject.org/ -CreateProfile olcv3_head_later >/dev/null 2>&1; echo x-www-browser-rc=\$?"
check_profile olcv3_head_later
gui_arm 2-head-refusal "-CreateProfile olcv3_head_gui"

echo "##### REGRESSION on the patched build"
echo "--- normal URL, dialog off: Tor Browser gets the URL"
timeout 1800 qvm-run -u user "${Q}" "link_confirmation_for_links=0 x-www-browser https://check.torproject.org/ >/dev/null 2>&1" >/dev/null 2>&1 &
sleep 300
run_user "ps -eo comm,args | grep -E '^(torbrowser|firefox.real) ' | cut -c1-120"
run_user "pkill -f firefox.real; pkill -f torbrowser; true"
wait
gui_arm 3-head-normal-confirm "https://check.torproject.org/"
echo "--- TemplateVM redirect (simulation: stand-in for qvm-open-in-dvm records its arguments)"
run_root "printf '#!/bin/sh\nprintf \"stand-in called:\"; printf \" [%%s]\" \"\$@\"; echo\n' > /usr/local/bin/olc-standin; chmod +x /usr/local/bin/olc-standin; touch /run/qubes/this-is-templatevm"
run_user "link_confirmation_vm_open_tool=/usr/local/bin/olc-standin x-www-browser https://check.torproject.org/ 2>&1 | grep -v QStandardPaths; echo rc=\$?"
run_user "link_confirmation_vm_open_tool=/usr/local/bin/olc-standin timeout 60 x-www-browser -CreateProfile olcv3_tvm >/tmp/tvm.out 2>&1 & sleep 20; pkill -f generic_gui_message.py; wait; cat /tmp/tvm.out | grep -v QStandardPaths; grep -c 'stand-in called' /tmp/tvm.out || true"
run_root "rm -f /run/qubes/this-is-templatevm /usr/local/bin/olc-standin"

echo "##### ARM 3: reverted (base 064fb33 reinstalled)"
install_deb base
dialog_off_arm olcv3_revert

echo "=== done $(date -u +%FT%TZ)"
