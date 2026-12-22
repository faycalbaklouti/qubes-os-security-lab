#!/usr/bin/env python3
import argparse
import os
import re
import subprocess
import sys
import time

PCI_BDF = "0000:00:1f.3"
PCI_DRIVER_UNBIND = "/sys/bus/pci/drivers/i801_smbus/unbind"
PCI_RESOURCE = f"/sys/bus/pci/devices/{PCI_BDF}/resource"
IOPORT_CTL = "/root/ioport_ctl"
XTF_DIR = "/opt/xtf/tests/xl050-ioport-revoke"
IORESOURCE_IO = 0x100
SMBHSTDAT0_OFF = 5
SMBHSTDAT1_OFF = 6


def run(cmd, check=True, timeout=60):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if check and p.returncode != 0:
        raise RuntimeError(
            f"cmd failed (rc={p.returncode}): {' '.join(cmd)}\n"
            f"stdout:\n{p.stdout}\nstderr:\n{p.stderr}"
        )
    return p


def xs_read(path):
    p = run(["xenstore-read", path], check=False)
    return p.stdout.strip() if p.returncode == 0 else None


def xs_write(path, val):
    run(["xenstore-write", path, str(val)])


def get_pci_io_bar():
    with open(PCI_RESOURCE) as f:
        for idx, line in enumerate(f):
            parts = line.strip().split()
            if len(parts) != 3:
                continue
            start, end, flags = (int(x, 16) for x in parts)
            if start and (flags & IORESOURCE_IO):
                return idx, start, end - start + 1
    raise RuntimeError(f"no PCI I/O BAR found in {PCI_RESOURCE}")


def unbind_smbus():
    driver_link = f"/sys/bus/pci/devices/{PCI_BDF}/driver"
    if os.path.islink(driver_link) and os.path.exists(PCI_DRIVER_UNBIND):
        with open(PCI_DRIVER_UNBIND, "w") as f:
            f.write(PCI_BDF)
        return True
    return False


def port_write_u8(port, val):
    fd = os.open("/dev/port", os.O_RDWR)
    try:
        os.pwrite(fd, bytes([val & 0xFF]), port)
    finally:
        os.close(fd)


def port_read_u8(port):
    fd = os.open("/dev/port", os.O_RDONLY)
    try:
        return os.pread(fd, 1, port)[0]
    finally:
        os.close(fd)


def parse_xen_ts(line):
    m = re.match(r"^\(XEN\)\s+\[\s*([0-9]+\.[0-9]+)\]", line)
    return float(m.group(1)) if m else None


def last_xen_ts():
    ts = -1.0
    for line in run(["xl", "dmesg"]).stdout.splitlines():
        t = parse_xen_ts(line)
        if t is not None and t > ts:
            ts = t
    return ts


def xl_dmesg_since_ts(mark_ts):
    out = []
    for line in run(["xl", "dmesg"]).stdout.splitlines():
        t = parse_xen_ts(line)
        if t is not None and t > mark_ts:
            out.append(line)
    return out


def dump_ioport_caps(domids):
    mark = last_xen_ts()
    run(["xl", "debug-keys", "q"])
    time.sleep(0.2)
    after = xl_dmesg_since_ts(mark)
    q_idx = -1
    for i, line in enumerate(after):
        if "'q' pressed -> dumping domain info" in line:
            q_idx = i
    block = after[q_idx:] if q_idx >= 0 else after
    out = {}
    hdr = {}
    cur_dom = None
    for line in block:
        m = re.search(r"Rangesets belonging to domain (\d+):", line)
        if m:
            cur_dom = int(m.group(1))
            if cur_dom in domids:
                hdr[cur_dom] = line
            continue
        if cur_dom in domids and "I/O Ports" in line:
            out[cur_dom] = line
    return out, hdr, block


def domid_by_name(name):
    p = run(["xl", "domid", name])
    return int(p.stdout.strip())


def wait_ready(domid, timeout_s=30):
    deadline = time.monotonic() + timeout_s
    path = f"/local/domain/{domid}/data/ready"
    while time.monotonic() < deadline:
        v = xs_read(path)
        if v:
            return v
        time.sleep(0.05)
    raise RuntimeError(f"timeout waiting for {path}")


class GuestRPC:
    def __init__(self, domid, label):
        self.domid = domid
        self.label = label
        self.seq = 0

    def call(self, cmd, timeout_s=15):
        self.seq += 1
        seq = self.seq
        xs_write(f"/local/domain/{self.domid}/data/cmd", f"{seq} {cmd}")
        prefix = f"{seq} "
        deadline = time.monotonic() + timeout_s
        res_path = f"/local/domain/{self.domid}/data/res"
        while time.monotonic() < deadline:
            v = xs_read(res_path)
            if v and v.startswith(prefix):
                return v[len(prefix):]
            time.sleep(0.02)
        raise RuntimeError(f"timeout waiting for {self.label} dom{self.domid} seq={seq} cmd={cmd}")


def create_domain(name, env):
    cfg_path = f"/tmp/{name}.cfg"
    bin_path = f"{XTF_DIR}/test-{env}-xl050-ioport-revoke"
    if env == "hvm64":
        cfg = (
            f'name="{name}"\n'
            f"vcpus=1\n"
            f'type="hvm"\n'
            f'builder="hvm"\n'
            f"memory=64\n"
            f'firmware_override="{bin_path}"\n'
            f'on_poweroff="destroy"\n'
            f'on_reboot="destroy"\n'
            f'on_crash="destroy"\n'
        )
    elif env == "pv64":
        cfg = (
            f'name="{name}"\n'
            f"vcpus=1\n"
            f'type="pv"\n'
            f'loader="generic"\n'
            f"memory=64\n"
            f'kernel="{bin_path}"\n'
            f'on_poweroff="destroy"\n'
            f'on_reboot="destroy"\n'
            f'on_crash="destroy"\n'
        )
    else:
        raise ValueError(env)

    with open(cfg_path, "w") as f:
        f.write(cfg)

    run(["xl", "create", "-p", cfg_path])
    domid = domid_by_name(name)
    xs_write(f"/local/domain/{domid}/data", "")
    run(["xenstore-chmod", f"/local/domain/{domid}/data", f"b{domid}"])
    return domid


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run-id", type=int, default=1)
    args = ap.parse_args()

    unbound = unbind_smbus()
    bar_idx, fmp, np_ports = get_pci_io_bar()
    domctl_ver = run([IOPORT_CTL, "domctl_ver"]).stdout.strip()
    reg0 = fmp + SMBHSTDAT0_OFF
    reg1 = fmp + SMBHSTDAT1_OFF

    print(f"=== XL-050 X44-0005-01 live test run {args.run_id} ===")
    print(f"host={os.uname().nodename} boot_id={open('/proc/sys/kernel/random/boot_id').read().strip()} "
          f"ksm_run={open('/sys/kernel/mm/ksm/run').read().strip()}")
    print(f"pci={PCI_BDF} unbound_i801_smbus={unbound} bar_idx={bar_idx} "
          f"fmp=0x{fmp:x} nr_ports=0x{np_ports:x} reg0=0x{reg0:x} reg1=0x{reg1:x} domctl_ver={domctl_ver}")

    hvm_name = f"xl050-hvm-r{args.run_id}"
    stub_name = f"xl050-stub-r{args.run_id}"
    hvm_id = None
    stub_id = None

    try:
        for nm in (stub_name, hvm_name):
            run(["xl", "destroy", nm], check=False)

        hvm_id = create_domain(hvm_name, "hvm64")
        stub_id = create_domain(stub_name, "pv64")

        print("[setup]", run([IOPORT_CTL, "set_target", str(stub_id), str(hvm_id)]).stdout.strip())
        run(["xl", "unpause", str(hvm_id)])
        run(["xl", "unpause", str(stub_id)])

        hvm_mode = wait_ready(hvm_id)
        stub_mode = wait_ready(stub_id)
        print(f"[setup] hvm dom{hvm_id} ({hvm_mode}) and pv stubdom dom{stub_id} ({stub_mode}) ready")

        hvm = GuestRPC(hvm_id, "hvm64")
        stub = GuestRPC(stub_id, "pv64")
        doms = {hvm_id, stub_id}

        print("\n--- CASE 0: Normal-use control (map + exact-match unmap) ---")
        dmesg_mark = last_xen_ts()
        port_write_u8(reg0, 0x42)
        port_write_u8(reg1, 0x99)
        pre_r0 = hvm.call("inb 8005")
        pre_r1 = hvm.call("inb 8006")
        print(f"before mapping: host(0x{reg0:x}=0x42, 0x{reg1:x}=0x99) hvm inb(0x8005)={pre_r0} inb(0x8006)={pre_r1}")

        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        rc_add = stub.call(f"map {domctl_ver} {hvm_id} 8000 {fmp:x} {np_ports:x} 1")
        print(f"pv64 stubdom ioport_mapping(add=1, gport=0x8000, mport=0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_add}")
        mapped_r0 = hvm.call("inb 8005")
        mapped_r1 = hvm.call("inb 8006")
        mapped_w = hvm.call("inw 8005")
        print(f"while mapped: hvm inb(0x8005)={mapped_r0} inb(0x8006)={mapped_r1} inw(0x8005)={mapped_w}")

        rc_rem = stub.call(f"map {domctl_ver} {hvm_id} 8000 {fmp:x} {np_ports:x} 0")
        print(f"pv64 stubdom ioport_mapping(add=0, gport=0x8000, mport=0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_rem}")
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        c0_dmesg = [l for l in xl_dmesg_since_ts(dmesg_mark) if "ioport_map:" in l]
        caps0, hdr0, _ = dump_ioport_caps(doms)
        print(f"after exact unmap caps:\n  {hdr0.get(hvm_id)}\n  {caps0.get(hvm_id)}\n  {hdr0.get(stub_id)}\n  {caps0.get(stub_id)}")
        post_r0 = hvm.call("inb 8005")
        hvm.call("outb 8005 11")
        host_after_w0 = port_read_u8(reg0)
        print(f"after exact unmap: hvm inb(0x8005)={post_r0}; after hvm outb(0x8005, 0x11), host 0x{reg0:x}=0x{host_after_w0:02x}")
        print("case0 xl dmesg ioport_map lines:")
        for l in c0_dmesg:
            print("  " + l)

        assert pre_r0 == "0xff" and pre_r1 == "0xff", f"unexpected pre_r: {pre_r0}/{pre_r1}"
        assert rc_add == "0" and mapped_r0 == "0x42" and mapped_r1 == "0x99" and mapped_w == "0x9942"
        assert rc_rem == "0" and post_r0 == "0xff" and host_after_w0 == 0x42
        print("CASE 0 NORMAL-USE: PASS")

        print("\n--- CASE 1: Core defect (ioport_permission(allow=0) leaves stale g2m_ioport_list) ---")
        dmesg_mark = last_xen_ts()
        port_write_u8(reg0, 0x42)
        port_write_u8(reg1, 0x99)

        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        rc_add1 = stub.call(f"map {domctl_ver} {hvm_id} 8000 {fmp:x} {np_ports:x} 1")
        print(f"pv64 stubdom ioport_mapping(add=1, gport=0x8000, mport=0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_add1}")
        c1_dmesg_add = [l for l in xl_dmesg_since_ts(dmesg_mark) if "ioport_map:" in l]
        caps1_pre, hdr1_pre, _ = dump_ioport_caps(doms)
        print(f"before revoke caps:\n  {hdr1_pre.get(hvm_id)}\n  {caps1_pre.get(hvm_id)}\n  {hdr1_pre.get(stub_id)}\n  {caps1_pre.get(stub_id)}")
        c1_before = hvm.call("inb 8005")
        print(f"before revoke: hvm inb(0x8005)={c1_before}")

        revoke_mark = last_xen_ts()
        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        c1_dmesg_post = [l for l in xl_dmesg_since_ts(revoke_mark) if "ioport_map:" in l]
        caps1_post, hdr1_post, _ = dump_ioport_caps(doms)
        print(f"after revoke caps:\n  {hdr1_post.get(hvm_id)}\n  {caps1_post.get(hvm_id)}\n  {hdr1_post.get(stub_id)}\n  {caps1_post.get(stub_id)}")

        rc_stub_denied = stub.call(f"map {domctl_ver} {hvm_id} 8300 {fmp:x} {np_ports:x} 1")
        print(f"pv64 stubdom ioport_mapping after revoke -> rc={rc_stub_denied} (expect -1 = -EPERM)")

        port_write_u8(reg0, 0x37)
        port_write_u8(reg1, 0xc4)
        c1_after_r0 = hvm.call("inb 8005")
        c1_after_r1 = hvm.call("inb 8006")
        c1_after_w = hvm.call("inw 8005")
        print(f"after revoke (host updated 0x{reg0:x}=0x37, 0x{reg1:x}=0xc4): "
              f"hvm inb(0x8005)={c1_after_r0} inb(0x8006)={c1_after_r1} inw(0x8005)={c1_after_w}")

        hvm.call("outb 8005 6d")
        hvm.call("outb 8006 e2")
        c1_host_w0 = port_read_u8(reg0)
        c1_host_w1 = port_read_u8(reg1)
        print(f"after hvm outb(0x8005, 0x6d) & outb(0x8006, 0xe2): "
              f"host 0x{reg0:x}=0x{c1_host_w0:02x} 0x{reg1:x}=0x{c1_host_w1:02x}")

        c1_dmesg = c1_dmesg_add + c1_dmesg_post
        print("case1 xl dmesg ioport_map lines:")
        for l in c1_dmesg:
            print("  " + l)

        c1_repro = (
            rc_add1 == "0"
            and rc_stub_denied == "-1"
            and "{ }" in caps1_post.get(hvm_id, "")
            and "{ }" in caps1_post.get(stub_id, "")
            and c1_after_r0 == "0x37"
            and c1_after_r1 == "0xc4"
            and c1_after_w == "0xc437"
            and c1_host_w0 == 0x6D
            and c1_host_w1 == 0xE2
            and any("ioport_map:add:" in l for l in c1_dmesg)
            and not any("ioport_map:remove:" in l for l in c1_dmesg)
        )
        print(f"CASE 1 STALE G2M AFTER ioport_permission(allow=0): {'REPRODUCED' if c1_repro else 'NOT_REPRODUCED'}")

        print("[cleanup]", run([IOPORT_CTL, "map", str(hvm_id), "8000", f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        assert hvm.call("inb 8005") == "0xff"

        print("\n--- CASE 2: Overlapping g2m entry (mport+1) survives ioport_mapping(add=0) ---")
        dmesg_mark = last_xen_ts()
        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        rc_a = stub.call(f"map {domctl_ver} {hvm_id} 8000 {fmp:x} {np_ports:x} 1")
        rc_b = stub.call(f"map {domctl_ver} {hvm_id} 8100 {fmp + 1:x} {np_ports - 1:x} 1")
        print(f"pv64 stubdom add primary (0x8000->0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_a}")
        print(f"pv64 stubdom add overlap (0x8100->0x{fmp + 1:x}, nr=0x{np_ports - 1:x}) -> rc={rc_b}")

        rc_rem2 = stub.call(f"map {domctl_ver} {hvm_id} 8000 {fmp:x} {np_ports:x} 0")
        print(f"pv64 stubdom remove primary (0x8000->0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_rem2}")
        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        c2_dmesg = [l for l in xl_dmesg_since_ts(dmesg_mark) if "ioport_map:" in l]
        caps2_post, hdr2_post, _ = dump_ioport_caps(doms)
        print(f"after primary remove + revoke caps:\n  {hdr2_post.get(hvm_id)}\n  {caps2_post.get(hvm_id)}\n  {hdr2_post.get(stub_id)}\n  {caps2_post.get(stub_id)}")

        port_write_u8(reg0, 0x91)
        c2_prim = hvm.call("inb 8005")
        overlap_reg0_gport = 0x8100 + (SMBHSTDAT0_OFF - 1)
        c2_ovlp = hvm.call(f"inb {overlap_reg0_gport:x}")
        hvm.call(f"outb {overlap_reg0_gport:x} 2b")
        c2_host_w = port_read_u8(reg0)
        print(f"after primary remove (host 0x{reg0:x}=0x91): primary inb(0x8005)={c2_prim}, "
              f"overlap inb(0x{overlap_reg0_gport:x})={c2_ovlp}; after outb(0x{overlap_reg0_gport:x}, 0x2b), host 0x{reg0:x}=0x{c2_host_w:02x}")
        print("case2 xl dmesg ioport_map lines:")
        for l in c2_dmesg:
            print("  " + l)

        c2_repro = (
            rc_a == "0"
            and rc_b == "0"
            and rc_rem2 == "0"
            and "{ }" in caps2_post.get(hvm_id, "")
            and "{ }" in caps2_post.get(stub_id, "")
            and c2_prim == "0xff"
            and c2_ovlp == "0x91"
            and c2_host_w == 0x2B
            and len(c2_dmesg) == 3
        )
        print(f"CASE 2 OVERLAPPING ENTRY SURVIVES ioport_mapping(add=0): {'REPRODUCED' if c2_repro else 'NOT_REPRODUCED'}")

        print("[cleanup]", run([IOPORT_CTL, "map", str(hvm_id), "8100", f"{fmp + 1:x}", f"{np_ports - 1:x}", "0"]).stdout.strip())
        assert hvm.call(f"inb {overlap_reg0_gport:x}") == "0xff"

        print("\n--- CASE 3: ioport_mapping(add=1) re-grants d->ioport_caps during detach window ---")
        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "1"]).stdout.strip())
        print(run([IOPORT_CTL, "perm", str(hvm_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        caps3_mid, hdr3_mid, _ = dump_ioport_caps(doms)
        print(f"after revoking d only (libxl_pci.c:2099):\n  {hdr3_mid.get(hvm_id)}\n  {caps3_mid.get(hvm_id)}\n  {hdr3_mid.get(stub_id)}\n  {caps3_mid.get(stub_id)}")

        dmesg_mark = last_xen_ts()
        rc_regrant = stub.call(f"map {domctl_ver} {hvm_id} 8200 {fmp:x} {np_ports:x} 1")
        print(f"pv64 stubdom ioport_mapping(add=1, gport=0x8200, mport=0x{fmp:x}, nr=0x{np_ports:x}) -> rc={rc_regrant}")
        c3_dmesg = [l for l in xl_dmesg_since_ts(dmesg_mark) if "ioport_map:" in l]
        caps3_regrant, hdr3_regrant, _ = dump_ioport_caps(doms)
        print(f"after stubdom ioport_mapping(add=1):\n  {hdr3_regrant.get(hvm_id)}\n  {caps3_regrant.get(hvm_id)}\n  {hdr3_regrant.get(stub_id)}\n  {caps3_regrant.get(stub_id)}")

        print(run([IOPORT_CTL, "perm", str(stub_id), f"{fmp:x}", f"{np_ports:x}", "0"]).stdout.strip())
        caps3_final, hdr3_final, _ = dump_ioport_caps(doms)
        print(f"after revoking stubdom (libxl_pci.c:2190):\n  {hdr3_final.get(hvm_id)}\n  {caps3_final.get(hvm_id)}\n  {hdr3_final.get(stub_id)}\n  {caps3_final.get(stub_id)}")

        port_write_u8(reg0, 0x5E)
        c3_r0 = hvm.call("inb 8205")
        hvm.call("outb 8205 a7")
        c3_host_w = port_read_u8(reg0)
        print(f"after full detach window (host 0x{reg0:x}=0x5e): hvm inb(0x8205)={c3_r0}; "
              f"after outb(0x8205, 0xa7), host 0x{reg0:x}=0x{c3_host_w:02x}")
        print("case3 xl dmesg ioport_map lines:")
        for l in c3_dmesg:
            print("  " + l)

        c3_repro = (
            "{ }" in caps3_mid.get(hvm_id, "")
            and f"{fmp:x}-{fmp + np_ports - 1:x}" in caps3_mid.get(stub_id, "")
            and rc_regrant == "0"
            and f"{fmp:x}-{fmp + np_ports - 1:x}" in caps3_regrant.get(hvm_id, "")
            and "{ }" in caps3_final.get(stub_id, "")
            and f"{fmp:x}-{fmp + np_ports - 1:x}" in caps3_final.get(hvm_id, "")
            and c3_r0 == "0x5e"
            and c3_host_w == 0xA7
            and any("ioport_map:add:" in l for l in c3_dmesg)
        )
        print(f"CASE 3 IMPLICIT RE-GRANT OF d->ioport_caps: {'REPRODUCED' if c3_repro else 'NOT_REPRODUCED'}")

        hvm.call("quit")
        stub.call("quit")
        time.sleep(0.5)
        port_write_u8(reg0, 0x00)
        port_write_u8(reg1, 0x00)

        print(f"\nSUMMARY run={args.run_id}: case0=PASS case1={'REPRO' if c1_repro else 'FAIL'} "
              f"case2={'REPRO' if c2_repro else 'FAIL'} case3={'REPRO' if c3_repro else 'FAIL'}")
        return 0 if (c1_repro and c2_repro and c3_repro) else 1
    finally:
        for dom in (stub_id, hvm_id):
            if dom is not None:
                run(["xl", "destroy", str(dom)], check=False)


if __name__ == "__main__":
    sys.exit(main())
