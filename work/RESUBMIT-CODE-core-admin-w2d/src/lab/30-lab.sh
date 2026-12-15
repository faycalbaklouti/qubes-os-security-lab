#!/bin/bash
# Steps of the dom0 home backup scenario (QubesOS/qubes-issues#8867), as root
# in the private lab's dom0.
# usage: 30-lab.sh <env|fixture MODE|info ARM|backup ARM CASE|restore ARM CASE|nodom0 ARM|integ ARM|mutant|cleanup>
D=/root/e2e/w2d
U=user
H=/home/user
IMM=$H/.config/xfce4/desktop/icons.screen0-1024x768.rc
BK=/var/tmp/bk8867
PASS=/var/tmp/bk8867-pass.txt
QUBE=bk8867-work
ts() { date -u +%FT%TZ; }
run() { echo "### $(ts) \$ $*"; "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
asuser() { echo "### $(ts) [as $U] \$ $*"; runuser -u $U -- env HOME=$H "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
hdr() {
    T0=$(date +%s)
    echo "===== $1 | $(ts) | boot_id $(cat /proc/sys/kernel/random/boot_id) | $(rpm -q qubes-core-dom0) | backup.py sha256 $(sha256sum /usr/lib/python3*/site-packages/qubes/backup.py | cut -c1-16)"
}
show() {
    echo "--- files in $H (owner:group mode type name):"
    stat -c '%U:%G %a %F %N' $H/bk8867-ordinary.txt $H/bk8867-link $H/bk8867-root-owned.txt $H/bk8867-root-dir $H/bk8867-root-dir/inner.txt $IMM 2>&1
    [ -e $IMM ] && lsattr $IMM
    true
}
unfixture() {
    [ -e $IMM ] && chattr -i $IMM
    rm -rf $H/bk8867-ordinary.txt $H/bk8867-link $H/bk8867-root-owned.txt $H/bk8867-root-dir $IMM
}
fixture() {
    unfixture
    runuser -u $U -- sh -c "echo ordinary > $H/bk8867-ordinary.txt && ln -s bk8867-ordinary.txt $H/bk8867-link"
    echo root-owned > $H/bk8867-root-owned.txt
    chmod 600 $H/bk8867-root-owned.txt
    mkdir $H/bk8867-root-dir
    echo inner > $H/bk8867-root-dir/inner.txt
    if [ "$1" = with-immutable ]; then
        runuser -u $U -- sh -c "mkdir -p $(dirname $IMM) && echo icons > $IMM"
        chattr +i $IMM
    fi
    echo "fixture $1 created"
    show
}
journal() {
    echo "--- qubesd journal since the call:"
    journalctl -u qubesd --since "@$T0" --no-pager -o cat | grep -E -A3 'Traceback|chown|CalledProcessError' | tail -25
}
case "$1" in
env)
    hdr env
    run uname -r
    run cat /etc/qubes-release
    run sh -c "xl info | grep -E '^xen_(version|extra)'"
    run rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-manager coreutils tar
    run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
    run sh -c 'ps -o user,pid,cmd -p $(systemctl show qubesd -p MainPID --value)'
    run id $U
    run getent group qubes
    run cat /sys/kernel/mm/ksm/run
    ;;
fixture)
    fixture "$2"
    ;;
info)
    hdr "backup summary (admin.backup.Info), arm $2"
    install -d -o $U -m 755 $BK
    echo qubes8867 > $PASS
    chown $U $PASS
    echo "--- before:"; show
    install -m 644 $D/info_as_manager.py /var/tmp/bk8867-info_as_manager.py
    asuser python3 /var/tmp/bk8867-info_as_manager.py
    echo "--- after:"; show
    journal
    ;;
backup)
    hdr "qvm-backup of dom0, arm $2, case $3"
    install -d -o $U -m 755 $BK
    echo qubes8867 > $PASS
    chown $U $PASS
    rm -f $BK/qubes-*
    echo "--- before:"; show
    asuser timeout 900 qvm-backup --yes --passphrase-file $PASS $BK dom0
    echo "--- after:"; show
    ls -la $BK
    journal
    ;;
restore)
    hdr "qvm-backup-restore of dom0 home, arm $2, case $3"
    f=$(ls -t $BK/qubes-* 2>/dev/null | grep -v in-progress | head -1)
    [ -n "$f" ] || { echo "no backup file to restore"; exit 1; }
    before=$(ls -d $H/home-restore-* 2>/dev/null)
    echo y | asuser timeout 900 qvm-backup-restore --passphrase-file $PASS "$f"
    new=$(comm -13 <(echo "$before" | sort) <(ls -d $H/home-restore-* 2>/dev/null | sort))
    echo "new restore dir: $new"
    R=$new/dom0-home/$U
    echo "--- restored copies (owner:group mode type name):"
    stat -c '%U:%G %a %F %N' $R/bk8867-ordinary.txt $R/bk8867-link $R/bk8867-root-owned.txt $R/bk8867-root-dir $R/bk8867-root-dir/inner.txt $R/.config/xfce4/desktop/icons.screen0-1024x768.rc 2>&1
    echo "--- content (original against restored):"
    for p in bk8867-ordinary.txt bk8867-root-owned.txt bk8867-root-dir/inner.txt; do
        cmp $H/$p $R/$p && echo "same: $p"
    done
    [ -e $R/.config/xfce4/desktop/icons.screen0-1024x768.rc ] && lsattr $R/.config/xfce4/desktop/icons.screen0-1024x768.rc
    echo "--- files in the restored tree not owned by $U:"
    find "$new" ! -user $U | head
    echo "(end)"
    [ -n "$new" ] && rm -rf "$new"
    rm -f "$f"
    ;;
nodom0)
    hdr "backup and restore of a qube without dom0, arm $2"
    install -d -o $U -m 755 $BK
    echo qubes8867 > $PASS
    chown $U $PASS
    rm -f $BK/qubes-*
    qvm-check -q $QUBE 2>/dev/null && qvm-remove -f $QUBE
    run qvm-create -l red $QUBE
    asuser timeout 900 qvm-backup --yes --passphrase-file $PASS $BK $QUBE
    f=$(ls -t $BK/qubes-* | head -1)
    ls -la $BK
    run qvm-remove -f $QUBE
    echo y | asuser timeout 900 qvm-backup-restore --passphrase-file $PASS "$f"
    run qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL $QUBE
    run qvm-remove -f $QUBE
    rm -f "$f"
    ;;
integ)
    hdr "integration tests, arm $2"
    unfixture
    run sha256sum $D/tests/backup_rev.py
    run systemctl stop qubesd
    cd $D/tests && run env HOME=/root timeout 3000 python3 $D/run_integ_30.py test_100_backup_dom0_no_restore \
        test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file 2>&1 | grep -v -E '^\s*$'
    run systemctl start qubesd
    sleep 3
    run systemctl is-active qubesd
    echo "--- leftovers:"
    ls -d $H/home-restore-* $H/test-inst-* /var/tmp/test-backup 2>&1 | head
    ;;
mutant)
    hdr "test_102 with restore's own chown disabled"
    unfixture
    R=$(python3 -c 'import qubesadmin.backup.restore as r; print(r.__file__)')
    cp -a $R $D/restore.py.orig
    run sha256sum $R
    python3 - "$R" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old = "retcode = subprocess.call(['sudo', 'chown', '-R',"
assert s.count(old) == 1, "pattern not found"
open(p, "w").write(s.replace(old, "retcode = 0 and subprocess.call(['sudo', 'chown', '-R',"))
print("restore no longer changes the owner of home-restore-*")
PY
    run systemctl stop qubesd
    cd $D/tests && run env HOME=/root timeout 1800 python3 $D/run_integ_30.py test_102_backup_dom0_root_owned_file 2>&1 | grep -v -E '^\s*$'
    cp -a $D/restore.py.orig $R
    run sha256sum $R
    run systemctl start qubesd
    sleep 3
    run systemctl is-active qubesd
    echo "--- leftovers:"
    ls -d $H/home-restore-* $H/test-inst-* /var/tmp/test-backup 2>&1 | head
    rm -rf $H/home-restore-* /var/tmp/test-backup
    ;;
cleanup)
    unfixture
    rm -rf $BK $PASS /var/tmp/bk8867-info_as_manager.py /etc/qubes/backup/qubes-manager-backup-tmp.conf $H/home-restore-*
    qvm-check -q $QUBE 2>/dev/null && qvm-remove -f $QUBE
    ls -d $H/home-restore-* $H/bk8867-* 2>&1 | head
    echo cleanup done
    ;;
*)
    echo "unknown: $1"
    exit 2
    ;;
esac
