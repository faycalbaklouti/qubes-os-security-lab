# XL-001 helpers for the lab dom0, sourced by the run scripts. Files live in /root/xl001.
X=/root/xl001

hdr() {
    echo "== $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "== $(rpm -q xen-hypervisor) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
    xl info | grep -E '^(xen_version|xen_extra|xen_changeset|xen_commandline|cc_compiler|nr_cpus|free_memory)'
}

# wait_line FILE REGEX SECONDS: print the first matching line once it appears, fail after SECONDS.
wait_line() {
    local end=$((SECONDS + $3))
    while [ "$SECONDS" -lt "$end" ]; do
        grep -E -m1 "$2" "$1" && return 0
        sleep 0.5
    done
    echo "== no line matching '$2' in $1 within $3 s"
    return 1
}

# dump_key KEY OUT: run one debug key with an empty console ring and save the ring.
dump_key() {
    xl dmesg -c > /dev/null
    xl debug-keys "$1"
    xl dmesg > "$2"
}

# show_dom DOMID FILE: the lines of one domain in a 'q' or 'e' dump.
show_dom() {
    awk -v d="$1:" '
        /General information for domain|VCPU information and callbacks for domain|Event channel information for domain|Notifying guest/ {
            on = ($NF == d)
        }
        on' "$2"
}
