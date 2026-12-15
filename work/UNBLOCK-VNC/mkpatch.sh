#!/bin/bash
# on aws: build the 1-line patch from fresh upstream main
set -eu
LD=/srv/qubes-lab/runs/completion-20261212/UNBLOCK-VNC
mkdir -p $LD/patches $LD/proof/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live $LD/planned $LD/raw
cd $LD
rm -rf src && mkdir src && cd src
git clone -q --depth 1 https://github.com/QubesOS/qubes-gui-agent-linux.git
cd qubes-gui-agent-linux
echo "upstream main HEAD: $(git log -1 --format='%H %ad %s' --date=iso)"
sha256sum appvm-scripts/usrbin/qubes-run-x11vnc
cat version
sed -i 's|^    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -forever"$|    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -localhost -forever"|' appvm-scripts/usrbin/qubes-run-x11vnc
git diff --stat
git diff > $LD/patches/x11vnc-localhost.diff
bash -n appvm-scripts/usrbin/qubes-run-x11vnc && echo "bash -n OK"
cat > /tmp/unblock-vnc-msg.txt <<'MSG'
qubes-gui-vnc: bind x11vnc to localhost

The GUI domain documentation says the VNC server in sys-gui-vnc runs on
localhost:5900 and is reached from another qube through qubes.ConnectTCP.
qubes-run-x11vnc starts x11vnc without -localhost, so it listens on
0.0.0.0:5900 and [::]:5900, with no password.

Pass -localhost so x11vnc listens on 127.0.0.1 and ::1 only.
qubes.ConnectTCP connects to 127.0.0.1, so qvm-connect-tcp keeps working.
MSG
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com commit -q -a -F /tmp/unblock-vnc-msg.txt
rm -f /tmp/unblock-vnc-msg.txt
git format-patch -1 --stdout > $LD/patches/0001-qubes-gui-vnc-bind-x11vnc-to-localhost.patch
cat $LD/patches/0001-qubes-gui-vnc-bind-x11vnc-to-localhost.patch
