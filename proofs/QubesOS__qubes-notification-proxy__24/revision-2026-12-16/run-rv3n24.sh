#!/bin/bash
# notification-proxy#24 revision c2bb0bf (tree 259f669e): stock agent, patched agent, reverted agent in one template clone.
# Run as: flock -w 1800 /root/e2e/LOCK.display bash run-rv3n24.sh   (dom0 packages are not changed)
set -u
cd /root/e2e/L1; source ./lib.sh
W=/root/e2e/RV3-n24; S=$W/shots; mkdir -p $S
T=e2e-rv3n24-tpl; Q=e2e-rv3n24
N='gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify'
cleanup(){ bash /root/e2e/L2/ssaver.sh on >/dev/null 2>&1; qvm-shutdown --wait $Q $T 2>/dev/null; qvm-remove -f $Q >/dev/null 2>&1; qvm-remove -f $T >/dev/null 2>&1; log "screensaver restored; $Q and $T removed: $(qvm-ls --raw-list | grep -c rv3n24) left"; }
trap cleanup EXIT
log "=== notification-proxy#24 revision run; display lock held by pid $$"; versions
log "dom0: $(rpm -q qubes-notification-daemon xfce4-notifyd | tr '\n' ' ')"
qvm-clone fedora-44-xfce $T >/dev/null && qvm-create -C AppVM -t $T -l red $Q >/dev/null && log "created $T (clone of fedora-44-xfce) and $Q"
install_agent(){
  qvm-shutdown --wait $Q 2>/dev/null
  qvm-start $T >/dev/null 2>&1
  qvm-run -p $T 'cat > /tmp/agent.rpm' < "$1"
  qvm-run -u root -p $T 'rpm -Uvh --oldpackage --replacepkgs /tmp/agent.rpm 2>&1 | tail -1; rm -f /tmp/agent.rpm'
  qvm-shutdown --wait $T
}
bash /root/e2e/L2/ssaver.sh off >/dev/null 2>&1
for arm in stock patched reverted; do
  [ $arm = patched ] && install_agent $W/rpms/qubes-notification-agent-1.1.2-1.n24r.fc44.x86_64.rpm
  [ $arm = reverted ] && install_agent $W/rpms/qubes-notification-agent-1.1.2-1.l1notifstock.fc44.x86_64.rpm
  qvm-start $Q >/dev/null 2>&1; sleep 8
  log "##### ARM $arm: qube $Q, template $T: $(qvm-run -p $Q 'rpm -q qubes-notification-agent; sha256sum /usr/bin/qubes-notification-proxy-client | cut -c1-16' | tr '\n' ' ')"
  log "[$arm] agent before the test: $(qvm-run -p $Q 'systemctl --user is-active qubes-notification-agent; systemctl --user show -p MainPID,NRestarts --value qubes-notification-agent' | tr '\n' ' ')"
  log "[$arm] \$ $N e2e 0 '' 'test 1 ($arm)' 'category x-gnome.music' '[]' \"{'category': <'x-gnome.music'>}\" 8000"
  qvm-run -p $Q "$N e2e 0 '' 'test 1 ($arm)' 'category x-gnome.music' '[]' \"{'category': <'x-gnome.music'>}\" 8000 2>&1; echo \"rc=\$?\"" 2>&1 | sed 's/^/      /'
  sleep 0.5
  log "[$arm] \$ $N e2e 0 '' 'test 2 ($arm)' 'plain notification right after' '[]' '{}' 8000"
  qvm-run -p $Q "$N e2e 0 '' 'test 2 ($arm)' 'plain notification right after' '[]' '{}' 8000 2>&1; echo \"rc=\$?\"" 2>&1 | sed 's/^/      /'
  sleep 2; bash fs.sh $S/$arm-fullscreen.png
  log "[$arm] agent journal in $Q:"; qvm-run -p $Q 'journalctl --user -u qubes-notification-agent --no-pager -o cat | tail -8' 2>&1 | sed 's/^/      /'
  log "[$arm] agent after: $(qvm-run -p $Q 'systemctl --user is-active qubes-notification-agent; systemctl --user show -p MainPID,NRestarts --value qubes-notification-agent' | tr '\n' ' ')"
  sleep 1.5
  log "[$arm] regression: normal notification 3 s later"
  qvm-run -p $Q "$N e2e 0 '' 'test 3 ($arm)' 'normal notification' '[]' '{}' 8000 2>&1; echo \"rc=\$?\"" 2>&1 | sed 's/^/      /'
  sleep 2; bash fs.sh $S/$arm-regression-fullscreen.png
  qvm-shutdown --wait $Q
  sleep 9
done
ls -la $S
