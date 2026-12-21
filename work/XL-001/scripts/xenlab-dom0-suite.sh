#!/bin/bash
set -u
TAG="${1:-run1}"
OUT="/root/xl001-logs/$TAG"
CFG="/root/xl001-cfg"
mkdir -p "$OUT" "$CFG"
rm -f /var/log/xen/console/guest-xl001-*.log

wait_log() {
    local f="$1" pat="$2" sec="$3"
    local end=$((SECONDS + sec))
    while [ "$SECONDS" -lt "$end" ]; do
        if [ -f "$f" ] && grep -E -q "$pat" "$f"; then
            return 0
        fi
        sleep 0.25
    done
    echo "== TIMEOUT waiting for '$pat' in $f after ${sec}s"
    return 1
}

wait_gone() {
    local name="$1" sec="$2"
    local end=$((SECONDS + sec))
    while [ "$SECONDS" -lt "$end" ]; do
        xl domid "$name" >/dev/null 2>&1 || return 0
        sleep 0.25
    done
    return 1
}

dump_key() {
    local key="$1" out="$2"
    xl dmesg -c >/dev/null
    xl debug-keys "$key"
    sleep 0.3
    xl dmesg > "$out"
}

show_dom() {
    awk -v d="$1:" '
        /General information for domain|VCPU information and callbacks for domain|Event channel information for domain|Notifying guest/ {
            on = ($NF == d)
        }
        on' "$2"
}

seed_xs() {
    local domid="$1" val="$2"
    xenstore-write "/local/domain/$domid/data/xl001" "$val"
    xenstore-chmod "/local/domain/$domid/data/xl001" "n0" "r$domid"
}

exec > >(tee "$OUT/suite.log") 2>&1

echo "=== ENV HEADER ($TAG) ==="
echo "utc=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo absent)"
uname -a
xl info | grep -E '^(xen_version|xen_extra|xen_commandline|xen_scheduler|cc_compiler|virt_caps|nr_cpus|total_memory|free_memory|build_id)'
xl list

echo ""
echo "=== 1. NORMAL-USE CHECKS ==="
for t in test-pv64-example test-hvm32-example test-hvm64-example; do
    echo "--- xtf-runner $t ---"
    /opt/xtf/xtf-runner --results-mode=logfile "$t"
    echo "exit=$?"
done

cat > "$CFG/xl001-pvh-example.cfg" <<'EOF'
name = "xl001-pvh-example"
type = "pvh"
kernel = "/opt/xtf/tests/example/test-hvm32-example"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
echo "--- pvh example ---"
xl create -p "$CFG/xl001-pvh-example.cfg"
xl unpause xl001-pvh-example
wait_log /var/log/xen/console/guest-xl001-pvh-example.log 'Test result:' 30
wait_gone xl001-pvh-example 10 || xl destroy xl001-pvh-example
cat /var/log/xen/console/guest-xl001-pvh-example.log
cp /var/log/xen/console/guest-xl001-pvh-example.log "$OUT/"

cat > "$CFG/xl001-pvnorm.cfg" <<'EOF'
name = "xl001-pvnorm"
type = "pv"
kernel = "/opt/xtf/tests/xl001-pvnorm/test-pv64-xl001-pvnorm"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
echo "--- pv64 normal VCPUOP_initialise(1) ---"
xl create -p "$CFG/xl001-pvnorm.cfg"
pvnorm_id=$(xl domid xl001-pvnorm)
echo "xl001-pvnorm domid=$pvnorm_id"
xl unpause xl001-pvnorm
wait_log /var/log/xen/console/guest-xl001-pvnorm.log 'Test result:' 30
wait_gone xl001-pvnorm 10 || xl destroy xl001-pvnorm
sleep 1
cat /var/log/xen/console/guest-xl001-pvnorm.log
cp /var/log/xen/console/guest-xl001-pvnorm.log "$OUT/"
dump_key q "$OUT/pvnorm.q"
show_dom "$pvnorm_id" "$OUT/pvnorm.q" | grep -E 'General information|refcnt=|nr_pages=|DomPage|dying' || echo "(domain $pvnorm_id not in q dump)"

echo ""
echo "=== 2. X44-0003-02: xl001-gtleak CONTROL (n=1) ==="
cat > "$CFG/xl001-gtleak-ctrl.cfg" <<'EOF'
name = "xl001-gtleak-ctrl"
type = "pv"
kernel = "/opt/xtf/tests/xl001-gtleak/test-pv64-xl001-gtleak"
extra = "n=1"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
echo "free_memory_before=$(xl info free_memory) MiB"
xl create -p "$CFG/xl001-gtleak-ctrl.cfg"
domid=$(xl domid xl001-gtleak-ctrl)
echo "xl001-gtleak-ctrl domid=$domid"
xl unpause xl001-gtleak-ctrl
wait_log /var/log/xen/console/guest-xl001-gtleak-ctrl.log 'Test result:' 30
wait_gone xl001-gtleak-ctrl 10 || xl destroy xl001-gtleak-ctrl
sleep 1
cat /var/log/xen/console/guest-xl001-gtleak-ctrl.log
cp /var/log/xen/console/guest-xl001-gtleak-ctrl.log "$OUT/"
echo "--- xl list after gtleak-ctrl ---"
xl list
dump_key q "$OUT/gtleak-ctrl.q"
echo "--- debug-key q for domid $domid ---"
show_dom "$domid" "$OUT/gtleak-ctrl.q" | grep -E 'General information|refcnt=|nr_pages=|DomPage|dying' || echo "(domain $domid not in q dump)"
echo "free_memory_after=$(xl info free_memory) MiB"

echo ""
echo "=== 3. X44-0003-02: xl001-gtleak LEAD (n=4) ==="
cat > "$CFG/xl001-gtleak-lead.cfg" <<'EOF'
name = "xl001-gtleak-lead"
type = "pv"
kernel = "/opt/xtf/tests/xl001-gtleak/test-pv64-xl001-gtleak"
extra = "n=4"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
echo "free_memory_before=$(xl info free_memory) MiB"
xl create -p "$CFG/xl001-gtleak-lead.cfg"
domid=$(xl domid xl001-gtleak-lead)
echo "xl001-gtleak-lead domid=$domid"
xl unpause xl001-gtleak-lead
wait_log /var/log/xen/console/guest-xl001-gtleak-lead.log 'Test result:' 30
sleep 2
xl domid xl001-gtleak-lead >/dev/null 2>&1 && xl destroy xl001-gtleak-lead || true
sleep 2
cat /var/log/xen/console/guest-xl001-gtleak-lead.log
cp /var/log/xen/console/guest-xl001-gtleak-lead.log "$OUT/"
echo "--- xl list after gtleak-lead ---"
xl list
dump_key q "$OUT/gtleak-lead.q"
echo "--- debug-key q for domid $domid ---"
show_dom "$domid" "$OUT/gtleak-lead.q" | grep -E 'General information|refcnt=|nr_pages=|DomPage|dying' || echo "(domain $domid not in q dump)"
echo "free_memory_after=$(xl info free_memory) MiB"

echo ""
echo "=== 4. X44-0004-01 & V-001B-04: xl001-dummy-b + xl001-dummy-a (33 vCPUs PVH) ==="
cat > "$CFG/xl001-dummy-b.cfg" <<'EOF'
name = "xl001-dummy-b"
type = "pvh"
kernel = "/opt/xtf/tests/xl001-dummy-b/test-hvm32-xl001-dummy-b"
memory = 32
vcpus = 33
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
cat > "$CFG/xl001-dummy-a.cfg" <<'EOF'
name = "xl001-dummy-a"
type = "pvh"
kernel = "/opt/xtf/tests/xl001-dummy-a/test-hvm32-xl001-dummy-a"
memory = 32
vcpus = 33
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
xl create -p "$CFG/xl001-dummy-b.cfg"
b=$(xl domid xl001-dummy-b)
seed_xs "$b" wait
echo "B domid=$b"
xl unpause xl001-dummy-b
wait_log /var/log/xen/console/guest-xl001-dummy-b.log 'B: READY' 60 || { cat /var/log/xen/console/guest-xl001-dummy-b.log 2>&1; xl destroy xl001-dummy-b || true; exit 1; }
echo "--- debug keys BEFORE A ---"
dump_key q "$OUT/dummy-before.q"
dump_key e "$OUT/dummy-before.e"
show_dom "$b" "$OUT/dummy-before.q" | grep -E 'General information|VCPU(0|32):'
show_dom "$b" "$OUT/dummy-before.e" | grep -E 'Event channel|port \[|^\(XEN\).*(   [123] |  3[12] )'

echo "--- start A ---"
xl create -p "$CFG/xl001-dummy-a.cfg"
a=$(xl domid xl001-dummy-a)
echo "A domid=$a"
xl unpause xl001-dummy-a
wait_log /var/log/xen/console/guest-xl001-dummy-a.log 'Test result:' 30
wait_gone xl001-dummy-a 10 || xl destroy xl001-dummy-a
cat /var/log/xen/console/guest-xl001-dummy-a.log
cp /var/log/xen/console/guest-xl001-dummy-a.log "$OUT/"

wait_log /var/log/xen/console/guest-xl001-dummy-b.log 'B: phase 2 done' 60 || true
echo "--- debug keys AFTER A ---"
dump_key q "$OUT/dummy-after.q"
dump_key e "$OUT/dummy-after.e"
show_dom "$b" "$OUT/dummy-after.q" | grep -E 'General information|VCPU(0|32):'
show_dom "$b" "$OUT/dummy-after.e" | grep -E 'Event channel|port \[|^\(XEN\).*(   [123] |  3[12] )'

xenstore-write "/local/domain/$b/data/xl001" done
wait_log /var/log/xen/console/guest-xl001-dummy-b.log 'Test result:' 20 || true
wait_gone xl001-dummy-b 10 || xl destroy xl001-dummy-b
cat /var/log/xen/console/guest-xl001-dummy-b.log
cp /var/log/xen/console/guest-xl001-dummy-b.log "$OUT/"
xl list

echo ""
echo "=== 4b. X44-0004-01 & V-001B-04 NORMAL-USE CONTROL: xl001-dummy-ctrl (33 vCPUs PVH, registered vcpu_info, after A poisoned dummy_vcpu_info) ==="
cat > "$CFG/xl001-dummy-ctrl.cfg" <<'EOF'
name = "xl001-dummy-ctrl"
type = "pvh"
kernel = "/opt/xtf/tests/xl001-dummy-ctrl/test-hvm32-xl001-dummy-ctrl"
memory = 32
vcpus = 33
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
xl create -p "$CFG/xl001-dummy-ctrl.cfg"
c=$(xl domid xl001-dummy-ctrl)
echo "CTRL domid=$c"
xl unpause xl001-dummy-ctrl
wait_log /var/log/xen/console/guest-xl001-dummy-ctrl.log 'Test result:' 60 || true
wait_gone xl001-dummy-ctrl 10 || xl destroy xl001-dummy-ctrl
cat /var/log/xen/console/guest-xl001-dummy-ctrl.log
cp /var/log/xen/console/guest-xl001-dummy-ctrl.log "$OUT/"

echo ""
echo "=== 5a. X44-0003-01: xl001-oldgt CONTROL ==="
cat > "$CFG/xl001-oldgt-ctrl.cfg" <<'EOF'
name = "xl001-oldgt-ctrl"
type = "pv"
kernel = "/opt/xtf/tests/xl001-oldgt/test-pv64-xl001-oldgt"
extra = "control"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
xl create -p "$CFG/xl001-oldgt-ctrl.cfg"
domid=$(xl domid xl001-oldgt-ctrl)
seed_xs "$domid" wait
echo "xl001-oldgt-ctrl domid=$domid"
xl unpause xl001-oldgt-ctrl
wait_log /var/log/xen/console/guest-xl001-oldgt-ctrl.log 'waiting for dom0 to write data/xl001|Test result:' 30
xenstore-write "/local/domain/$domid/data/xl001" go
wait_log /var/log/xen/console/guest-xl001-oldgt-ctrl.log 'Test result:' 30
wait_gone xl001-oldgt-ctrl 10 || xl destroy xl001-oldgt-ctrl
sleep 1
cat /var/log/xen/console/guest-xl001-oldgt-ctrl.log
cp /var/log/xen/console/guest-xl001-oldgt-ctrl.log "$OUT/"
echo "--- xl list after oldgt-ctrl ---"
xl list
dump_key q "$OUT/oldgt-ctrl.q"
show_dom "$domid" "$OUT/oldgt-ctrl.q" | grep -E 'General information|refcnt=|nr_pages=|dying' || echo "(domain $domid not in q dump)"

echo ""
echo "=== 5b. X44-0003-01: xl001-oldgt LEAD (paused at data/xl001 before destroy) ==="
cat > "$CFG/xl001-oldgt-lead.cfg" <<'EOF'
name = "xl001-oldgt-lead"
type = "pv"
kernel = "/opt/xtf/tests/xl001-oldgt/test-pv64-xl001-oldgt"
extra = "lead"
memory = 32
vcpus = 2
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
EOF
xl create -p "$CFG/xl001-oldgt-lead.cfg"
domid=$(xl domid xl001-oldgt-lead)
seed_xs "$domid" wait
echo "$domid" > "$OUT/oldgt-lead.domid"
echo "xl001-oldgt-lead domid=$domid"
xl unpause xl001-oldgt-lead
wait_log /var/log/xen/console/guest-xl001-oldgt-lead.log 'waiting for dom0 to write data/xl001|Test result:' 30
cat /var/log/xen/console/guest-xl001-oldgt-lead.log
cp /var/log/xen/console/guest-xl001-oldgt-lead.log "$OUT/"
sync
echo "=== READY_FOR_OLDGT_GO domid=$domid ==="
