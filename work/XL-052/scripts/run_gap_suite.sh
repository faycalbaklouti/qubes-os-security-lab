#!/bin/bash
set -euo pipefail
mkdir -p /root/xl052-gap-logs

{
  echo "=== hostname ==="
  hostname
  echo "=== boot_id ==="
  cat /proc/sys/kernel/random/boot_id
  echo "=== uname ==="
  uname -a
  echo "=== ksm ==="
  cat /sys/kernel/mm/ksm/run
  echo "=== xl info ==="
  xl info
  echo "=== xl dmesg boot IOAPIC ==="
  xl dmesg | grep -E "Command line|Built-in command line|ACPI: RSDP|ACPI: APIC|IOAPIC|I/O APIC|INT_SRC_OVR|IRQ limits|Enabling APIC|ENABLING IO-APIC"
} > /root/xl052-gap-logs/versions_and_ioapic.log

{
  echo "=== normal-use: test-hvm64-example ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
  echo "rc=$?"
  echo "=== normal-use: test-pv64-example ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
  echo "rc=$?"
  echo "=== normal-use: test-pvh-example ==="
  cat > /tmp/pvh-example.cfg <<'EOF'
name = "test-pvh-example"
type = "pvh"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
on_reboot = "destroy"
EOF
  xl create -c /tmp/pvh-example.cfg
  echo "rc=$?"
  echo "=== normal-use: dom0 XEN_DOMCTL_gsi_permission on paused scratch PVH domain ==="
  xl create -p /tmp/pvh-example.cfg
  SCRATCH_DOMID=$(xl domid test-pvh-example)
  echo "scratch_domid=$SCRATCH_DOMID"
  /root/dom0_normal_check "$SCRATCH_DOMID"
  xl destroy "$SCRATCH_DOMID"
} > /root/xl052-gap-logs/normal_use.log 2>&1

for i in 1 2 3; do
  before=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
  sup_before=$(xl dmesg | grep -c "messages suppressed" || true)
  {
    echo "=== PVH gap run $i (before Unable_to_locate_IOAPIC=$before suppressed=$sup_before) ==="
    xl create -c /root/test-pvh-x44-0005-04.cfg || true
    after=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
    sup_after=$(xl dmesg | grep -c "messages suppressed" || true)
    echo "=== PVH gap run $i (after Unable_to_locate_IOAPIC=$after delta=$((after - before)) suppressed=$sup_after) ==="
  } > "/root/xl052-gap-logs/pvh_gap_run${i}.log" 2>&1
done

before=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
{
  echo "=== HVM64 gap run (before Unable_to_locate_IOAPIC=$before) ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-x44-0005-04 || echo "xtf_rc=$?"
  after=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
  echo "=== HVM64 gap run (after Unable_to_locate_IOAPIC=$after delta=$((after - before))) ==="
} > /root/xl052-gap-logs/hvm64_gap_run.log 2>&1

before=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
{
  echo "=== PV64 gap run (before Unable_to_locate_IOAPIC=$before) ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-pv64-x44-0005-04 || echo "xtf_rc=$?"
  after=$(xl dmesg | grep -c "Unable to locate IOAPIC for GSI" || true)
  echo "=== PV64 gap run (after Unable_to_locate_IOAPIC=$after delta=$((after - before))) ==="
} > /root/xl052-gap-logs/pv64_gap_run.log 2>&1

xl dmesg > /root/xl052-gap-logs/xl_dmesg_full.log
echo "GAP_ALL_DONE"
