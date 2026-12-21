#!/usr/bin/env python3
import ctypes
import re
import subprocess
import sys
import time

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
    raise RuntimeError(f"timeout waiting for {needle!r} in {path}; tail={open(path).read()[-500:] if path else ''}")

def get_pirq_vec(tgt_domid, pirq):
    sh("xl debug-keys i")
    time.sleep(0.15)
    dmesg = sh("xl dmesg | tail -n 120")
    pat = re.compile(rf"IRQ:\s*(\d+)\s+vec:([0-9a-f]+)\s+(\S+)\s+status=([0-9a-f]+)\s+aff:(\S+).*d{tgt_domid}:\s*{pirq}\(")
    for line in reversed(dmesg.splitlines()):
        m = pat.search(line)
        if m:
            return {
                "irq": int(m.group(1)),
                "vec": int(m.group(2), 16),
                "type": m.group(3),
                "status": m.group(4),
                "aff": m.group(5),
                "line": line.strip(),
            }
    return None

def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "both"
    sh("modprobe xen-pciback")
    for bdf in ("0000:00:05.0", "0000:00:06.0"):
        sh(f"xl pci-assignable-add {bdf}", check=False)
        sh(f"setpci -s {bdf} COMMAND=0x0006")

    sh("xl destroy xl021-dm 2>/dev/null || true", check=False)
    sh("xl destroy xl021-tgt 2>/dev/null || true", check=False)
    sh("rm -f /var/log/xen/console/guest-xl021-dm.log /var/log/xen/console/guest-xl021-tgt.log", check=False)

    with open("/tmp/xl021-tgt.cfg", "w") as f:
        f.write(
            'name = "xl021-tgt"\n'
            'type = "hvm"\n'
            'vcpus = 1\n'
            'cpus = "2"\n'
            'memory = 128\n'
            'passthrough = "enabled"\n'
            'firmware_override = "/opt/xtf/tests/xl021-idle/test-hvm64-xl021-idle"\n'
            'on_reboot = "destroy"\n'
        )

    sh("xl create /tmp/xl021-tgt.cfg")
    tgt = int(sh("xl domid xl021-tgt").strip())
    wait_log("/var/log/xen/console/guest-xl021-tgt.log", "XL021_IDLE_READY")
    print(f"tgt_domid={tgt}")

    xc = ctypes.CDLL("libxenctrl.so.4.22", use_errno=True)
    xc.xc_interface_open.restype = ctypes.c_void_p
    xc.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
    xc.xc_assign_device.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32]
    xc.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
    xc.xc_domain_iomem_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_uint8]

    h = xc.xc_interface_open(None, None, 0)
    assert h, "xc_interface_open failed"
    for sbdf in (0x00000028, 0x00000030):
        rc = xc.xc_assign_device(h, tgt, sbdf, 0)
        print(f"xc_assign_device(d{tgt}, 0x{sbdf:x}) rc={rc} errno={ctypes.get_errno()}")
        assert rc == 0

    with open("/tmp/xl021-dm.cfg", "w") as f:
        f.write(
            'name = "xl021-dm"\n'
            'type = "pv"\n'
            'vcpus = 1\n'
            'cpus = "1"\n'
            'memory = 64\n'
            'kernel = "/opt/xtf/tests/xl021-peoi/test-pv64-xl021-peoi"\n'
            f'extra = "target={tgt} iface=0x18 devfn1=0x28 devfn2=0x30 mfn1=0xfe900 mfn2=0xfea00 gapcyc=150000"\n'
            'on_reboot = "destroy"\n'
        )

    sh("xl create -p /tmp/xl021-dm.cfg")
    dm = int(sh("xl domid xl021-dm").strip())
    rc_t = xc.xc_domain_set_target(h, dm, tgt)
    rc_m1 = xc.xc_domain_iomem_permission(h, dm, 0xfe900, 1, 1)
    rc_m2 = xc.xc_domain_iomem_permission(h, dm, 0xfea00, 1, 1)
    print(f"dm_domid={dm} set_target={rc_t} iomem1={rc_m1} iomem2={rc_m2}")
    assert rc_t == 0 and rc_m1 == 0 and rc_m2 == 0

    sh(f"xenstore-write /local/domain/{dm}/xl021/cmd ''")
    sh(f"xenstore-chmod -r /local/domain/{dm}/xl021 r{dm}")
    sh("xl unpause xl021-dm")

    dmlog = "/var/log/xen/console/guest-xl021-dm.log"
    txt = wait_log(dmlog, "STATE_READY")
    m = re.search(r"STATE_READY pirq1=(\d+) pirq2=(\d+)", txt)
    pirq1, pirq2 = int(m.group(1)), int(m.group(2))
    print(f"initial mapped: pirq1={pirq1} pirq2={pirq2}")

    seq = 0
    def send_cmd(op):
        nonlocal seq
        seq += 1
        tag = f"{seq}:{op}"
        sh(f"xenstore-write /local/domain/{dm}/xl021/cmd '{tag}'")
        return wait_log(dmlog, f"CMD_DONE {tag}")

    def enable_msi_both():
        sh("setpci -s 00:05.0 COMMAND=0x0406 0x42.w=0x0081")
        sh("setpci -s 00:06.0 COMMAND=0x0406 0x42.w=0x0081")

    enable_msi_both()
    for _ in range(24):
        i1 = get_pirq_vec(tgt, pirq1)
        i2 = get_pirq_vec(tgt, pirq2)
        print(f"vec check: p1={i1} p2={i2}")
        assert i1 and i2
        low_v = min(i1["vec"], i2["vec"])
        if (i1["vec"] >> 4) != (i2["vec"] >> 4) and (mode != "bug" or low_v >= 0x80):
            break
        if low_v < 0x80 and mode == "bug":
            out1 = send_cmd("map1")
            pirq1 = int(re.search(rf"CMD_DONE {seq}:map1 rc=0 pirq1=(\d+)", out1).group(1))
        out = send_cmd("remap2")
        m2 = re.search(rf"CMD_DONE {seq}:remap2 rc=0 pirq1=(\d+) pirq2=(\d+)", out)
        pirq1, pirq2 = int(m2.group(1)), int(m2.group(2))
        enable_msi_both()

    i1 = get_pirq_vec(tgt, pirq1)
    i2 = get_pirq_vec(tgt, pirq2)
    assert (i1["vec"] >> 4) != (i2["vec"] >> 4), "failed to separate priority classes"
    if (i1["vec"] >> 4) < (i2["vec"] >> 4):
        low_idx, v_low, v_high = "12", i1, i2
    else:
        low_idx, v_low, v_high = "21", i2, i1
    print(f"CHOSEN low=0x{v_low['vec']:02x} (IRQ {v_low['irq']}) high=0x{v_high['vec']:02x} (IRQ {v_high['irq']}) order={low_idx}")

    if mode in ("normal", "both"):
        send_cmd(f"normal{low_idx}")
        print("NORMAL_CONTROL_COMPLETE")
        sh("xl debug-keys i")
        time.sleep(0.15)
        for line in sh("xl dmesg | tail -n 80").splitlines():
            if f"d{tgt}:" in line or f"IRQ:{v_low['irq']:4d}" in line or f"IRQ:{v_high['irq']:4d}" in line:
                print("  [after normal]", line)

    if mode in ("bug", "both"):
        send_cmd(f"unmap{low_idx}")
        print("UNMAP_TRIGGER_COMPLETE")
        sh("xl debug-keys i")
        time.sleep(0.15)
        for line in sh("xl dmesg | tail -n 80").splitlines():
            if f"d{tgt}:" in line or f"IRQ:{v_low['irq']:4d}" in line or f"IRQ:{v_high['irq']:4d}" in line:
                print("  [after unmap]", line)

    if mode == "probe_after":
        low_map_op = "map1" if low_idx == "12" else "map2"
        low_fire_op = "fire1" if low_idx == "12" else "fire2"
        for attempt in range(40):
            out = send_cmd(low_map_op)
            m3 = re.search(rf"CMD_DONE {seq}:{low_map_op} rc=0 pirq[12]=(\d+)", out)
            p_new = int(m3.group(1))
            info_new = get_pirq_vec(tgt, p_new)
            if info_new and info_new["vec"] <= (v_low["vec"] | 0xf):
                print(f"PROBE_LOW_VECTOR found: pirq={p_new} irq={info_new['irq']} vec=0x{info_new['vec']:02x} <= 0x{v_low['vec']|0xf:02x}")
                send_cmd(low_fire_op)
                break

    if mode != "keep":
        send_cmd("quit")
        time.sleep(0.3)
        print("=== DM CONSOLE ===")
        print(open(dmlog).read())
        sh("xl destroy xl021-dm 2>/dev/null || true", check=False)
        sh("xl destroy xl021-tgt 2>/dev/null || true", check=False)

if __name__ == "__main__":
    main()
