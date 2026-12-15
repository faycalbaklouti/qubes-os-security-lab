#!/bin/bash
set -euo pipefail
source /srv/e2e/u53/u53_helper.sh

dom0_ssh '
set -euo pipefail
echo "=== 1. Setup fedora-44-xfce (rofi + stock split-browser RPMs) ==="
qvm-start fedora-44-xfce
qvm-run -p -u root fedora-44-xfce "mkdir -p /tmp/sb-pkg"
for rpm in /root/e2e-u53/pkg-stock/*.rpm; do
  bn=$(basename "$rpm")
  qvm-run -p -u root fedora-44-xfce "cat > /tmp/sb-pkg/$bn" < "$rpm"
done
qvm-run -p -u root fedora-44-xfce "
  set -euo pipefail
  dnf -y install rofi /tmp/sb-pkg/qubes-split-browser-0.17.5-1.fc44.noarch.rpm /tmp/sb-pkg/qubes-split-browser-disp-0.17.5-1.fc44.noarch.rpm
  ln -sf 22-firefox.bash.EXAMPLE /etc/split-browser-disp/22-firefox.bash
  rpm -q firefox rofi xdotool socat libnotify qubes-split-browser qubes-split-browser-disp
  rm -rf /tmp/sb-pkg
"
qvm-shutdown --wait --timeout 90 fedora-44-xfce || qvm-kill fedora-44-xfce

echo "=== 2. Setup debian-13-xfce (xdotool + stock split-browser-disp DEB) ==="
qvm-start debian-13-xfce
qvm-run -p -u root debian-13-xfce "cat > /tmp/qubes-split-browser-disp.deb" < /root/e2e-u53/pkg-stock/qubes-split-browser-disp_0.17.5-1_all.deb
qvm-run -p -u root debian-13-xfce "
  set -euo pipefail
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq xdotool
  dpkg -i /tmp/qubes-split-browser-disp.deb
  ln -sf 22-firefox.bash.EXAMPLE /etc/split-browser-disp/22-firefox.bash
  which firefox || ln -sf /usr/bin/firefox-esr /usr/local/bin/firefox
  dpkg -l firefox-esr xdotool socat qubes-split-browser-disp | grep ^ii
  rm -f /tmp/qubes-split-browser-disp.deb
"
qvm-shutdown --wait --timeout 90 debian-13-xfce || qvm-kill debian-13-xfce

echo "=== 3. Setup whonix-workstation-18 (stock split-browser-disp DEB + inspect TB) ==="
qvm-start whonix-workstation-18
qvm-run -p -u root whonix-workstation-18 "cat > /tmp/qubes-split-browser-disp.deb" < /root/e2e-u53/pkg-stock/qubes-split-browser-disp_0.17.5-1_all.deb
qvm-run -p -u root whonix-workstation-18 "
  set -euo pipefail
  dpkg -i /tmp/qubes-split-browser-disp.deb
  ls -la /var/cache/tb-binary/.tb/tor-browser/Browser/ /home/user/.tb/tor-browser/Browser/ 2>&1 || true
  if [ -f /var/cache/tb-binary/.tb/tor-browser/Browser/application.ini ]; then
    grep -E \"^(Name|Version|BuildID|Milestone)=\" /var/cache/tb-binary/.tb/tor-browser/Browser/application.ini || true
  fi
  head -n 5 /var/cache/tb-binary/.tb/tor-browser/Browser/TorBrowser/Docs/ChangeLog.txt 2>/dev/null || true
  which xdotool || true
  rm -f /tmp/qubes-split-browser-disp.deb
"
qvm-shutdown --wait --timeout 90 whonix-workstation-18 || qvm-kill whonix-workstation-18

echo "=== 4. Create throwaway qubes e2e-exp-u53-* ==="
for vm in e2e-exp-u53-persist e2e-exp-u53-dvm e2e-exp-u53-esr-dvm e2e-exp-u53-tb-dvm; do
  qvm-remove -f "$vm" 2>/dev/null || true
done

qvm-create -t fedora-44-xfce -l red e2e-exp-u53-dvm
qvm-prefs e2e-exp-u53-dvm template_for_dispvms True
qvm-prefs e2e-exp-u53-dvm netvm ""
qvm-prefs e2e-exp-u53-dvm memory 1000
qvm-prefs e2e-exp-u53-dvm maxmem 2000

qvm-create -t debian-13-xfce -l orange e2e-exp-u53-esr-dvm
qvm-prefs e2e-exp-u53-esr-dvm template_for_dispvms True
qvm-prefs e2e-exp-u53-esr-dvm netvm ""
qvm-prefs e2e-exp-u53-esr-dvm memory 1000
qvm-prefs e2e-exp-u53-esr-dvm maxmem 2000

qvm-create -t whonix-workstation-18 -l yellow e2e-exp-u53-tb-dvm
qvm-prefs e2e-exp-u53-tb-dvm template_for_dispvms True
qvm-prefs e2e-exp-u53-tb-dvm netvm ""
qvm-prefs e2e-exp-u53-tb-dvm memory 1000
qvm-prefs e2e-exp-u53-tb-dvm maxmem 2000

qvm-create -t fedora-44-xfce -l purple e2e-exp-u53-persist
qvm-prefs e2e-exp-u53-persist netvm ""
qvm-prefs e2e-exp-u53-persist default_dispvm e2e-exp-u53-dvm
qvm-prefs e2e-exp-u53-persist memory 600
qvm-prefs e2e-exp-u53-persist maxmem 1200

echo "=== 5. Configure Marionette observation env in DVM templates and TB cache ==="
for dvm in e2e-exp-u53-dvm e2e-exp-u53-esr-dvm e2e-exp-u53-tb-dvm; do
  qvm-start "$dvm"
  qvm-run -p -u root "$dvm" "
    mkdir -p /usr/local/etc/split-browser-disp
    printf \"export MOZ_MARIONETTE=1 MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1\\n\" > /usr/local/etc/split-browser-disp/99-e2e-marionette.bash
  "
  if [ "$dvm" = "e2e-exp-u53-tb-dvm" ]; then
    qvm-run -p -u user "$dvm" "
      if [ ! -d ~/.tb/tor-browser/Browser ] && [ -d /var/cache/tb-binary/.tb/tor-browser/Browser ]; then
        mkdir -p ~/.tb
        cp -a /var/cache/tb-binary/.tb/tor-browser ~/.tb/tor-browser
      fi
      ls -la ~/.tb/tor-browser/Browser/start-tor-browser 2>&1 || true
    "
  fi
  qvm-shutdown --wait --timeout 90 "$dvm" || qvm-kill "$dvm"
done

echo "=== SETUP_ALL_DONE ==="
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep e2e-exp-u53
'
