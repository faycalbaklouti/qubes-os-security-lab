#!/bin/bash
# ask.sh start | arm main|pr|reverted | stop
# unman/shaker#36 under the formula's default rule (git/create.sls: "qubes.Git * @anyvm @anyvm ask"), with the real
# dom0 confirmation dialog, on bare-metal Qubes OS 4.3.2. Throwaway qubes, named by role for the screenshots:
#   test-sys-git  the sys-git role, prefs as git/create.sls sets them (debian-13-xfce, no netvm, 400/800 MB, 2 vcpus)
#   test-client   a client qube on debian-13-xfce
# Run under /root/e2e/LOCK and /root/e2e/LOCK.display (ask-locked.sh).
set -u
D=/root/e2e/RCUS; S=test-sys-git; C=test-client; POL=/etc/qubes/policy.d/29-e2e-rcus-ask.policy
H=/tmp/rcus-ask
XUSER="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000"
run() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u "${3:-user}" "$1" "$2" </dev/null; echo "  (rc=$?)"; }
ss() { echo "+ [dom0 user] xfce4-screensaver-command $*"; $XUSER timeout 10 xfce4-screensaver-command "$@" 2>&1 | sed 's/^/  /'; }
stamp() { echo "== $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) $*"; }
swaplog() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-unman-shaker $*" >> /root/e2e/SWAP.log; }
case "$1" in
start)
  stamp start
  [ "$(rpm -q qubes-core-dom0)" = qubes-core-dom0-4.3.53-1.fc41.noarch ] || { echo "$(rpm -q qubes-core-dom0) is not the stock package, stopping"; exit 1; }
  rpm -q qubes-core-qrexec qubes-core-qrexec-dom0 qubes-desktop-linux-common 2>&1
  rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 && echo "rpm -V qubes-core-dom0 qubes-core-qrexec-dom0: clean"
  cat /etc/qubes-release; xl info | grep -E 'xen_version|xen_extra|sharing'; uname -r
  for q in $S $C; do qvm-check -q $q 2>/dev/null && { echo "$q exists, stopping"; exit 1; }; done
  test -e $POL && { echo "$POL exists, stopping"; exit 1; }
  install -d -m 0755 $H && install -m 0644 $D/click_ask.py $D/close_dialogs.py $D/grab_probe.py $H/ && install -d -m 0777 $H/shots
  $XUSER timeout 20 python3 $H/close_dialogs.py
  ss -q -t
  $XUSER timeout 10 xfce4-screensaver-command -q 2>&1 | grep -q 'is active' && echo active > $D/ss.state || echo inactive > $D/ss.state
  if [ "$(cat $D/ss.state)" = active ]; then
    swaplog "display note: xfce4-screensaver was active and held the keyboard and pointer grabs; deactivating it for the ask-dialog run (record, deactivate, poke, restore)"
    ss --deactivate; ss --poke
  fi
  echo "+ [dom0 user] grab_probe.py"; $XUSER timeout 10 python3 $H/grab_probe.py
  $XUSER timeout 10 python3 $H/grab_probe.py | grep -q 'keyboard grab: GrabSuccess | pointer grab: GrabSuccess' || { echo "input is still grabbed, stopping"; exit 1; }
  swaplog "NOTE START: throwaway qubes $S and $C (debian-13-xfce, no netvm) and $POL for the unman/shaker#36 ask-dialog run; no package change; uses the screen under LOCK.display"
  qvm-create -q --class AppVM --template debian-13-xfce --label gray $S
  qvm-prefs -q $S netvm ''; qvm-prefs -q $S memory 400; qvm-prefs -q $S maxmem 800; qvm-prefs -q $S vcpus 2
  qvm-features $S service.cups ''; qvm-features $S service.cups-browsed ''
  qvm-create -q --class AppVM --template debian-13-xfce --label gray $C
  qvm-prefs -q $C netvm ''; qvm-prefs -q $C memory 400; qvm-prefs -q $C maxmem 800
  qvm-start -q $S; qvm-start -q $C
  run $S 'cat /etc/debian_version; git --version; readlink -f /bin/sh'
  cat > $POL <<P
# temporary, lane RESUBMIT-CODE-unman-shaker: the formula's default rule (git/create.sls), limited to the test client
qubes.Git  *  $C  @anyvm  ask default_target=$S
P
  cat $POL
  run $S 'set -e; cd ~; mkdir -p repos; for r in public secret; do rm -rf repos/$r; git init -q --bare -b master repos/$r; rm -rf /tmp/seed; git init -q -b master /tmp/seed; cd /tmp/seed; echo "$r contents" > README; [ $r = secret ] && echo "TOKEN=only-for-trusted-qubes" > key.txt; git add -A; git -c user.name=srv -c user.email=srv@e2e commit -qm "$r initial"; git push -q ~/repos/$r master; cd ~; done; for r in public secret; do echo "$r: $(git -C repos/$r log --oneline master | tr "\n" " ")"; done'
  ;;
arm)
  K=$2
  stamp "arm $K"
  ss --poke
  mkdir -p $D/shots
  qvm-run -q --pass-io -u root $S 'cat > /etc/qubes-rpc/qubes.Git && chmod 755 /etc/qubes-rpc/qubes.Git' < $D/xfer/$K/qubes.Git
  run $S 'sha256sum /etc/qubes-rpc/qubes.Git; grep -c QREXEC_SERVICE_ARGUMENT /etc/qubes-rpc/qubes.Git' root
  since=$(date '+%Y-%m-%d %H:%M:%S')
  $XUSER timeout 90 python3 $H/click_ask.py $H/shots/ask-dialog-$K.png > $D/click-$K.log 2>&1 &
  CP=$!
  sleep 0.5
  echo "=== [$K] default rule: the client asks for qubes.Git+public and names secret on stdin; the user allows the prompt"
  echo "+ [$C] printf 'git-upload-pack 3 secret\n0000' | timeout 60 qrexec-client-vm $S qubes.Git+public | head -c 200 | cat -v; echo"
  qvm-run -q --pass-io --no-gui $C "printf 'git-upload-pack 3 secret\n0000' | timeout 60 qrexec-client-vm $S qubes.Git+public | head -c 200 | cat -v; echo" </dev/null
  echo "  (rc=$?)"
  wait $CP; echo "  dialog helper exit $?"; sed 's/^/  dialog: /' $D/click-$K.log
  cp $H/shots/ask-dialog-$K.png $D/shots/ 2>/dev/null && ls -l $D/shots/ask-dialog-$K.png
  $XUSER timeout 20 python3 $H/close_dialogs.py | sed 's/^/  leftover: /'
  journalctl --since "$since" -u qubes-qrexec-policy-daemon --no-pager -o cat 2>&1 | grep -F "qubes.Git+" | grep -F "$C" | tail -3
  run $S 'tail -3 /tmp/log2'
  ;;
stop)
  stamp stop
  for q in $S $C; do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q; done
  rm -f $POL; rm -rf $H
  if [ "$(cat $D/ss.state 2>/dev/null)" = active ]; then
    ss --activate; ss -q
    swaplog "display note: xfce4-screensaver activated again, as found before the ask-dialog run"
  fi
  for q in $S $C; do qvm-check -q $q 2>/dev/null && echo "$q still exists" || echo "$q removed"; done
  ls $POL 2>&1
  rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 && echo "rpm -V qubes-core-dom0 qubes-core-qrexec-dom0: clean"
  swaplog "NOTE END: $S, $C and $POL removed; no package change"
  ;;
esac
