#!/usr/bin/env python3
import ctypes, mmap, os, re, struct, subprocess, sys, time

def sh(cmd, check=True, timeout=30):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    if check and r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {cmd}\n{r.stdout}\n{r.stderr}")
    return r.stdout

def ensure_edu_gsi():
    sh("modprobe xen-pciback", check=False)
    sh("xl pci-assignable-add 0000:00:05.0", check=False)
    sh("setpci -s 00:05.0 COMMAND=0x0006")
    gsi = int(open("/sys/bus/pci/devices/0000:00:05.0/irq").read().strip())
    bar0 = int(open("/sys/bus/pci/devices/0000:00:05.0/resource").readline().split()[0], 16)
    return gsi, bar0 >> 12

def edu_op(op):
    sh("setpci -s 00:05.0 COMMAND=0x0006")
    fd = os.open("/sys/bus/pci/devices/0000:00:05.0/resource0", os.O_RDWR | os.O_SYNC)
    mm = mmap.mmap(fd, 4096, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE)
    if op == "lower":
        mm[0x64:0x68] = struct.pack("<I", 1)
    elif op == "raise":
        mm[0x60:0x64] = struct.pack("<I", 1)
    st = struct.unpack("<I", mm[0x24:0x28])[0]
    mm.close()
    os.close(fd)
    return st

def dump_gsi(gsi, tag):
    sh("xl debug-keys i")
    time.sleep(0.15)
    out = sh("xl dmesg | tail -n 140")
    lines = []
    for l in out.splitlines():
        if re.search(rf"IRQ:\s*{gsi}\b|IRQ\s+{gsi}\b|Pin\s+{gsi}:", l):
            lines.append(l)
    print(f"--- {tag} ---")
    for l in lines[-3:]:
        print(l)
    return lines[-3:]

def run_one(mode, libxenctrl="libxenctrl.so", limit=20000):
    sh("xl destroy xl021b-rl 2>/dev/null || true", check=False)
    sh("rm -f /var/log/xen/console/guest-xl021b-rl.log", check=False)
    gsi, mfn = ensure_edu_gsi()
    edu_op("lower")

    for c in range(4):
        sh(f"xl vcpu-pin 0 {c} {c}", check=False)

    cfg = "/tmp/xl021b-rl.cfg"
    with open(cfg, "w") as f:
        f.write(
            'name = "xl021b-rl"\n'
            'type = "pv"\n'
            'vcpus = 1\n'
            'cpus = "2"\n'
            'memory = 32\n'
            'kernel = "/opt/xtf/tests/xl021b-rl/test-pv64-xl021b-rl"\n'
            'on_reboot = "destroy"\n'
        )
    sh(f"xl create -p {cfg}")
    domid = int(sh("xl domid xl021b-rl").strip())

    xc = ctypes.CDLL(libxenctrl, use_errno=True)
    xc.xc_interface_open.restype = ctypes.c_void_p
    xc.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
    xc.xc_domain_irq_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint8, ctypes.c_uint8]
    xc.xc_domain_iomem_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_uint8]
    xc.xc_physdev_map_pirq.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.POINTER(ctypes.c_int)]

    h = xc.xc_interface_open(None, None, 0)
    assert h, "xc_interface_open failed"
    rc1 = xc.xc_domain_irq_permission(h, domid, gsi, 1)
    rc2 = xc.xc_domain_iomem_permission(h, domid, mfn, 1, 1)
    pirq = ctypes.c_int(gsi)
    rc3 = xc.xc_physdev_map_pirq(h, domid, gsi, ctypes.byref(pirq))
    print(f"domid={domid} gsi={gsi} irq_perm={rc1} iomem_perm={rc2} map_pirq={rc3} pirq={pirq.value}")
    assert rc1 == 0 and rc2 == 0 and rc3 == 0

    m_mhz = re.search(r"cpu_mhz\s*:\s*([0-9]+)", sh("xl info"))
    mhz = int(m_mhz.group(1)) if m_mhz else 3000

    for k, v in [("mode", mode), ("pirq", str(pirq.value)), ("mfn", hex(mfn)), ("mhz", str(mhz)), ("limit", str(limit))]:
        sh(f"xenstore-write /local/domain/{domid}/xl021b/{k} '{v}'")
    sh(f"xenstore-chmod -r /local/domain/{domid}/xl021b r{domid}")

    dump_gsi(gsi, "BEFORE unpause")
    sh("xl unpause xl021b-rl")

    logp = "/var/log/xen/console/guest-xl021b-rl.log"
    t0 = time.time()
    while time.time() - t0 < 15.0:
        if os.path.exists(logp):
            txt = open(logp).read()
            if "Test result:" in txt:
                break
        time.sleep(0.05)

    time.sleep(0.05)
    print("=== XTF guest log ===")
    print(open(logp).read().strip() if os.path.exists(logp) else "(missing)")

    dump_gsi(gsi, "AFTER +50ms")
    edu_op("lower")
    time.sleep(0.05)
    dump_gsi(gsi, "AFTER lowering INTx")
    sh("xl destroy xl021b-rl 2>/dev/null || true", check=False)

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "rate"
    lib = sys.argv[2] if len(sys.argv) > 2 else "libxenctrl.so"
    run_one(mode, lib)
