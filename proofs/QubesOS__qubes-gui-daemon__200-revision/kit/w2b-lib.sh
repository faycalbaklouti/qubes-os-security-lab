#!/bin/bash
# w2b-lib.sh: helpers shared by t199w.sh and t200w.sh (sourced, runs as root in dom0)
R=/root/e2e/RCGDW2B; LG=$R/logs; VM=test-guiaudio; U=/var/tmp/rcgdw2b; mkdir -p $LG $LG/shots
user_tools(){ mkdir -p $U && install -m 0755 $R/bin/mfnprobe $U/mfnprobe && install -m 0644 $R/painject.py $U/painject.py; }
ts(){ date -u +%FT%TZ; }
sl(){ echo "$(ts) RESUBMIT-CODE-gui-daemon-w2b $*" >> /root/e2e/SWAP.log; }
asuser(){ runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
pkgs(){ rpm -q qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux | tr '\n' ' '; }
sums(){ echo "   sha256 shmoverride.so $(sha256sum /usr/lib64/qubes-gui-daemon/shmoverride.so | cut -c1-16)  pacat-simple-vchan $(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16)  qubes-guid $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"; }
pset(){
  local list=() f n
  for f in "$1"/*.rpm; do n=$(rpm -qp --qf '%{NAME}' "$f"); rpm -q "$n" >/dev/null 2>&1 && list+=("$f"); done
  rpm -Uvh --oldpackage --replacepkgs "${list[@]}" 2>&1 | grep -E 'rror|fail|onflict' | sed 's/^/   /'
  echo "   installed: $(pkgs)"; sums
}
stock_check(){
  local f n
  for f in $R/stock/*.rpm; do
    n=$(rpm -qp --qf '%{NAME}' "$f")
    [ "$(rpm -qp --qf '%{SHA256HEADER}' "$f")" = "$(rpm -q --qf '%{SHA256HEADER}' "$n")" ] || { echo "   installed $(rpm -q $n) is not the recorded $(basename $f)"; return 1; }
  done
  echo "   installed set = recorded set in $R/stock (header SHA-256 match): $(pkgs)"
}
restore(){
  echo "-- restore the recorded set"
  pset $R/stock >/dev/null
  stock_check
  for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"; done
}
env_line(){ echo "== $(ts) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"; }
new_qube(){
  qvm-check -q $VM 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
  qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
  echo "   throwaway qube $VM (fedora-44-xfce, no network, audiovm $(qvm-prefs $VM audiovm)) domid $D"
}
drop_qube(){
  qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null
  echo "   throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
}
