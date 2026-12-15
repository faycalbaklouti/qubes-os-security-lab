#!/bin/bash
# run-t04.sh <tag> <scenario...>: live Global Config General/Updates scenarios (lane EXP-U14-VER-R2).
set -u
TAG=$1; shift
U=/home/user/exp-u14-r2; D=/root/completion-20261212/EXP-U14-VER-R2
CONF=/etc/qubes/qmemman.conf; POL=/etc/qubes/policy.d/50-config-updates.policy
[ -f $D/qmemman.conf.orig ] || cp -a $CONF $D/qmemman.conf.orig
restore_conf() { cp -a $D/qmemman.conf.orig $CONF; }
drv() {
  echo "\$ t04.py $1 $TAG    # as user in the XFCE session on :0"
  timeout 420 $D/u.sh python3 $U/t04.py $1 $TAG 2>&1 | grep -v "Gtk-WARNING\|Gtk-CRITICAL\|GLib-GObject\|^$"
  echo "  (driver exit ${PIPESTATUS[0]})"
}
run() { echo "\$ $*"; "$@" 2>&1 | sed 's/^/  /'; }
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager python3-qubesadmin qubes-core-dom0
echo "$CONF: $(rpm -qf $CONF), $(stat -c '%U:%G %a' $CONF), sha256 $(sha256sum < $D/qmemman.conf.orig | cut -c1-16) (as installed)"
for SC in "$@"; do
  echo; restore_conf
  case $SC in
  mem)
    echo "=== mem: shipped qmemman.conf; change the memory fields in Global Config and Apply"
    drv mem
    run grep -n "^vm-min-mem\|^dom0-mem-boost" $CONF ;;
  mem-commented)
    echo "=== mem-commented: vm-min-mem commented out by the admin (qmemman itself accepts this)"
    sed -i 's/^vm-min-mem/#vm-min-mem/' $CONF
    run grep -n "vm-min-mem = \|dom0-mem-boost = " $CONF
    echo "\$ qubes-global-config    # real tool, as user; 40 s limit"
    timeout 40 $D/u.sh qubes-global-config > $D/gc-commented-$TAG.out 2>&1; RC=$?
    grep -v "Gtk-WARNING\|Gtk-CRITICAL\|^$" $D/gc-commented-$TAG.out | tail -12 | sed 's/^/  /'
    echo "  (exit $RC; 124 means it was still running after 40 s and was stopped)"
    OLDTAG=$TAG; TAG=$TAG-commented; drv mem; TAG=$OLDTAG
    run grep -n "vm-min-mem\|dom0-mem-boost" $CONF
    python3 -c "import configparser,sys; c=configparser.ConfigParser(); c.read('$CONF'); print('  file parses OK:', dict(c['global']))" 2>&1 | tail -1 ;;
  mem-harness)
    echo "=== mem-harness: the installed config writer on a COPY with both keys commented out (no GUI)"
    cp $D/qmemman.conf.orig /tmp/exp-u14-qmemman-copy.conf; sed -i 's/^vm-min-mem/#vm-min-mem/; s/^dom0-mem-boost/#dom0-mem-boost/' /tmp/exp-u14-qmemman-copy.conf
    chmod 666 /tmp/exp-u14-qmemman-copy.conf
    echo "\$ t04h.py /tmp/exp-u14-qmemman-copy.conf    # as user"
    $D/u.sh python3 $U/t04h.py /tmp/exp-u14-qmemman-copy.conf 2>&1 | grep -v "^$"
    rm -f /tmp/exp-u14-qmemman-copy.conf ;;
  mem-ok-fail)
    echo "=== mem-ok-fail: qmemman.conf not writable by the user; press 'Apply Changes and Close'"
    chmod 644 $CONF; run stat -c '%U:%G %a %n' $CONF
    drv mem-ok-fail ;;
  updatevm)
    echo "=== updatevm: change the dom0 update qube and Apply"
    ORIG=$(qubes-prefs updatevm)
    drv updatevm
    qubes-prefs updatevm "$ORIG"; echo "  (updatevm restored to $(qubes-prefs updatevm))" ;;
  checker-exceptions)
    echo "=== checker-exceptions: add a 'check for updates' exception and Apply, then Apply again (qubes-issues#8753)"
    qvm-features --unset e2e-u14-c service.qubes-update-check 2>/dev/null
    drv checker-exceptions
    run qvm-features e2e-u14-c service.qubes-update-check
    qvm-features --unset e2e-u14-c service.qubes-update-check 2>/dev/null ;;
  checker-exceptions-none)
    echo "=== checker-exceptions-none: no 'check for updates' exception exists at start; add one and Apply, then Apply again (qubes-issues#8753)"
    F=service.qubes-update-check; SAVED=$D/update-check-features.saved; : > $SAVED
    for q in $(qvm-ls --raw-list); do
      [ "$q" = dom0 ] && continue
      if qvm-features $q | grep -q "^$F "; then echo "$q|$(qvm-features $q $F)" >> $SAVED; qvm-features --unset $q $F; fi
    done
    echo "  lab-only: $F was set for [$(cut -d'|' -f1 $SAVED | tr '\n' ' ')]; unset for this scenario and put back afterwards"
    OLDTAG=$TAG; TAG=$TAG-none; drv checker-exceptions; TAG=$OLDTAG
    run qvm-features e2e-u14-c service.qubes-update-check
    qvm-features --unset e2e-u14-c $F 2>/dev/null
    while IFS='|' read -r q v; do qvm-features $q $F "$v"; done < $SAVED
    echo "  $F put back for [$(for q in $(cut -d'|' -f1 $SAVED); do echo -n "$q=\"$(qvm-features $q $F)\" "; done)]" ;;
  checker-remove)
    echo "=== checker-remove: remove an existing 'check for updates' exception and Apply (normal use)"
    run qvm-features e2e-u14-c service.qubes-update-check ''
    drv checker-remove
    echo "\$ qvm-features e2e-u14-c | grep -c service.qubes-update-check"; qvm-features e2e-u14-c | grep -c service.qubes-update-check | sed 's/^/  /'
    qvm-features --unset e2e-u14-c service.qubes-update-check 2>/dev/null ;;
  updatevm-reset)
    echo "=== updatevm-reset: change the dom0 update qube, Apply; pick another qube, press Reset (normal use)"
    ORIG=$(qubes-prefs updatevm)
    drv updatevm-reset
    qubes-prefs updatevm "$ORIG"; echo "  (updatevm restored to $(qubes-prefs updatevm))" ;;
  proxy)
    echo "=== proxy: system without Whonix; add one update-proxy exception and Apply"
    rm -f $POL
    run qvm-ls --raw-list --tags anon-gateway --tags whonix-updatevm
    drv proxy
    echo "\$ cat $POL"; sed 's/^/  /' $POL
    drv proxy-reopen
    rm -f $POL ;;
  esac
done
restore_conf
echo "  ($CONF restored: sha256 $(sha256sum < $CONF | cut -c1-16), $(stat -c '%U:%G %a' $CONF))"
