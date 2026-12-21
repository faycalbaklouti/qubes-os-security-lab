#!/usr/bin/env python3
import ctypes, re, subprocess, sys, time

def sh(cmd, check=True):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True)
    if check and r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {cmd}\n{r.stdout}\n{r.stderr}")
    return r.stdout

def wait_log(path, needle, timeout=15.0):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            txt = open(path).read()
            if needle in txt:
                return txt
        except FileNotFoundError:
            pass
        time.sleep(0.1)
    raise RuntimeError(f"timeout waiting for {needle!r}")

def get_pirq_vec(tgt, pirq):
    sh("xl debug-keys i")
    time.sleep(0.15)
    dmesg = sh("xl dmesg | tail -n 120")
    pat = re.compile(rf"IRQ:\s*(\d+)\s+vec:([0-9a-f]+)\s+(\S+)\s+status=([0-9a-f]+)\s+aff:(\S+).*d{tgt}:\s*{pirq}\(")
    for line in reversed(dmesg.splitlines()):
        m = pat.search(line)
        if m:
            return {"irq": int(m.group(1)), "vec": int(m.group(2), 16), "status": m.group(4), "line": line.strip()}
    return None

def main():
    max_blocked = int(sys.argv[1], 16)
    sh("xl destroy xl021-dm 2>/dev/null || true", check=False)
    sh("xl destroy xl021-tgt 2>/dev/null || true", check=False)
    sh("rm -f /var/log/xen/console/guest-xl021-dm.log /var/log/xen/console/guest-xl021-tgt.log", check=False)
    sh("xl create /tmp/xl021-tgt.cfg")
    tgt = int(sh("xl domid xl021-tgt").strip())
    wait_log("/var/log/xen/console/guest-xl021-tgt.log", "XL021_IDLE_READY")

    xc = ctypes.CDLL("libxenctrl.so.4.22", use_errno=True)
    xc.xc_interface_open.restype = ctypes.c_void_p
    xc.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
    xc.xc_assign_device.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32]
    xc.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
    xc.xc_domain_iomem_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_uint8]
    h = xc.xc_interface_open(None, None, 0)
    assert xc.xc_assign_device(h, tgt, 0x28, 0) == 0
    assert xc.xc_assign_device(h, tgt, 0x30, 0) == 0

    with open("/tmp/xl021-dm.cfg", "w") as f:
        f.write(
            'name = "xl021-dm"\ntype = "pv"\nvcpus = 1\ncpus = "1"\nmemory = 64\n'
            'kernel = "/opt/xtf/tests/xl021-peoi/test-pv64-xl021-peoi"\n'
            f'extra = "target={tgt} iface=0x18 devfn1=0x28 devfn2=0x30 mfn1=0xfe900 mfn2=0xfea00 gapcyc=150000"\n'
            'on_reboot = "destroy"\n'
        )
    sh("xl create -p /tmp/xl021-dm.cfg")
    dm = int(sh("xl domid xl021-dm").strip())
    assert xc.xc_domain_set_target(h, dm, tgt) == 0
    assert xc.xc_domain_iomem_permission(h, dm, 0xfe900, 1, 1) == 0
    assert xc.xc_domain_iomem_permission(h, dm, 0xfea00, 1, 1) == 0
    sh(f"xenstore-write /local/domain/{dm}/xl021/cmd ''")
    sh(f"xenstore-chmod -r /local/domain/{dm}/xl021 r{dm}")
    sh("xl unpause xl021-dm")

    dmlog = "/var/log/xen/console/guest-xl021-dm.log"
    txt = wait_log(dmlog, "STATE_READY")
    m = re.search(r"STATE_READY pirq1=(\d+) pirq2=(\d+)", txt)
    p1, p2 = int(m.group(1)), int(m.group(2))
    seq = 0
    def send_cmd(op):
        nonlocal seq
        seq += 1
        tag = f"{seq}:{op}"
        sh(f"xenstore-write /local/domain/{dm}/xl021/cmd '{tag}'")
        return wait_log(dmlog, f"CMD_DONE {tag}")

    for _ in range(25):
        i1 = get_pirq_vec(tgt, p1)
        if i1 and i1["vec"] <= max_blocked:
            break
        out = send_cmd("map1")
        m_ok = re.search(rf"CMD_DONE {seq}:map1 rc=0 pirq1=(\d+)", out)
        if not m_ok:
            break
        p1 = int(m_ok.group(1))
    sh("setpci -s 00:05.0 COMMAND=0x0406 0x42.w=0x0081")
    i1_before = get_pirq_vec(tgt, p1)
    print(f"TEST_LOW_VEC before fire: vec=0x{i1_before['vec']:02x} ({i1_before['vec']}) <= 0x{max_blocked:02x}: {i1_before['line']}")
    send_cmd("fire1")
    i1_after = get_pirq_vec(tgt, p1)
    print(f"TEST_LOW_VEC after fire:  {i1_after['line']}")
    send_cmd("quit")
    sh("xl destroy xl021-dm 2>/dev/null || true", check=False)
    sh("xl destroy xl021-tgt 2>/dev/null || true", check=False)

if __name__ == "__main__":
    main()
