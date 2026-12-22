#!/usr/bin/env python3
import argparse
import ctypes
import datetime
import glob
import os
import subprocess
import sys
import time

ALPH = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
INV33 = pow(33, -1, 1 << 32)
P33_4 = pow(33, 4, 1 << 32)


def djb2(s: bytes) -> int:
    h = 5381
    for b in s:
        h = ((h * 33) + b) & 0xFFFFFFFF
    return h


def ht_hash(h: int) -> int:
    i = h & 0xFFFFFFFF
    i = (i + (~(i << 9) & 0xFFFFFFFF)) & 0xFFFFFFFF
    i = (i ^ (((i >> 14) | (i << 18)) & 0xFFFFFFFF)) & 0xFFFFFFFF
    i = (i + ((i << 4) & 0xFFFFFFFF)) & 0xFFFFFFFF
    i = (i ^ (((i >> 10) | (i << 22)) & 0xFFFFFFFF)) & 0xFFFFFFFF
    return i


def find_steer(prefix: bytes, suffix: bytes, target_hash: int) -> str:
    need = target_hash
    for b in reversed(suffix):
        need = ((need - b) * INV33) & 0xFFFFFFFF
    h0 = djb2(prefix)
    left = {}
    cnt = 0
    for a in ALPH:
        ha = (h0 * 33 + a) & 0xFFFFFFFF
        for b in ALPH:
            hb = (ha * 33 + b) & 0xFFFFFFFF
            for c in ALPH:
                hc = (hb * 33 + c) & 0xFFFFFFFF
                for d in ALPH:
                    hd = (hc * 33 + d) & 0xFFFFFFFF
                    left[(hd * P33_4) & 0xFFFFFFFF] = bytes((a, b, c, d))
                    cnt += 1
                    if cnt >= 150000:
                        break
                if cnt >= 150000:
                    break
            if cnt >= 150000:
                break
        if cnt >= 150000:
            break
    for e in ALPH:
        for f in ALPH:
            pf = (e * 33 + f) & 0xFFFFFFFF
            for g in ALPH:
                pg = (pf * 33 + g) & 0xFFFFFFFF
                for h in ALPH:
                    ph = (pg * 33 + h) & 0xFFFFFFFF
                    want = (need - ph) & 0xFFFFFFFF
                    if want in left:
                        s = left[want] + bytes((e, f, g, h))
                        assert djb2(prefix + s + suffix) == target_hash
                        return s.decode()
    raise RuntimeError("failed to find DJB2 steering string")


def sh(cmd, check=True):
    p = subprocess.run(cmd, shell=isinstance(cmd, str), text=True, capture_output=True)
    if check and p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {cmd}\nstdout={p.stdout}\nstderr={p.stderr}")
    return p


def xs_read(path):
    p = subprocess.run(["xenstore-read", path], text=True, capture_output=True)
    if p.returncode != 0:
        return None
    return p.stdout.rstrip("\n")


def xs_write(path, val):
    sh(["xenstore-write", path, val])


def wait_state(domid, wanted, timeout_s=120.0):
    path = f"/local/domain/{domid}/attr/state"
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        val = xs_read(path)
        if val == wanted:
            return
        time.sleep(0.02)
    raise TimeoutError(f"dom {domid} state did not reach {wanted!r} (last={xs_read(path)!r})")


def wait_dom_gone(name, timeout_s=15.0):
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        p = subprocess.run(["xl", "domid", name], text=True, capture_output=True)
        if p.returncode != 0:
            return
        time.sleep(0.05)
    subprocess.run(["xl", "destroy", name], text=True, capture_output=True)


def xenstored_pid():
    return int(open("/var/run/xen/xenstored.pid").read().strip())


def schedstat_cpu_ns(pid):
    parts = open(f"/proc/{pid}/schedstat").read().split()
    return int(parts[0])


def tail_matching(log_path, needle):
    if not os.path.exists(log_path):
        return "<log missing>"
    lines = [ln.rstrip("\n") for ln in open(log_path, errors="replace") if needle in ln]
    return lines[-1] if lines else "<no matching line>"


def parse_iso_us(line):
    ts = line.split()[0]
    dt = datetime.datetime.fromisoformat(ts)
    return int(dt.timestamp() * 1_000_000)


def run_dom0_xs_bench(target_path, ctrl_path, nreads, pid):
    lib_candidates = sorted(glob.glob("/usr/lib*/libxenstore.so*")) + sorted(
        glob.glob("/usr/lib/*/libxenstore.so*")
    )
    lib = None
    for cand in lib_candidates:
        try:
            lib = ctypes.CDLL(cand)
            break
        except OSError:
            continue
    if lib is None:
        return None

    lib.xs_open.argtypes = [ctypes.c_ulong]
    lib.xs_open.restype = ctypes.c_void_p
    lib.xs_close.argtypes = [ctypes.c_void_p]
    lib.xs_read.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_char_p, ctypes.POINTER(ctypes.c_uint)]
    lib.xs_read.restype = ctypes.c_void_p
    libc = ctypes.CDLL("libc.so.6")
    libc.free.argtypes = [ctypes.c_void_p]

    h = lib.xs_open(0)
    if not h:
        return None
    try:
        sz = ctypes.c_uint(0)
        tp = target_path.encode()
        cp = ctrl_path.encode()

        for _ in range(100):
            ptr = lib.xs_read(h, 0, tp, ctypes.byref(sz))
            if ptr:
                libc.free(ptr)
            ptr = lib.xs_read(h, 0, cp, ctypes.byref(sz))
            if ptr:
                libc.free(ptr)

        rounds = 20
        per_round = max(1, nreads // rounds)
        total = rounds * per_round
        target_ns = 0
        ctrl_ns = 0
        target_cpu_ns = 0
        ctrl_cpu_ns = 0
        ok_t = 0
        ok_c = 0

        for _ in range(rounds):
            c0 = schedstat_cpu_ns(pid)
            t0 = time.monotonic_ns()
            for _ in range(per_round):
                ptr = lib.xs_read(h, 0, tp, ctypes.byref(sz))
                if ptr:
                    ok_t += 1
                    libc.free(ptr)
            t1 = time.monotonic_ns()
            c1 = schedstat_cpu_ns(pid)
            target_ns += (t1 - t0)
            target_cpu_ns += (c1 - c0)

            c2 = schedstat_cpu_ns(pid)
            t2 = time.monotonic_ns()
            for _ in range(per_round):
                ptr = lib.xs_read(h, 0, cp, ctypes.byref(sz))
                if ptr:
                    ok_c += 1
                    libc.free(ptr)
            t3 = time.monotonic_ns()
            c3 = schedstat_cpu_ns(pid)
            ctrl_ns += (t3 - t2)
            ctrl_cpu_ns += (c3 - c2)

        return {
            "nreads": total,
            "target_us": target_ns // 1000,
            "target_ns": target_ns // total,
            "target_cpu_us": target_cpu_ns // 1000,
            "target_cpu_ns": target_cpu_ns // total,
            "ok_target": ok_t,
            "ctrl_us": ctrl_ns // 1000,
            "ctrl_ns": ctrl_ns // total,
            "ctrl_cpu_us": ctrl_cpu_ns // 1000,
            "ctrl_cpu_ns": ctrl_cpu_ns // total,
            "ok_ctrl": ok_c,
        }
    finally:
        lib.xs_close(h)


def run_check_store(pid):
    cur_p = sh(["journalctl", "-u", "xenstored", "-n", "1", "--show-cursor", "--no-pager"])
    cursor = None
    for ln in cur_p.stdout.splitlines():
        if ln.startswith("-- cursor: "):
            cursor = ln[len("-- cursor: "):].strip()

    cpu0 = schedstat_cpu_ns(pid)
    t0 = time.monotonic_ns()
    sh(["xenstore-control", "check"])
    t1 = time.monotonic_ns()
    cpu1 = schedstat_cpu_ns(pid)

    time.sleep(0.05)
    jcmd = ["journalctl", "-u", "xenstored", "--no-pager", "-o", "short-iso-precise"]
    if cursor:
        jcmd += [f"--after-cursor={cursor}"]
    jout = sh(jcmd).stdout.splitlines()
    start_ln = next((ln for ln in jout if "Checking store ..." in ln), None)
    end_ln = next((ln for ln in jout if "Checking store complete." in ln), None)
    j_us = None
    if start_ln and end_ln:
        j_us = parse_iso_us(end_ln) - parse_iso_us(start_ln)

    return {
        "wall_us": (t1 - t0) // 1000,
        "cpu_us": (cpu1 - cpu0) // 1000,
        "journal_us": j_us,
        "start_ln": start_ln,
        "end_ln": end_ln,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run-id", required=True)
    ap.add_argument("--order", choices=["baseline-first", "collide-first"], default="baseline-first")
    ap.add_argument("--nreads", type=int, default=10000)
    ap.add_argument("--self-reads", type=int, default=2000)
    ap.add_argument("--dom0-reads", type=int, default=5000)
    args = ap.parse_args()

    pid = xenstored_pid()
    boot_id = open("/proc/sys/kernel/random/boot_id").read().strip()
    ksm = open("/sys/kernel/mm/ksm/run").read().strip()
    total0 = len(sh(["xenstore-ls", "-f", "/"]).stdout.splitlines())
    print(f"=== RUN {args.run_id} order={args.order} dom0_boot_id={boot_id} ksm={ksm} xenstored_pid={pid} initial_nodes={total0} ===")
    print(sh(["xenstore-control", "quota"]).stdout.strip())

    reader_cfg = "/opt/xtf/tests/xl034n-reader/test-pv64-xl034n-reader.cfg"
    writer_cfg = "/opt/xtf/tests/xl034n-writer/test-pv64-xl034n-writer.cfg"
    reader_log = "/var/log/xen/console/guest-test-pv64-xl034n-reader.log"
    writer_log = "/var/log/xen/console/guest-test-pv64-xl034n-writer.log"

    subprocess.run(["xl", "destroy", "test-pv64-xl034n-reader"], capture_output=True)
    subprocess.run(["xl", "destroy", "test-pv64-xl034n-writer"], capture_output=True)
    for lp in (reader_log, writer_log):
        if os.path.exists(lp):
            os.unlink(lp)

    sh(["xl", "create", reader_cfg])
    domB = int(sh(["xl", "domid", "test-pv64-xl034n-reader"]).stdout.strip())
    wait_state(domB, "ready")
    target_path = f"/local/domain/{domB}/data/probe"
    ctrl_path = f"/local/domain/{domB}/data/ctrl"
    assert xs_read(target_path) == "target_ok"
    assert xs_read(ctrl_path) == "ctrl_ok"
    th = djb2(target_path.encode())
    tht = ht_hash(th)

    miss_collide = find_steer(f"/local/domain/{domB}/data/".encode(), b"", th)
    miss_base = "miss0000"
    assert djb2(f"/local/domain/{domB}/data/{miss_collide}".encode()) == th
    assert djb2(f"/local/domain/{domB}/data/{miss_base}".encode()) != th
    print(f"domB={domB} target={target_path} djb2=0x{th:08x} ht_hash=0x{tht:08x} miss_collide=data/{miss_collide}")

    try:
        cpu0 = schedstat_cpu_ns(pid)
        xs_write(f"/local/domain/{domB}/attr/cmd", f"bench idle {args.nreads} data/{miss_base}")
        wait_state(domB, "done:idle")
        cpu1 = schedstat_cpu_ns(pid)
        print(f"[idle] {tail_matching(reader_log, 'READER bench tag=idle')} xenstored_cpu_us={(cpu1 - cpu0) // 1000}")
        chk_idle = run_check_store(pid)
        print(f"[idle] check_store wall_us={chk_idle['wall_us']} cpu_us={chk_idle['cpu_us']} journal_us={chk_idle['journal_us']}")
        print(f"  J1: {chk_idle['start_ln']}")
        print(f"  J2: {chk_idle['end_ln']}")

        modes = ["baseline", "collide"] if args.order == "baseline-first" else ["collide", "baseline"]
        for mode in modes:
            print(f"\n--- PHASE {mode} ---")
            if os.path.exists(writer_log):
                os.unlink(writer_log)
            sh(["xl", "create", writer_cfg])
            domA = int(sh(["xl", "domid", "test-pv64-xl034n-writer"]).stdout.strip())
            wait_state(domA, "ready")

            if mode == "collide":
                pref = (
                    f"/local/domain/{domA}/data/"
                    + "/".join(["a" * 450] * 4)
                    + "/EzEzEzEz/"
                ).encode()
                steer = find_steer(pref, b"Ez" * 6, th)
                miss_rel = f"data/{miss_collide}"
            else:
                steer = "AAAAAAAA"
                miss_rel = f"data/{miss_base}"

            try:
                cpu0 = schedstat_cpu_ns(pid)
                xs_write(
                    f"/local/domain/{domA}/attr/cmd",
                    f"populate {mode} {steer} 16 60 450 4 {args.self_reads}",
                )
                wait_state(domA, "populated", timeout_s=180.0)
                cpu1 = schedstat_cpu_ns(pid)
                print(f"[{mode}] domA={domA} steer={steer} xenstored_populate_cpu_us={(cpu1 - cpu0) // 1000}")
                print(f"[{mode}] {tail_matching(writer_log, 'WRITER populated')}")
                print(sh(["xenstore-control", "quota", str(domA)]).stdout.strip())

                all_nodes = sh(["xenstore-ls", "-f", "/"]).stdout.splitlines()
                doma_leaves = [
                    ln.split(" = ", 1)[0]
                    for ln in all_nodes
                    if ln.startswith(f"/local/domain/{domA}/data/" + "a" * 450)
                    and len(ln.split(" = ", 1)[0]) > 1840
                ]
                uniq_h = {djb2(p.encode()) for p in doma_leaves}
                uniq_ht = {ht_hash(h) for h in uniq_h}
                uniq_len = {len(p) for p in doma_leaves}
                print(
                    f"[{mode}] store_total_nodes={len(all_nodes)} doma_leaves={len(doma_leaves)} "
                    f"leaf_lens={sorted(uniq_len)} unique_djb2={len(uniq_h)} unique_ht_hash={len(uniq_ht)} "
                    f"matches_target={th in uniq_h}"
                )
                for sample in doma_leaves[:3]:
                    sh_d = djb2(sample.encode())
                    print(f"  sample len={len(sample)} djb2=0x{sh_d:08x} ht=0x{ht_hash(sh_d):08x} tail=...{sample[-40:]}")

                cpu0 = schedstat_cpu_ns(pid)
                xs_write(f"/local/domain/{domB}/attr/cmd", f"bench {mode} {args.nreads} {miss_rel}")
                wait_state(domB, f"done:{mode}", timeout_s=180.0)
                cpu1 = schedstat_cpu_ns(pid)
                print(f"[{mode}] {tail_matching(reader_log, f'READER bench tag={mode}')} xenstored_cpu_us={(cpu1 - cpu0) // 1000}")

                d0b = run_dom0_xs_bench(target_path, ctrl_path, args.dom0_reads, pid)
                if d0b:
                    print(
                        f"[{mode}] DOM0_XS_READ nreads={d0b['nreads']} "
                        f"target_us={d0b['target_us']} target_ns={d0b['target_ns']} target_cpu_ns={d0b['target_cpu_ns']} ok_target={d0b['ok_target']} "
                        f"ctrl_us={d0b['ctrl_us']} ctrl_ns={d0b['ctrl_ns']} ctrl_cpu_ns={d0b['ctrl_cpu_ns']} ok_ctrl={d0b['ok_ctrl']}"
                    )

                cpu0 = schedstat_cpu_ns(pid)
                xs_write(f"/local/domain/{domA}/attr/cmd", "self_read")
                wait_state(domA, "self_read_done", timeout_s=180.0)
                cpu1 = schedstat_cpu_ns(pid)
                print(f"[{mode}] {tail_matching(writer_log, 'WRITER self_read')} xenstored_cpu_us={(cpu1 - cpu0) // 1000}")

                chk = run_check_store(pid)
                print(f"[{mode}] CHECK_STORE wall_us={chk['wall_us']} cpu_us={chk['cpu_us']} journal_us={chk['journal_us']}")
                print(f"  J1: {chk['start_ln']}")
                print(f"  J2: {chk['end_ln']}")

                cpu0 = schedstat_cpu_ns(pid)
                xs_write(f"/local/domain/{domA}/attr/cmd", "rm_tree")
                wait_state(domA, "rm_done", timeout_s=180.0)
                cpu1 = schedstat_cpu_ns(pid)
                print(f"[{mode}] {tail_matching(writer_log, 'WRITER rm_tree')} xenstored_cpu_us={(cpu1 - cpu0) // 1000}")

                xs_write(f"/local/domain/{domA}/attr/cmd", "exit")
                wait_dom_gone("test-pv64-xl034n-writer")
            finally:
                subprocess.run(["xl", "destroy", "test-pv64-xl034n-writer"], capture_output=True)

        xs_write(f"/local/domain/{domB}/attr/cmd", "exit")
        wait_dom_gone("test-pv64-xl034n-reader")
    finally:
        subprocess.run(["xl", "destroy", "test-pv64-xl034n-reader"], capture_output=True)

    final_nodes = len(sh(["xenstore-ls", "-f", "/"]).stdout.splitlines())
    print(f"\n=== END RUN {args.run_id} final_nodes={final_nodes} ===")


if __name__ == "__main__":
    main()
