#!/usr/bin/env python3
import argparse
import os
import pty
import re
import select
import subprocess
import time

PCI_BDF = "0000:00:1f.2"
AHCI_UNBIND = "/sys/bus/pci/drivers/ahci/unbind"
AHCI_BIND = "/sys/bus/pci/drivers/ahci/bind"
PIRQ_CTL = "/root/pirq_ctl"
XTF_DIR = "/opt/xtf/tests/xl053-pirq-check"

MAP_PIRQ_TYPE_MSI = 0x0
MAP_PIRQ_TYPE_GSI = 0x1
MAP_PIRQ_TYPE_MSI_SEG = 0x3
MAP_PIRQ_TYPE_MULTI_MSI = 0x4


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


def parse_bdf(bdf):
    m = re.match(r"^([0-9a-fA-F]{4}):([0-9a-fA-F]{2}):([0-9a-fA-F]{2})\.([0-7])$", bdf)
    if not m:
        raise ValueError(f"bad PCI BDF: {bdf}")
    seg, bus, dev, fn = (int(x, 16) for x in m.groups())
    segbus = (seg << 16) | bus
    devfn = (dev << 3) | fn
    return segbus, devfn


def unbind_ahci():
    drv = f"/sys/bus/pci/devices/{PCI_BDF}/driver"
    if os.path.islink(drv) and os.path.exists(AHCI_UNBIND):
        with open(AHCI_UNBIND, "w") as f:
            f.write(PCI_BDF)
        return True
    return False


def bind_ahci():
    drv = f"/sys/bus/pci/devices/{PCI_BDF}/driver"
    if not os.path.islink(drv) and os.path.exists(AHCI_BIND):
        with open(AHCI_BIND, "w") as f:
            f.write(PCI_BDF)
        return True
    return False


class XenstoreWatcher:
    def __init__(self, path):
        self.path = path
        master_fd, slave_fd = pty.openpty()
        self.master_fd = master_fd
        self.proc = subprocess.Popen(
            ["xenstore-watch", path],
            stdin=subprocess.DEVNULL,
            stdout=slave_fd,
            stderr=subprocess.DEVNULL,
            close_fds=True,
        )
        os.close(slave_fd)
        self._read_line(timeout_s=5.0)

    def _read_line(self, timeout_s):
        buf = bytearray()
        deadline = time.monotonic() + timeout_s
        while True:
            rem = deadline - time.monotonic()
            if rem <= 0:
                raise TimeoutError(f"timeout waiting on xenstore-watch {self.path}")
            r, _, _ = select.select([self.master_fd], [], [], rem)
            if not r:
                raise TimeoutError(f"timeout waiting on xenstore-watch {self.path}")
            ch = os.read(self.master_fd, 1)
            if not ch:
                raise RuntimeError(f"xenstore-watch {self.path} EOF")
            if ch == b"\n":
                return buf.decode("utf-8", errors="replace").strip()
            buf.extend(ch)

    def wait_until(self, predicate, timeout_s=15.0):
        val = xs_read(self.path)
        if predicate(val):
            return val
        deadline = time.monotonic() + timeout_s
        while True:
            rem = deadline - time.monotonic()
            if rem <= 0:
                raise TimeoutError(
                    f"timeout waiting for {self.path} predicate (last={val!r})"
                )
            self._read_line(rem)
            val = xs_read(self.path)
            if predicate(val):
                return val

    def close(self):
        try:
            self.proc.terminate()
            self.proc.wait(timeout=2)
        except Exception:
            self.proc.kill()
        os.close(self.master_fd)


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


def dump_irq_table():
    mark = last_xen_ts()
    run(["xl", "debug-keys", "i"])
    after = xl_dmesg_since_ts(mark)
    start = 0
    for idx, line in enumerate(after):
        if "IRQ information:" in line:
            start = idx
    block = after[start:]
    irqs = {}
    irq_lines = []
    for line in block:
        if "Direct vector information:" in line:
            break
        m = re.search(r"IRQ:\s*(\d+)\s+vec:([0-9a-fA-F]+)\s+(\S+)", line)
        if m:
            irq_num = int(m.group(1))
            irqs[irq_num] = (m.group(2), m.group(3), line)
            irq_lines.append(line)
    return irqs, irq_lines


def dump_irq_caps(domids):
    mark = last_xen_ts()
    run(["xl", "debug-keys", "q"])
    after = xl_dmesg_since_ts(mark)
    start = 0
    for idx, line in enumerate(after):
        if "'q' pressed -> dumping domain info" in line:
            start = idx
    block = after[start:]
    caps = {}
    cur_dom = None
    for line in block:
        m = re.search(r"Rangesets belonging to domain (\d+):", line)
        if m:
            cur_dom = int(m.group(1))
            continue
        if cur_dom in domids and "Interrupts" in line:
            caps[cur_dom] = line
    return caps


def probe_next_dynamic_irq(segbus, devfn):
    irqs_before, _ = dump_irq_table()
    p = run(
        [
            PIRQ_CTL,
            "map_msi",
            "0",
            "-1",
            "-1",
            hex(segbus),
            hex(devfn),
            "0",
            "0",
        ]
    )
    map_line = p.stdout.strip()
    m = re.search(r"pirq_out=(\d+)", map_line)
    if not m:
        raise RuntimeError(f"could not parse pirq_out from: {map_line}")
    pirq_out = int(m.group(1))

    irqs_during, _ = dump_irq_table()
    caps = dump_irq_caps({0})
    dyn_irqs = sorted(k for k in irqs_during if k >= 24)
    new_irqs = sorted(k for k in irqs_during if k >= 24 and k not in irqs_before)
    if len(new_irqs) != 1:
        raise RuntimeError(
            f"expected 1 newly mapped dynamic IRQ in debug-key i, got {new_irqs} "
            f"(before={sorted(k for k in irqs_before if k >= 24)}, during={dyn_irqs})"
        )
    probed_irq = new_irqs[0]
    probed_irq_line = irqs_during[probed_irq][2]

    u = run([PIRQ_CTL, "unmap", "0", str(pirq_out)])
    unmap_line = u.stdout.strip()
    caps_after = dump_irq_caps({0})
    return {
        "map_line": map_line,
        "pirq_out": pirq_out,
        "probed_irq": probed_irq,
        "probed_irq_line": probed_irq_line,
        "dom0_caps_during": caps.get(0, ""),
        "unmap_line": unmap_line,
        "dom0_caps_after": caps_after.get(0, ""),
        "dyn_irqs_during": dyn_irqs,
    }


def domid_by_name(name):
    p = run(["xl", "domid", name])
    return int(p.stdout.strip())


def create_paused_domain(name, env):
    cfg_path = f"/tmp/{name}.cfg"
    bin_path = f"{XTF_DIR}/test-{env}-xl053-pirq-check"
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
    xs_write(f"/local/domain/{domid}/data/mode", "server")
    return domid


def unpause_and_wait_ready(domid):
    ready_path = f"/local/domain/{domid}/data/ready"
    watcher = XenstoreWatcher(ready_path)
    try:
        run(["xl", "unpause", str(domid)])
        return watcher.wait_until(lambda v: bool(v), timeout_s=20.0)
    finally:
        watcher.close()


class GuestRPC:
    def __init__(self, domid, label):
        self.domid = domid
        self.label = label
        self.seq = 0

    def call(self, cmd, timeout_s=15.0):
        self.seq += 1
        seq = self.seq
        res_path = f"/local/domain/{self.domid}/data/res"
        prefix = f"{seq} "
        watcher = XenstoreWatcher(res_path)
        try:
            xs_write(f"/local/domain/{self.domid}/data/cmd", f"{seq} {cmd}")
            val = watcher.wait_until(
                lambda v: bool(v) and v.startswith(prefix), timeout_s=timeout_s
            )
            return val[len(prefix) :]
        finally:
            watcher.close()


def parse_rc_pirq(resp):
    m = re.match(r"^rc=(-?\d+)\s+pirq=(-?\d+)$", resp.strip())
    if not m:
        raise RuntimeError(f"unexpected guest response: {resp!r}")
    return int(m.group(1)), int(m.group(2))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run-id", type=int, default=1)
    ap.add_argument("--gsi", type=int, default=10)
    args = ap.parse_args()

    segbus, devfn = parse_bdf(PCI_BDF)
    boot_id = open("/proc/sys/kernel/random/boot_id").read().strip()
    ksm_run = open("/sys/kernel/mm/ksm/run").read().strip()

    print(f"=== XL-053 X44-0146-02 live verification run {args.run_id} ===")
    print(
        f"host={os.uname().nodename} boot_id={boot_id} ksm_run={ksm_run} "
        f"probe_pci={PCI_BDF} segbus=0x{segbus:x} devfn=0x{devfn:x}"
    )

    unbound = unbind_ahci()
    print(f"[setup] unbind_ahci({PCI_BDF})={unbound}")

    created_names = []

    try:
        print("\n--- CASE 0: Normal-use baseline & error-path cleanup ---")
        p0_a = probe_next_dynamic_irq(segbus, devfn)
        p0_b = probe_next_dynamic_irq(segbus, devfn)
        print(f"[case0-probe1] {p0_a['map_line']}")
        print(f"[case0-probe1] debug-key i: {p0_a['probed_irq_line']}")
        print(f"[case0-probe1] dom0 caps during: {p0_a['dom0_caps_during']}")
        print(f"[case0-probe1] {p0_a['unmap_line']}")
        print(f"[case0-probe1] dom0 caps after : {p0_a['dom0_caps_after']}")
        print(
            f"[case0-probe2] {p0_b['map_line']} -> probed_irq={p0_b['probed_irq']} "
            f"(expected same IRQ {p0_a['probed_irq']} reused after clean unmap)"
        )
        base_irq = p0_b["probed_irq"]
        assert p0_a["probed_irq"] == p0_b["probed_irq"], (
            f"normal unmap did not recycle IRQ: {p0_a['probed_irq']} vs {p0_b['probed_irq']}"
        )

        hvm1_name = f"xl053-hvm1-r{args.run_id}"
        stub1_name = f"xl053-stub1-r{args.run_id}"
        unpriv_name = f"xl053-unpriv-r{args.run_id}"
        for nm in (unpriv_name, stub1_name, hvm1_name):
            run(["xl", "destroy", nm], check=False)
        created_names.extend([hvm1_name, stub1_name, unpriv_name])

        hvm1 = create_paused_domain(hvm1_name, "hvm64")
        stub1 = create_paused_domain(stub1_name, "pv64")
        unpriv1 = create_paused_domain(unpriv_name, "pv64")

        st_out = run([PIRQ_CTL, "set_target", str(stub1), str(hvm1)]).stdout.strip()
        print(f"[setup-d1] hvm1={hvm1} stub1={stub1} unpriv1={unpriv1} | {st_out}")

        unpause_and_wait_ready(hvm1)
        unpause_and_wait_ready(stub1)
        unpause_and_wait_ready(unpriv1)

        stub1_rpc = GuestRPC(stub1, "stub1")
        unpriv1_rpc = GuestRPC(unpriv1, "unpriv1")

        u_resp = unpriv1_rpc.call(f"map {hvm1} {MAP_PIRQ_TYPE_MSI} -1 2 0 0 0")
        u_rc, _ = parse_rc_pirq(u_resp)
        u_caps = dump_irq_caps({unpriv1})
        print(
            f"[case0-xsm] unpriv dom{unpriv1} map(dom={hvm1}, MSI, idx=-1, pirq=2) -> "
            f"{u_resp} | caps: {u_caps.get(unpriv1, '')}"
        )
        assert u_rc == -1, f"expected -EPERM (-1), got {u_rc}"
        run(["xl", "destroy", str(unpriv1)])
        created_names.remove(unpriv_name)

        err_resp = stub1_rpc.call(f"map {hvm1} {MAP_PIRQ_TYPE_MSI} -1 -1 0 0xf8 0")
        err_rc, _ = parse_rc_pirq(err_resp)
        caps_after_err = dump_irq_caps({hvm1, stub1})
        print(
            f"[case0-err-cleanup] stub dom{stub1} map(dom={hvm1}, MSI, idx=-1, pirq=-1, bdf=00:1f.0) -> "
            f"{err_resp} | stub caps: {caps_after_err.get(stub1, '')}"
        )
        assert err_rc == -19, f"expected -ENODEV (-19), got {err_rc}"
        print("CASE 0 NORMAL-USE & BOUNDARY CHECKS: PASS")

        print("\n--- CASE 1: Pre-mapped pirq=2 on HVM domain without PCI passthrough ---")
        caps_before_c1 = dump_irq_caps({hvm1, stub1})
        print(f"[case1-before] hvm dom{hvm1} caps : {caps_before_c1.get(hvm1, '')}")
        print(f"[case1-before] stub dom{stub1} caps: {caps_before_c1.get(stub1, '')}")

        mark_c1 = last_xen_ts()
        c1_calls = [
            ("MAP_PIRQ_TYPE_MSI", MAP_PIRQ_TYPE_MSI, 0),
            ("MAP_PIRQ_TYPE_MSI_SEG", MAP_PIRQ_TYPE_MSI_SEG, 0),
            ("MAP_PIRQ_TYPE_MULTI_MSI", MAP_PIRQ_TYPE_MULTI_MSI, 1),
        ]
        c1_rcs = []
        for tname, tval, entry_nr in c1_calls:
            resp = stub1_rpc.call(f"map {hvm1} {tval} -1 2 0 0 {entry_nr}")
            rc, pirq_out = parse_rc_pirq(resp)
            c1_rcs.append((tname, rc, pirq_out))
            print(
                f"[case1-call] stub dom{stub1} -> dom{hvm1} type={tname}({tval}) "
                f"idx=-1 pirq=2 entry_nr={entry_nr} => {resp}"
            )

        dmesg_c1 = [
            ln for ln in xl_dmesg_since_ts(mark_c1) if "already mapped" in ln or "irq.c" in ln
        ]
        for ln in dmesg_c1:
            print(f"[case1-xen-dmesg] {ln}")

        caps_during_c1 = dump_irq_caps({hvm1, stub1})
        irqs_during_c1, _ = dump_irq_table()
        print(f"[case1-before-destroy] hvm dom{hvm1} caps : {caps_during_c1.get(hvm1, '')}")
        print(f"[case1-before-destroy] stub dom{stub1} caps: {caps_during_c1.get(stub1, '')}")
        print(
            f"[case1-before-destroy] debug-key i dynamic IRQs visible: "
            f"{sorted(k for k in irqs_during_c1 if k >= 24)}"
        )

        run(["xl", "destroy", str(stub1)])
        created_names.remove(stub1_name)
        run(["xl", "destroy", str(hvm1)])
        created_names.remove(hvm1_name)

        doms_after_c1 = [
            ln.split()[0] for ln in run(["xl", "list"]).stdout.splitlines()[1:] if ln.strip()
        ]
        p1 = probe_next_dynamic_irq(segbus, devfn)
        leaked_c1 = p1["probed_irq"] - base_irq
        print(f"[case1-after-destroy] xl list domains: {doms_after_c1}")
        print(f"[case1-after-destroy] dom0 probe: {p1['map_line']}")
        print(f"[case1-after-destroy] debug-key i: {p1['probed_irq_line']}")
        print(f"[case1-after-destroy] dom0 caps during probe: {p1['dom0_caps_during']}")
        print(
            f"[case1-result] no-passthrough pirq=2 next free dynamic IRQ {base_irq} -> "
            f"{p1['probed_irq']} (leaked_count={leaked_c1}; pirq=2 is unmapped because "
            f"irq_to_vector(2)==-1)"
        )

        print("\n--- CASE 2: Target HVM domain with already-mapped passthrough pirq=32 ---")
        base_c2 = p1["probed_irq"]
        hvm2_name = f"xl053-hvm2-r{args.run_id}"
        stub2_name = f"xl053-stub2-r{args.run_id}"
        for nm in (stub2_name, hvm2_name):
            run(["xl", "destroy", nm], check=False)
        created_names.extend([hvm2_name, stub2_name])

        hvm2 = create_paused_domain(hvm2_name, "hvm64")
        stub2 = create_paused_domain(stub2_name, "pv64")
        st2_out = run([PIRQ_CTL, "set_target", str(stub2), str(hvm2)]).stdout.strip()
        gsi_out = run([PIRQ_CTL, "map_gsi", str(hvm2), str(args.gsi), "32"]).stdout.strip()
        print(f"[case2-setup] hvm2={hvm2} stub2={stub2} | {st2_out} | {gsi_out}")

        unpause_and_wait_ready(hvm2)
        unpause_and_wait_ready(stub2)
        stub2_rpc = GuestRPC(stub2, "stub2")

        irqs_gsi_mapped, _ = dump_irq_table()
        if args.gsi in irqs_gsi_mapped:
            print(f"[case2-setup] debug-key i GSI {args.gsi}: {irqs_gsi_mapped[args.gsi][2]}")
        caps_before_c2 = dump_irq_caps({hvm2, stub2})
        print(f"[case2-before] hvm dom{hvm2} caps : {caps_before_c2.get(hvm2, '')}")
        print(f"[case2-before] stub dom{stub2} caps: {caps_before_c2.get(stub2, '')}")

        mark_c2 = last_xen_ts()
        c2_calls = [
            ("MAP_PIRQ_TYPE_MSI#1", MAP_PIRQ_TYPE_MSI, 0),
            ("MAP_PIRQ_TYPE_MSI#2", MAP_PIRQ_TYPE_MSI, 0),
            ("MAP_PIRQ_TYPE_MSI_SEG", MAP_PIRQ_TYPE_MSI_SEG, 0),
            ("MAP_PIRQ_TYPE_MULTI_MSI", MAP_PIRQ_TYPE_MULTI_MSI, 1),
        ]
        c2_rcs = []
        for tname, tval, entry_nr in c2_calls:
            resp = stub2_rpc.call(f"map {hvm2} {tval} -1 32 0 0 {entry_nr}")
            rc, pirq_out = parse_rc_pirq(resp)
            c2_rcs.append((tname, rc, pirq_out))
            print(
                f"[case2-call] stub dom{stub2} -> dom{hvm2} type={tname}({tval}) "
                f"idx=-1 pirq=32 entry_nr={entry_nr} => {resp}"
            )

        dmesg_c2 = [
            ln for ln in xl_dmesg_since_ts(mark_c2) if "already mapped" in ln or "irq.c" in ln
        ]
        for ln in dmesg_c2:
            print(f"[case2-xen-dmesg] {ln}")

        caps_during_c2 = dump_irq_caps({hvm2, stub2})
        irqs_during_c2, _ = dump_irq_table()
        print(f"[case2-before-destroy] hvm dom{hvm2} caps : {caps_during_c2.get(hvm2, '')}")
        print(f"[case2-before-destroy] stub dom{stub2} caps: {caps_during_c2.get(stub2, '')}")
        print(
            f"[case2-before-destroy] debug-key i dynamic IRQs visible: "
            f"{sorted(k for k in irqs_during_c2 if k >= 24)}"
        )

        run(["xl", "destroy", str(stub2)])
        created_names.remove(stub2_name)
        run(["xl", "destroy", str(hvm2)])
        created_names.remove(hvm2_name)

        doms_after_c2 = [
            ln.split()[0] for ln in run(["xl", "list"]).stdout.splitlines()[1:] if ln.strip()
        ]
        irqs_after_c2, _ = dump_irq_table()
        p2 = probe_next_dynamic_irq(segbus, devfn)
        leaked_c2 = p2["probed_irq"] - base_c2
        print(f"[case2-after-destroy] xl list domains: {doms_after_c2}")
        if args.gsi in irqs_after_c2:
            print(
                f"[case2-after-destroy] debug-key i GSI {args.gsi}: "
                f"{irqs_after_c2[args.gsi][2]}"
            )
        print(f"[case2-after-destroy] dom0 probe: {p2['map_line']}")
        print(f"[case2-after-destroy] debug-key i: {p2['probed_irq_line']}")
        print(f"[case2-after-destroy] dom0 caps during probe: {p2['dom0_caps_during']}")
        print(
            f"[case2-result] next free dynamic IRQ shifted {base_c2} -> {p2['probed_irq']} "
            f"(leaked_count={leaked_c2} across {len(c2_calls)} zero-return calls)"
        )

        c1_unmapped = all(rc == -19 for _, rc, _ in c1_rcs) and leaked_c1 == 0
        c2_repro = (
            all(rc == 0 and po == 32 for _, rc, po in c2_rcs)
            and leaked_c2 == len(c2_calls)
        )
        if c2_repro:
            print(
                f"\nVERDICT RUN {args.run_id}: REPRODUCED "
                f"(c1_no_pt_pirq2_unmapped={c1_unmapped}, "
                f"c2_mapped_pirq_leaked={leaked_c2} dynamic IRQs "
                f"{base_c2}..{p2['probed_irq'] - 1} remained reserved after domain destruction)"
            )
        else:
            print(
                f"\nVERDICT RUN {args.run_id}: NOT_REPRODUCED "
                f"(c1_unmapped={c1_unmapped} leaked_c1={leaked_c1}, "
                f"c2_repro={c2_repro} leaked_c2={leaked_c2})"
            )

    finally:
        for nm in list(reversed(created_names)):
            run(["xl", "destroy", nm], check=False)
        rebound = bind_ahci()
        irqs_end, _ = dump_irq_table()
        ahci_irqs = [
            ln for k, (_, t, ln) in sorted(irqs_end.items()) if k >= 24 and "PCI-MSI " in ln
        ]
        print(f"[cleanup] bind_ahci({PCI_BDF})={rebound}")
        for ln in ahci_irqs:
            print(f"[cleanup] debug-key i ahci MSI: {ln}")


if __name__ == "__main__":
    main()
