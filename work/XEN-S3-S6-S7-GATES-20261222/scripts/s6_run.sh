#!/bin/bash
set -euo pipefail

echo "=== S6 live verification on unmodified $(hostname) ($(xl info | awk '/xen_version/{print $3}')) ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo NA)"
xl info | grep -E "xen_version|build_id"

XENVER=$(xl info | awk '/xen_version/{print $3}')
BIN=/opt/xtf/tests/s6-xs-peer/test-pv64-s6-xs-peer

cat > /tmp/s6-domA.cfg << EOF
name = "s6-domA"
type = "pv"
memory = 32
vcpus = 1
kernel = "$BIN"
on_crash = "destroy"
EOF

cat > /tmp/s6-domB.cfg << EOF
name = "s6-domB"
type = "pv"
memory = 32
vcpus = 1
kernel = "$BIN"
on_crash = "destroy"
EOF

cat > /tmp/s6-domC.cfg << EOF
name = "s6-domC"
type = "pv"
memory = 32
vcpus = 1
kernel = "$BIN"
on_crash = "destroy"
EOF

cleanup() {
  for d in s6-domA s6-domB s6-domC; do
    xl destroy "$d" 2>/dev/null || true
  done
  rm -f /tmp/s6-domA.cfg /tmp/s6-domB.cfg /tmp/s6-domC.cfg /tmp/s6_domid_check
}
trap cleanup EXIT

wait_ready() {
  local domid="$1"
  for _ in $(seq 1 100); do
    if [ "$(xenstore-read "/local/domain/$domid/data/s6_state" 2>/dev/null || true)" = "READY" ]; then
      return 0
    fi
    sleep 0.1
  done
  echo "ERROR: domid $domid did not become READY"
  return 1
}

run_cmd() {
  local domid="$1"
  local seq="$2"
  local cmd="$3"
  xenstore-write "/local/domain/$domid/data/s6_cmd" "$cmd"
  xenstore-write "/local/domain/$domid/data/s6_seq" "$seq"
  for _ in $(seq 1 100); do
    if [ "$(xenstore-read "/local/domain/$domid/data/s6_done_seq" 2>/dev/null || true)" = "$seq" ]; then
      xenstore-read "/local/domain/$domid/data/s6_res"
      return 0
    fi
    sleep 0.1
  done
  echo "TIMEOUT"
  return 1
}

inspect_db_node() {
  local path="$1"
  local xspid
  xspid=$(pidof xenstored)
  cat > /tmp/inspect.gdb << GDBEOF
set pagination off
printf "global_generation=%llu\n", *(unsigned long long *)&generation
set \$n = *(void **)&nodes
set \$hdr = (unsigned char *)((void *(*)(void *, const char *))hashtable_search)(\$n, "$path")
printf "node=$path hdr=%p\n", \$hdr
if \$hdr != 0
  set \$gen = *(unsigned long long *)(\$hdr + 0)
  set \$np  = *(unsigned short *)(\$hdr + 8)
  set \$dl  = *(unsigned short *)(\$hdr + 10)
  printf "  hdr.generation=%llu num_perms=%u datalen=%u\n", \$gen, \$np, \$dl
  set \$k = 0
  while \$k < \$np
    set \$pid = *(unsigned int *)(\$hdr + 16 + \$k * 8)
    set \$pm  = *(unsigned int *)(\$hdr + 16 + \$k * 8 + 4)
    printf "  perm[%u]: id=%u perms=0x%x (XS_PERM_IGNORE=%u)\n", \$k, \$pid, \$pm, (\$pm & 0x10) ? 1 : 0
    set \$k = \$k + 1
  end
end
GDBEOF
  gdb -q -batch -p "$xspid" -x /tmp/inspect.gdb 2>/dev/null | grep -E "global_generation|node=|hdr\.generation|perm\[" || true
  rm -f /tmp/inspect.gdb
}

xl create /tmp/s6-domA.cfg
DA=$(xl domid s6-domA)
wait_ready "$DA"

xl create /tmp/s6-domB.cfg
DB=$(xl domid s6-domB)
wait_ready "$DB"

echo "Created PV64 domains: s6-domA=$DA, s6-domB=$DB"

xenstore-write "/local/domain/$DA/data/s6ctrl" "ctrl-secret"
xenstore-chmod "/local/domain/$DA/data/s6ctrl" "n$DA" "r$DB"

xenstore-write "/local/domain/$DA/data/s6node" "v1"
xenstore-chmod "/local/domain/$DA/data/s6node" "n$DA" "r$DB"

echo "--- STEP 1: Before Domain B destruction ---"
echo "domB XS_READ s6ctrl: $(run_cmd "$DB" 1 "read /local/domain/$DA/data/s6ctrl")"
echo "domB XS_READ s6node: $(run_cmd "$DB" 2 "read /local/domain/$DA/data/s6node")"
xenstore-ls -p "/local/domain/$DA/data" | grep -E "s6ctrl|s6node"
inspect_db_node "/local/domain/$DA/data/s6ctrl"
inspect_db_node "/local/domain/$DA/data/s6node"

echo "--- STEP 2: Domain A opens transaction and modifies s6node while Domain B is alive ---"
echo "domA txstart: $(run_cmd "$DA" 1 "txstart")"
echo "domA txwrite s6node=v2: $(run_cmd "$DA" 2 "txwrite /local/domain/$DA/data/s6node v2")"

echo "--- STEP 3: Destroy Domain B ($DB) while Domain A transaction is open ---"
xl destroy s6-domB
sleep 0.5
echo "xenstore-ls -p after Domain B destroyed (before tx commit):"
xenstore-ls -p "/local/domain/$DA/data" | grep -E "s6ctrl|s6node"
inspect_db_node "/local/domain/$DA/data/s6ctrl"
inspect_db_node "/local/domain/$DA/data/s6node"

echo "--- STEP 4: Domain A commits transaction AFTER Domain B is destroyed ---"
echo "domA txend T: $(run_cmd "$DA" 3 "txend T")"
echo "xenstore-ls -p after tx commit:"
xenstore-ls -p "/local/domain/$DA/data" | grep -E "s6ctrl|s6node"
inspect_db_node "/local/domain/$DA/data/s6ctrl"
inspect_db_node "/local/domain/$DA/data/s6node"

echo "--- STEP 4b: Contrast with direct non-transaction write (write_node_raw -> domain_adjust_node_perms) ---"
xenstore-write "/local/domain/$DA/data/s6node" "v3"
inspect_db_node "/local/domain/$DA/data/s6node"

echo "--- STEP 5: Create fresh PV64 Domain C and check domid assignment + XS_READ ---"
xl create /tmp/s6-domC.cfg
DC=$(xl domid s6-domC)
wait_ready "$DC"
echo "Created PV64 s6-domC=$DC (dead domB was $DB)"
echo "domC XS_READ s6ctrl: $(run_cmd "$DC" 1 "read /local/domain/$DA/data/s6ctrl")"
echo "domC XS_READ s6node: $(run_cmd "$DC" 2 "read /local/domain/$DA/data/s6node")"

if [ "$XENVER" = "4.22.0" ]; then
  echo "--- STEP 6: Test xc_domain_create with explicit dead domid=$DB on unmodified xen44 ---"
  gcc -O2 -Wall -Wextra /tmp/s6_domid_check.c -lxenctrl -o /tmp/s6_domid_check
  /tmp/s6_domid_check "$DB"
else
  echo "--- STEP 6: Skipped explicit domid xc_domain_create on Xen $XENVER (avoids known r43 Qubes patch 1011 domctl_lock leak #226; r43/xen/common/domctl.c:660-668 returns -EINVAL for explicit domids and -ENOMEM at DOMID_FIRST_RESERVED without wraparound) ---"
fi

echo "--- STEP 7: Clean guest shutdown ---"
xenstore-write "/local/domain/$DA/data/s6_cmd" "quit"
xenstore-write "/local/domain/$DA/data/s6_seq" "99"
xenstore-write "/local/domain/$DC/data/s6_cmd" "quit"
xenstore-write "/local/domain/$DC/data/s6_seq" "99"
sleep 0.5
echo "=== S6 DONE ==="
