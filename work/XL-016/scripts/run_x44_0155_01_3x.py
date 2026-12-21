#!/usr/bin/env python3
"""3x fresh-boot ACPI S3 + 1x S5 observation for X44-0155-01 on stock xen44 AMD-Vi."""
import re, socket, subprocess, sys, time

VM = "amd-r44"
SOCK = f"/srv/e2e/XL-016/{VM}/mon.sock"
VMSH = "/srv/e2e/XL-016/vm.sh"

def hmp(cmd):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(SOCK)
    time.sleep(0.05)
    s.recv(4096)
    s.sendall((cmd + "\n").encode())
    time.sleep(0.2)
    out = b""
    s.setblocking(False)
    while True:
        try:
            c = s.recv(65536)
            if not c:
                break
            out += c
        except BlockingIOError:
            break
    s.close()
    lines = []
    for line in out.decode("utf-8", "replace").splitlines():
        line = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", line).strip()
        if not line or line.startswith("(qemu)") or cmd in line:
            continue
        lines.append(line)
    return "\n".join(lines)

def vm_ssh(cmd):
    return subprocess.run(
        [VMSH, "ssh", VM, cmd],
        stdin=subprocess.DEVNULL, capture_output=True, text=True, check=True
    ).stdout.strip()

print("=== X44-0155-01: 3x fresh-boot S3 + 1x S5 on stock xen44 (AMD-Vi TCG, iommu=force) ===")
print("aws_boot_id:", open("/proc/sys/kernel/random/boot_id").read().strip())
print("aws_ksm:", open("/sys/kernel/mm/ksm/run").read().strip())

for run in range(1, 4):
    print(f"\n================ S3 RUN {run}/3 (fresh boot) ================")
    subprocess.run([VMSH, "stop", VM], check=True)
    subprocess.run([
        VMSH, "start", VM, "amd", "xen44", "release", "22511",
        "iommu=force,verbose smap=0"
    ], check=True)

    print("dom0_boot_id:", vm_ssh("cat /proc/sys/kernel/random/boot_id"))
    print("dom0_ksm:", vm_ssh("cat /sys/kernel/mm/ksm/run"))
    if run == 1:
        print("xl_info:\n" + vm_ssh("xl info | grep -E 'xen_version|xen_extra|virt_caps|nr_cpus|xen_commandline|cc_compiler'"))
        print("normal_use_pv64:\n" + vm_ssh("cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv64-example"))

    # Assign 00:04.0 (edu) to paused PV64 domain with PCI_COMMAND = 0x0006 (MEM | MASTER)
    vm_ssh(r"""
modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0
cat > /tmp/pv-edu.cfg <<'CFG'
name = "xl016-pv-edu"
type = "pv"
memory = 64
vcpus = 1
kernel = "/opt/xtf/tests/example/test-pv64-example"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/pv-edu.cfg
setpci -s 00:04.0 04.w=0006
""")
    print("BEFORE S3 pci_cmd(setpci):", vm_ssh("setpci -s 00:04.0 04.w"))
    print("BEFORE S3 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
    print("BEFORE S3 ecam(0xb0020000):", hmp("xp /2wx 0xb0020000"))

    # Trigger routine dom0 ACPI S3 suspend
    subprocess.run(
        [VMSH, "ssh", VM, "systemd-run --no-block sh -c 'sleep 2; echo mem > /sys/power/state'"],
        stdin=subprocess.DEVNULL, capture_output=True, text=True, check=True
    )

    t0 = time.time()
    st = ""
    while time.time() - t0 < 40:
        st = hmp("info status")
        if "suspended" in st:
            break
        time.sleep(0.5)

    ctrl_s3 = hmp("xp /1gx 0xfed80018")
    ecam_s3 = hmp("xp /2wx 0xb0020000")
    print("DURING S3 status          :", st)
    print("DURING S3 ctrl(0xfed80018):", ctrl_s3)
    print("DURING S3 ecam(0xb0020000):", ecam_s3)

    # Also test S5 poweroff on run 3 after waking up, or verify wakeup on run 1
    if run == 1:
        hmp("system_wakeup")
        t0 = time.time()
        while time.time() - t0 < 40:
            try:
                if vm_ssh("echo awake") == "awake":
                    break
            except subprocess.CalledProcessError:
                time.sleep(1)
        print("AFTER  S3 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
        print("POST-S3 serial lines:")
        ser = open(f"/srv/e2e/XL-016/{VM}/serial.log", errors="replace").read().replace("\r", "")
        for l in ser.splitlines()[-25:]:
            if any(k in l for k in ["ACPI S3", "AMD-Vi", "Command line", "Finishing wakeup"]):
                print(" ", l)

print("\n================ S5 POWEROFF CHECK (fresh boot) ================")
subprocess.run([VMSH, "stop", VM], check=True)
subprocess.run([
    VMSH, "start", VM, "amd", "xen44", "release", "22511",
    "iommu=force,verbose smap=0"
], check=True)
print("dom0_boot_id:", vm_ssh("cat /proc/sys/kernel/random/boot_id"))
vm_ssh(r"""
modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0
setpci -s 00:04.0 04.w=0006
""")
print("BEFORE S5 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
print("BEFORE S5 ecam(0xb0020000):", hmp("xp /2wx 0xb0020000"))
subprocess.run(
    [VMSH, "ssh", VM, "systemd-run --no-block sh -c 'sleep 2; poweroff'"],
    stdin=subprocess.DEVNULL, capture_output=True, text=True, check=True
)
t0 = time.time()
st = ""
while time.time() - t0 < 60:
    st = hmp("info status")
    if "shutdown" in st:
        break
    time.sleep(1)
print("DURING S5 status          :", st)
print("DURING S5 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
print("DURING S5 ecam(0xb0020000):", hmp("xp /2wx 0xb0020000"))
ser = open(f"/srv/e2e/XL-016/{VM}/serial.log", errors="replace").read().replace("\r", "")
print("S5 serial tail:")
for l in ser.splitlines()[-15:]:
    print(" ", l)
