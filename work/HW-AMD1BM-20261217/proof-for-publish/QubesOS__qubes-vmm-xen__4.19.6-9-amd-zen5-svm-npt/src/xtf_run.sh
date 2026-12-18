#!/bin/bash
set -u
X=<lab>/xtf
tag=${1:?tag}
hvm_mode=${2:-stubdom}
O=<lab>/xtf-out/$tag
mkdir -p "$O/cfg"
{
    echo "tag=$tag hvm_mode=$hvm_mode date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q xen-hypervisor xen-runtime xen-hvm-stubdom-linux 2>&1
    xl info | grep -E '^(xen_version|xen_commandline|virt_caps|build_id)'
    xl dmesg | grep -E 'CPU Vendor|SVM|NPT|AMD-Vi|HAP'
} > "$O/meta.txt" 2>&1
python3 - "$X" > "$O/list.txt" <<'PY'
import glob, json, os, sys
X = sys.argv[1]
for p in sorted(glob.glob(f"{X}/tests/*/info.json")):
    d = json.load(open(p))
    if d["category"] not in ("functional", "xsa", "special"):
        continue
    only = os.environ.get("XTF_ONLY", "")
    if only and d["name"] not in only.split(","):
        continue
    for e in d["environments"]:
        for v in d.get("variations") or [""]:
            print(f"{d['name']} {e} {v}")
PY
while read -r name env var; do
    t=test-$env-$name${var:+~$var}
    dom=xtf-$env-$name${var:+-$var}
    src=$X/tests/$name/$t.cfg
    cfg=$O/cfg/$t.cfg
    sed -e "s/^name=.*/name=\"$dom\"/" "$src" > "$cfg"
    case $env in
    hvm*)
        if [ "$hvm_mode" = pvh ]; then
            sed -i -e 's/^type=.*/type="pvh"/' -e '/^builder=/d' -e 's/^firmware_override=/kernel=/' "$cfg"
        else
            printf 'device_model_version="qemu-xen"\ndevice_model_stubdomain_override=1\n' >> "$cfg"
        fi ;;
    esac
    log=/var/log/xen/console/guest-$dom.log
    rm -f "$log"
    start=$(date +%s.%N)
    xl create "$cfg" > "$O/$t.create" 2>&1 || echo "XTF_CREATE_FAILED" >> "$O/$t.create"
    i=0
    while [ $i -lt 120 ]; do
        grep -q "Test result:" "$log" 2>/dev/null && break
        xl list "$dom" > /dev/null 2>&1 || break
        sleep 0.5
        i=$((i + 1))
    done
    end=$(date +%s.%N)
    xl destroy "$dom" > /dev/null 2>&1
    cp "$log" "$O/$t.console" 2>/dev/null || : > "$O/$t.console"
    res=$(grep -a -o "Test result: [A-Z]*.*" "$O/$t.console" | tail -1)
    [ -n "$res" ] || res="Test result: NO_RESULT ($(tail -c 200 "$O/$t.create" | tr '\n' ' '))"
    printf 'XTF %s %s%s %.1fs %s\n' "$name" "$env" "${var:+~$var}" "$(awk -v a="$start" -v b="$end" 'BEGIN{print b-a}')" "$res"
done < "$O/list.txt" | tee "$O/results.txt"
xl dmesg > "$O/xl-dmesg-after.txt"
echo "XTF_DONE $(grep -c . "$O/results.txt") tests"
