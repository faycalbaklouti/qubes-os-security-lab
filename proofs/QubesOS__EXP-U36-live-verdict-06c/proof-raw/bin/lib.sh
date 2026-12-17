L=/root/e2e/EXP-U36-VER-GPT2
H=$L/bin
mkdir -p "$L"

hdr() {
    echo "# $1"
    echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
    head -1 /etc/qubes-release
    rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure 2>&1 | tr '\n' ' '
    echo
}

run() {
    echo "\$ $*"
    "$@" 2>&1
    local rc=$?
    echo "(rc=$rc)"
    return $rc
}

mark() {
    date +%s
}

st() {
    echo "STATE [$2] $1 power=$(qvm-ls --raw-data --fields STATE "$1" 2>&1) xid=$(xl domid "$1" 2>/dev/null || echo none)"
    qvm-prefs "$1" 2>&1 | grep -E '^(template|active_template|default_dispvm|netvm|template_for_dispvms|shutdown_timeout) ' | sed 's/^/    prefs: /'
    echo "    tags: $(qvm-tags "$1" list 2>&1 | grep -v '^created-by-' | tr '\n' ' ')"
    echo "    features: $(qvm-features "$1" 2>&1 | tr -s ' ' | tr '\n' ';')"
}

g() {
    echo "[$1 as $2]\$ $3"
    qvm-run -p --no-gui --no-autostart -u "$2" "$1" "$3" 2>&1
    echo "(rc=$?)"
}

gcall() {
    g "$1" user "printf '%s' '${5-}' | timeout $4 qrexec-client-vm $2 $3; echo guest_rc=\$?"
}

ident() {
    g "$1" root "cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null"
    run qvm-volume info "$1:root" source
}

push() {
    qvm-run -p --no-gui --no-autostart -u user "$1" "cat > /tmp/$2" < "$H/$2"
    echo "copied $2 to $1:/tmp/$2 (rc=$?)"
}

up() {
    run qvm-start "$1"
    local i
    for i in $(seq 1 60); do
        if qvm-run -p --no-gui --no-autostart "$1" true >/dev/null 2>&1; then
            echo "UP $1 xid=$(xl domid "$1")"
            return 0
        fi
        sleep 5
    done
    echo "NOT UP $1 after 300 s"
    return 1
}

down() {
    run qvm-shutdown --wait --timeout 180 "$1"
}

jpol() {
    journalctl -u qubes-qrexec-policy-daemon --since "@$1" --no-pager -o short-iso 2>&1 | grep -E -- "${2:-.}" | tail -40
}

jqd() {
    journalctl -u qubesd --since "@$1" --no-pager -o short-iso 2>&1 | grep -E -- "${2:-.}" | tail -60
}

dispvms() {
    qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | awk -F'|' '$2 == "DispVM"'
}

matrix01() {
    python3 "$H/pol.py" \
        "$1" @default qubes.GetDate \
        "$1" e2e-u36v-peer qubes.OpenURL \
        "$1" e2e-u36v-peer qubes.OpenInVM \
        "$1" e2e-u36v-peer qubes.StartApp \
        "$1" @dispvm qubes.OpenURL \
        "$1" sys-whonix sdwdate-gui.ConnectCheck \
        "$1" sys-whonix sdwdate-gui.Connect \
        "$1" sys-whonix whonix.NewStatus
}

calls01() {
    gcall "$1" @default qubes.GetDate 30
    gcall "$1" sys-whonix sdwdate-gui.ConnectCheck 20
    gcall "$1" sys-whonix sdwdate-gui.Connect 8
    gcall "$1" sys-whonix whonix.NewStatus 8
}

busy() {
    pgrep -af 'qvm-(create|clone|start|template|backup|remove)|qubes-dom0-update' | grep -v pgrep
    dmsetup info -c -o name,attr | awk '$2 ~ /s/'
}

quiet_check() {
    echo "QUIET_CHECK $(date -u +%FT%TZ)"
    echo "  other management commands and suspended device-mapper devices:"
    busy | sed 's/^/    /'
    echo "  /root/e2e/LOCK holders:"
    fuser -v /root/e2e/LOCK 2>&1 | tail -n +2 | sed 's/^/    /'
}

quiet_wait() {
    local i
    for i in $(seq 1 90); do
        [ -z "$(busy)" ] && return 0
        sleep 10
    done
    return 1
}

locked() {
    local what=$1
    shift
    if ! quiet_wait; then
        echo "LOCKED_STEP_SKIPPED [$what]: other management work kept running for 15 min"
        quiet_check
        return 1
    fi
    (
        flock 9
        echo "$(date -u +%FT%TZ) EXP-U36-VER-GPT2 START: $what (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent))" >> /root/e2e/SWAP.log
        quiet_check
        "$@"
        quiet_check
        echo "$(date -u +%FT%TZ) EXP-U36-VER-GPT2 END: $what" >> /root/e2e/SWAP.log
    ) 9>/root/e2e/LOCK
}

qubesd_restart() {
    local t i s
    t=$(mark)
    run systemctl restart qubesd
    for i in $(seq 1 90); do
        s=$(systemctl is-active qubesd)
        if [ "$s" = active ] || [ "$s" = failed ]; then
            break
        fi
        sleep 2
    done
    echo "QUBESD_AFTER_RESTART [$1]: $(systemctl is-active qubesd); $(systemctl show -p NRestarts -p Result -p ActiveState qubesd | tr '\n' ' ')"
    jqd "$t" 'QubesPropertyValueError|template for disposable|Failed with result|Start request repeated|Started|Traceback|Error'
}
