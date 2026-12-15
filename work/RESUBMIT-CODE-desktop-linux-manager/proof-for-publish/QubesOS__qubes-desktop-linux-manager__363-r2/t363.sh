#!/bin/bash
source /root/e2e/rcdlm/common.sh
S=$W/shots/363
mkdir -p $S
INF=test-template-inf
OK=test-template-ok
hdr "qubes-desktop-linux-manager#363 revision 5d114996 (same production line as f2d8ba56), backported onto v4.3.26 as 9420bf85"
echo "   this dom0's host name is $(hostname); the update GUI runs in its own UTS namespace with the host name dom0, as on a default install (qubesadmin falls back to the host name to find dom0)"
note "START: throwaway templates $INF and $OK (clones of fedora-44-xfce, no netvm; a sitecustomize hook makes the update agent print a progress sequence and exit with 100); $PKG official 4.3.26 -> 4.3.26-1.pr363 test build -> official (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "   official RPM: $(rpm -qp --qf '%{SHA256HEADER}' $OFFICIAL 2>/dev/null), installed: $(rpm -q --qf '%{SHA256HEADER}' $PKG)"
screen_unlock
for q in $INF $OK; do
  qvm-clone -q fedora-44-xfce $q
  qvm-prefs $q netvm ''
done
for q in $INF $OK; do
  qvm-start -q $q
  site=$(qvm-run -p -u root $q "python3 -c 'import os, site; print([p for p in site.getsitepackages() if os.path.isdir(p)][0])'")
  qvm-run -p -u root $q "cat > $site/sitecustomize.py" < $W/progress_hook.py
  echo "   $q: hook installed as $site/sitecustomize.py ($(qvm-run -p -u root $q "wc -c < $site/sitecustomize.py") bytes)"
done
printf '10.0\ninf\n50.0\n100.0\n<EOF>\n' | qvm-run -p -u root $INF 'cat > /etc/progress-script'
printf '25.0\n50.0\n75.0\n100.0\n<EOF>\n' | qvm-run -p -u root $OK 'cat > /etc/progress-script'
for q in $INF $OK; do
  echo "   $q makes the update agent report: $(qvm-run -p -u root $q 'tr "\n" " " < /etc/progress-script')"
done
qvm-shutdown --wait $INF $OK

run_gui() {
  local build=$1 run=$2 targets=$3 log=$W/logs/363-$1-$2-gui.log P r started=0 i win
  unshare --uts sh -c "hostname dom0; exec runuser -u user -- env $UENV qubes-update-gui --targets $targets --force-update" > "$log" 2>&1 &
  P=$!
  for i in $(seq 1 120); do
    sleep 2
    r=""
    for q in ${targets//,/ }; do qvm-check -q --running $q 2>/dev/null && r="$r $q"; done
    [ -n "$r" ] && started=1
    [ $started = 1 ] && [ -z "$r" ] && break
  done
  sleep 8
  win=$(asuser timeout 5 xdotool search --onlyvisible --name "Qubes OS Update" | head -1)
  asuser timeout 5 xdotool windowactivate "$win" 2> /dev/null
  sleep 1
  shot $S/363-$build-$run.png
  echo "   $run run ($targets): templates started and halted again: $started, update GUI still open: $(kill -0 $P 2> /dev/null && echo yes || echo no)"
  grep -E "Traceback|Error|Exception|Warning" "$log" | cut -c1-200 | head -8 | sed 's/^/   GUI log: /'
  kill $P 2> /dev/null
  sleep 1
  pkill -u user -f qubes-update-gui
  wait $P 2> /dev/null
  qvm-shutdown --wait $INF $OK 2> /dev/null
}

for build in official patched official-again; do
  echo
  echo "######## $build"
  case $build in
    patched) install_rpm $W/rpms/qubes-desktop-linux-manager-4.3.26-1.pr363.fc41.noarch.rpm ;;
    *) install_rpm $OFFICIAL ;;
  esac
  echo "   handle_err_line: $(grep -E 'except (\(ValueError, OverflowError\)|ValueError):' /usr/lib/python3*/site-packages/qui/updater/progress_page.py | head -1 | xargs)"
  run_gui $build mixed $INF,$OK
  run_gui $build normal $OK
done
echo
echo "######## end"
rpm -V $PKG && echo "   rpm -V $PKG: clean"
for q in $INF $OK; do qvm-remove -f $q > /dev/null && echo "   $q removed"; done
screen_restore
note "END: $PKG official 4.3.26 restored (rpm -V clean), throwaway templates $INF and $OK removed"
