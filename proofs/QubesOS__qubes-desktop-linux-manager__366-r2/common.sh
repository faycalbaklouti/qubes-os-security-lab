W=/root/e2e/rcdlm
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000"
PKG=qubes-desktop-linux-manager
OFFICIAL=$W/rpms/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm
mkdir -p $W/logs $W/shots
asuser() { runuser -u user -- env $UENV "$@"; }
note() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-desktop-linux-manager $*" >> /root/e2e/SWAP.log; }
hdr() {
  echo "== $(date -u +%FT%TZ) $1"
  echo "host: $(cat /etc/qubes-release), kernel $(uname -r), xen $(xl info | awk '/xen_version/{print $3}'), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
  echo "dom0 packages: $(rpm -q $PKG qubes-core-dom0-linux qubes-core-dom0 python3-qubesadmin | tr '\n' ' ')"
}
install_rpm() {
  rpm -Uvh --oldpackage --replacepkgs "$1" > $W/logs/rpm-$(basename "$1").log 2>&1
  echo "   installed: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} sha256hdr=%{SHA256HEADER}' $PKG | cut -c1-90)"
}
SESSION_ENV="$(tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-session | head -1)/environ | grep -E '^DBUS_SESSION_BUS_ADDRESS=')"
SAVER_STOPPED=0
ORIG_SAVER=""
saver_running() { pgrep -u user -f '^xfce4-screensaver( |$)' > /dev/null && echo yes || echo no; }
screen_unlock() {
  ORIG_SAVER=$(asuser timeout 5 xset q | awk '/timeout:/{print $2" "$4}')
  asuser env $SESSION_ENV timeout 5 xset s off
  asuser env $SESSION_ENV timeout 5 xset -dpms
  asuser env $SESSION_ENV timeout 5 xfce4-screensaver-command -d > /dev/null 2>&1
  sleep 1
  if asuser env $SESSION_ENV timeout 5 xfce4-screensaver-command -q 2> /dev/null | grep -q 'is active'; then
    pkill -u user -f '^xfce4-screensaver( |$)'
    SAVER_STOPPED=1
    note "NOTE: xfce4-screensaver in the user's session stopped for the test (the screen stayed locked); it is started again at the end"
    sleep 2
  fi
  echo "   screen: X screensaver timeout/cycle was '$ORIG_SAVER', xfce4-screensaver running=$(saver_running), stopped by this run=$SAVER_STOPPED"
}
screen_restore() {
  [ -n "$ORIG_SAVER" ] && asuser env $SESSION_ENV timeout 5 xset s $ORIG_SAVER
  asuser env $SESSION_ENV timeout 5 xset +dpms
  if [ $SAVER_STOPPED = 1 ]; then
    asuser env $SESSION_ENV setsid -f xfce4-screensaver > /dev/null 2>&1
    sleep 2
    note "NOTE: xfce4-screensaver started again in the user's session (running=$(saver_running))"
  fi
  echo "   screen restored: X screensaver timeout/cycle '$ORIG_SAVER', DPMS on, xfce4-screensaver running=$(saver_running)"
}
shot() {
  asuser timeout 5 xset s reset
  asuser timeout 5 xset dpms force on
  sleep 1
  asuser timeout 20 xfce4-screenshooter -f -s /tmp/rcdlm-shot.png && mv /tmp/rcdlm-shot.png "$1"
  python3 -c "from PIL import Image; im=Image.open('$1').convert('RGB'); print('   screenshot $(basename $1)', im.size, 'colours', len(set(im.getdata())))"
}
