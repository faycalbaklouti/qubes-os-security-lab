# sourced by the proof scripts for qubes-core-admin#1025 and #1026
W=/root/e2e/w2d
L=$W/logs
mkdir -p $L
P=e2e-w2d
STORE=$P-backup-store
PASS=$W/pass
STOCK=$W/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
PY=/usr/lib/python3.13/site-packages/qubes
POLICY=/etc/qubes/policy.d/85-admin-backup-restore.policy

run() {
    echo "### $(date -u +%FT%TZ) \$ $*"
    "$@" 2>&1
    local rc=$?
    echo "### exit=$rc"
    echo
    return 0
}

ids() {
    echo "### identity $(date -u +%FT%TZ)"
    run hostname
    run cat /proc/sys/kernel/random/boot_id
    run rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
    run cat /sys/kernel/mm/ksm/run
    run sha256sum $PY/ext/admin.py $PY/ext/gui.py $POLICY
}

mark() {
    sleep 1
    T=$(date '+%F %T')
    sleep 1
}

jqubesd() {
    echo "### \$ journalctl -u qubesd --since '$T' | grep -v pam_unix"
    journalctl -u qubesd --since "$T" --no-pager -o short-iso 2>&1 | grep -v pam_unix
    echo "### KeyError lines: $(journalctl -u qubesd --since "$T" --no-pager | grep -c KeyError)"
    echo
}

jpolicy() {
    echo "### \$ journalctl -u qubes-qrexec-policy-daemon --since '$T' | grep denied"
    journalctl -u qubes-qrexec-policy-daemon --since "$T" --no-pager -o short-iso 2>&1 | grep denied
    echo "### denied lines: $(journalctl -u qubes-qrexec-policy-daemon --since "$T" --no-pager | grep -c denied)"
    echo
}

rmqube() {
    local v
    for v in "$@"; do
        qvm-check -q "$v" 2>/dev/null || continue
        qvm-check -q --running "$v" 2>/dev/null && run qvm-kill "$v"
        run qvm-remove -f "$v"
    done
}

# The lab's dom0 has no logged-in desktop session (lightdm greeter only), so
# nothing starts a GUI daemon for the restore disposable. Start one on :0 for
# each new instance of it, until the caller kills the helper.
guid_for_restore() {
    (
        export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
        last=
        while sleep 1; do
            xid=$(xl domid disp-backup-restore 2>/dev/null) || continue
            [ "$xid" = "$last" ] && continue
            qvm-check -q --running disp-backup-restore 2>/dev/null || continue
            echo "### $(date -u +%FT%TZ) GUI daemon for disp-backup-restore, domain $xid" >> $L/guid-for-restore-dispvm.log
            qvm-start-daemon disp-backup-restore >> $L/guid-for-restore-dispvm.log 2>&1 && last=$xid
        done
    ) &
    GUID_HELPER=$!
}

# Private lab only: remove what an interrupted integration test left behind
# (domains, libvirt definitions and volumes named like the tests' qubes).
clean_test_leftovers() {
    local d lv
    for d in $(xl list | awk 'NR>1 {print $1}' | grep -E '^(test-inst-|disp-backup-restore$)'); do
        run xl destroy "$d"
    done
    for d in $(virsh -c xen:/// list --all --name 2>/dev/null | grep -E '^(test-inst-|disp-backup-restore$)'); do
        run virsh -c xen:/// undefine "$d"
    done
    for lv in $(lvs --noheadings -o vg_name,lv_name 2>/dev/null | awk '$2 ~ /^vm-(test-inst-|disp-backup-restore-)/ {print $1"/"$2}'); do
        run lvremove -f "$lv"
    done
    rm -rf /var/lib/qubes/appvms/test-inst-* /var/lib/qubes/vm-templates/test-inst-* /root/test-backup /var/tmp/test-backup
}

# prestore <directory in the backup store qube> [qvm-backup-restore options]
prestore() {
    local dir=$1 bk
    shift
    bk=$dir/$(qvm-run -p --no-gui $STORE "ls -1 $dir | head -1")
    guid_for_restore
    run timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close "$@" \
        -d $STORE --passphrase-file $PASS "$bk"
    kill $GUID_HELPER 2>/dev/null
    wait $GUID_HELPER 2>/dev/null
    if qvm-check -q disp-backup-restore 2>/dev/null; then
        run qvm-kill disp-backup-restore
        qvm-check -q disp-backup-restore 2>/dev/null && run qvm-remove -f disp-backup-restore
    fi
}

lsq() {
    echo "### \$ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^$P-'"
    qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE 2>&1 | grep "^$P-"
    echo
}

# admin.vm.CreateDisposable called directly, as qvm-run --dispvm does before it
# starts the disposable; prints the new disposable's tags and removes it
create_disposable_tags() {
    echo "### $(date -u +%FT%TZ) \$ python3: app.qubesd_call('$1', 'admin.vm.CreateDisposable')"
    python3 - "$1" <<'PYEOF' 2>&1
import sys
import qubesadmin
app = qubesadmin.Qubes()
try:
    name = app.qubesd_call(sys.argv[1], "admin.vm.CreateDisposable")
except Exception as e:
    print("CreateDisposable failed: %s: %s" % (type(e).__name__, e))
    sys.exit(1)
name = name.decode()
print("created", name)
print("tags:", " ".join(sorted(app.domains[name].tags)))
del app.domains[name]
print("removed", name)
PYEOF
    echo "### exit=$?"
    echo
}

# swap_to <rpm> <note>: install a qubes-core-dom0 package and restart qubesd
swap_to() {
    local rpm=$1 note=$2
    echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-admin-w2d SWAP qubes-core-dom0 $(rpm -q qubes-core-dom0) -> $(basename $rpm) ($note), boot_id $(cat /proc/sys/kernel/random/boot_id)" >> /root/e2e/SWAP.log
    run rpm -Uvh --oldpackage $rpm
    run rpm -q qubes-core-dom0
    run systemctl restart qubesd
    sleep 5
    run systemctl is-active qubesd qubes-qrexec-policy-daemon
    run sha256sum $PY/ext/admin.py $PY/ext/gui.py $POLICY
    run find /etc/qubes/policy.d -name '*.rpm*'
}

# the lab is shared: don't restart qubesd while someone else changes qubes
others_busy() {
    pgrep -af "qvm-create|qvm-clone|qvm-template|qvm-backup|qubes-dom0-update|qvm-remove" | grep -v "$P-" | grep -v pgrep
}
