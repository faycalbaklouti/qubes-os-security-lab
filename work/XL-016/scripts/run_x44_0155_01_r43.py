#!/usr/bin/env python3
import re, socket, subprocess, time

VM = "amd-r43"
SOCK = f"/srv/e2e/XL-016/{VM}/mon.sock"
VMSH = "/srv/e2e/XL-016/vm.sh"

def hmp(cmd):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(SOCK)
    time.sleep(0.05); s.recv(4096)
    s.sendall((cmd + "\n").encode())
    time.sleep(0.2)
    out = b""
    s.setblocking(False)
    while True:
        try:
            c = s.recv(65536)
            if not c: break
            out += c
        except BlockingIOError: break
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

print("=== X44-0155-01: stock xen43 release S3 cross-check (AMD-Vi TCG, iommu=force) ===")
subprocess.run([VMSH, "start", VM, "amd", "xen43", "release", "22512", "iommu=force,verbose smap=0"], check=True)
print("dom0_boot_id:", vm_ssh("cat /proc/sys/kernel/random/boot_id"))
print("dom0_ksm:", vm_ssh("cat /sys/kernel/mm/ksm/run"))
print("xl_info:\n" + vm_ssh("xl info | grep -E 'xen_version|xen_extra|virt_caps|nr_cpus|xen_commandline|cc_compiler'"))
print("normal_use_pv64:\n" + vm_ssh("cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv64-example"))

vm_ssh("modprobe xen-pciback && xl pci-assignable-add 0000:00:04.0 && setpci -s 00:04.0 04.w=0006")
print("BEFORE S3 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
print("BEFORE S3 ecam(0xb0020000):", hmp("xp /2wx 0xb0020000"))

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
print("DURING S3 status          :", st)
print("DURING S3 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
print("DURING S3 ecam(0xb0020000):", hmp("xp /2wx 0xb0020000"))

hmp("system_wakeup")
t0 = time.time()
while time.time() - t0 < 40:
    try:
        if vm_ssh("echo awake") == "awake":
            break
    except subprocess.CalledProcessError:
        time.sleep(1)
print("AFTER  S3 ctrl(0xfed80018):", hmp("xp /1gx 0xfed80018"))
