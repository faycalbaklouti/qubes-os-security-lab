#!/usr/bin/env python3
import argparse
import json
import os
import re
import subprocess
import sys
import time


def run(cmd, check=True, timeout=60):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if check and p.returncode != 0:
        raise RuntimeError(
            f"cmd failed (rc={p.returncode}): {' '.join(cmd)}\n"
            f"stdout: {p.stdout}\nstderr: {p.stderr}"
        )
    return p


def xs_read(path):
    p = run(["xenstore-read", path], check=False)
    if p.returncode != 0:
        return None
    return p.stdout.strip()


def xs_write(path, val):
    run(["xenstore-write", path, str(val)])


def get_xspid():
    return int(run(["pidof", "xenstored"]).stdout.strip().split()[0])


def read_proc_status(pid):
    out = {}
    with open(f"/proc/{pid}/status") as f:
        for line in f:
            for k in ("VmSize", "VmRSS", "RssAnon", "VmData", "VmHWM"):
                if line.startswith(k + ":"):
                    out[k] = line.split(":", 1)[1].strip()
    return out


def get_journal_cursor():
    p = run(["journalctl", "--sync"], check=False)
    p = run(["journalctl", "-t", "xenstored", "-n", "0", "--show-cursor"])
    for line in p.stdout.splitlines():
        if line.startswith("-- cursor: "):
            return line[len("-- cursor: "):].strip()
    return None


def get_journal_since(cursor):
    run(["journalctl", "--sync"], check=False)
    cmd = ["journalctl", "-t", "xenstored", "--no-pager"]
    if cursor:
        cmd += ["--after-cursor", cursor]
    return run(cmd).stdout


def take_memreport(path):
    if os.path.exists(path):
        os.unlink(path)
    run(["xenstore-control", "memreport", path])
    text = open(path).read()
    total_m = re.search(
        r"full talloc report on 'null_context' \(total (\d+) bytes in (\d+) blocks\)",
        text,
    )
    nodes_m = re.search(
        r"^\s+nodes\s+contains\s+(\d+) bytes in\s+(\d+) blocks",
        text,
        re.MULTILINE,
    )
    tx_keys = re.findall(r"^\s+(\d+//\S+)\s+contains\s+(\d+) bytes", text, re.MULTILINE)
    return {
        "total_bytes": int(total_m.group(1)) if total_m else -1,
        "total_blocks": int(total_m.group(2)) if total_m else -1,
        "nodes_bytes": int(nodes_m.group(1)) if nodes_m else -1,
        "nodes_blocks": int(nodes_m.group(2)) if nodes_m else -1,
        "tx_key_count": len(tx_keys),
        "tx_key_samples_head": tx_keys[:5],
        "tx_key_samples_tail": tx_keys[-3:] if len(tx_keys) > 5 else [],
    }


def write_xtf_cfg(path, name, env):
    bin_path = f"/opt/xtf/tests/xl045-clean-store/test-{env}-xl045-clean-store"
    if env == "pv64":
        cfg = (
            f'name="{name}"\n'
            f"vcpus=1\n"
            f'type="pv"\n'
            f"memory=64\n"
            f'kernel="{bin_path}"\n'
            f'on_poweroff="destroy"\n'
            f'on_reboot="destroy"\n'
            f'on_crash="destroy"\n'
        )
    elif env == "hvm64":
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
    else:
        raise ValueError(f"unsupported env: {env}")
    with open(path, "w") as f:
        f.write(cfg)


def wait_state(domid, prefix, timeout_s=60):
    path = f"/local/domain/{domid}/data/ctl/state"
    deadline = time.monotonic() + timeout_s
    last = None
    while time.monotonic() < deadline:
        val = xs_read(path)
        if val != last:
            last = val
        if val and val.startswith(prefix):
            return val
        time.sleep(0.05)
    raise TimeoutError(f"dom{domid} did not reach state '{prefix}' (last={last!r})")


def destroy_and_wait_gone(name, domid, timeout_s=30):
    deadline = time.monotonic() + timeout_s
    t_soft = time.monotonic() + 3.0
    while time.monotonic() < t_soft:
        p = run(["xl", "domid", name], check=False)
        if p.returncode != 0:
            break
        time.sleep(0.05)
    if run(["xl", "domid", name], check=False).returncode == 0:
        run(["xl", "destroy", name], check=False)
    while time.monotonic() < deadline:
        p1 = run(["xl", "domid", name], check=False)
        p2 = run(["xenstore-control", "quota", str(domid)], check=False)
        if p1.returncode != 0 and p2.returncode != 0:
            return
        time.sleep(0.05)
    raise TimeoutError(f"domain {name} (domid {domid}) did not disappear from xenstored")


def count_orphans(journal_text):
    gens = re.findall(r"clean_store: '([^']+)' is orphaned!", journal_text)
    counts = {}
    for g in gens:
        counts[g] = counts.get(g, 0) + 1
    return len(gens), counts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["bug", "normal"], required=True)
    ap.add_argument("--env", choices=["pv64", "hvm64"], default="pv64")
    ap.add_argument("--ndirs", type=int, default=10)
    ap.add_argument("--nperdir", type=int, default=50)
    ap.add_argument("--valsize", type=int, default=1850)
    ap.add_argument("--end-mode", choices=["F", "T"], default="F")
    ap.add_argument("--perm-mode", choices=["rw", "wo"], default="rw")
    ap.add_argument("--tdb-trace", action="store_true")
    ap.add_argument("--out-dir", required=True)
    args = ap.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    xspid = get_xspid()

    pre_status = read_proc_status(xspid)
    pre_mem = take_memreport(os.path.join(args.out_dir, "memreport_pre.txt"))

    name_a = f"xl045-a-{args.env}"
    name_b = f"xl045-b-{args.env}"
    cfg_a = os.path.join(args.out_dir, "guest_a.cfg")
    cfg_b = os.path.join(args.out_dir, "guest_b.cfg")
    write_xtf_cfg(cfg_a, name_a, args.env)
    write_xtf_cfg(cfg_b, name_b, args.env)

    for nm in (name_a, name_b):
        p = f"/var/log/xen/console/guest-{nm}.log"
        if os.path.exists(p):
            os.unlink(p)

    dom_a = None
    dom_b = None
    try:
        run(["xl", "create", "-p", cfg_a])
        dom_a = int(run(["xl", "domid", name_a]).stdout.strip())
        run(["xl", "create", "-p", cfg_b])
        dom_b = int(run(["xl", "domid", name_b]).stdout.strip())

        shared = f"/local/domain/{dom_a}/data/shared"
        for k, v in (
            ("role", "A"),
            ("peer", dom_b),
            ("ndirs", args.ndirs),
            ("nperdir", args.nperdir),
            ("end_mode", args.end_mode),
            ("perm_mode", args.perm_mode),
            ("cmd", "WAIT"),
            ("state", "INIT"),
        ):
            xs_write(f"/local/domain/{dom_a}/data/ctl/{k}", v)

        for k, v in (
            ("role", "B"),
            ("shared", shared),
            ("ndirs", args.ndirs),
            ("nperdir", args.nperdir),
            ("valsize", args.valsize),
            ("cmd", "WAIT"),
            ("state", "INIT"),
        ):
            xs_write(f"/local/domain/{dom_b}/data/ctl/{k}", v)

        run(["xl", "unpause", name_a])
        st_a1 = wait_state(dom_a, "SHARED_READY")

        xs_write(f"/local/domain/{dom_b}/data/ctl/cmd", "WRITE")
        run(["xl", "unpause", name_b])
        st_b1 = wait_state(dom_b, "WRITTEN:")

        sample_perm = run(
            ["xenstore-ls", "-p", f"{shared}/d00/n00"], check=False
        ).stdout.strip()
        sample_dir_perm = run(
            ["xenstore-ls", "-p", shared], check=False
        ).stdout.splitlines()[:2]

        xs_write(f"/local/domain/{dom_a}/data/ctl/cmd", "OPEN_TX")
        st_a2 = wait_state(dom_a, "TX_OPEN:")

        if args.mode == "bug":
            xs_write(f"/local/domain/{dom_b}/data/ctl/cmd", "EXIT")
            destroy_and_wait_gone(name_b, dom_b)
            b_quota_after = run(
                ["xenstore-control", "quota", str(dom_b)], check=False
            )
            b_released = (b_quota_after.returncode != 0)
        else:
            b_released = False

        cur_before_rm = get_journal_cursor()
        xs_write(f"/local/domain/{dom_a}/data/ctl/cmd", "DO_RM")
        st_a3 = wait_state(dom_a, "DONE:", timeout_s=120)
        dorm_journal = get_journal_since(cur_before_rm)

        xs_write(f"/local/domain/{dom_a}/data/ctl/cmd", "EXIT")
        destroy_and_wait_gone(name_a, dom_a)
        if args.mode == "normal":
            xs_write(f"/local/domain/{dom_b}/data/ctl/cmd", "EXIT")
            destroy_and_wait_gone(name_b, dom_b)

        xl_list_after = run(["xl", "list"]).stdout

        cur1 = get_journal_cursor()
        chk1_out = run(["xenstore-control", "check"]).stdout.strip()
        chk1_journal = get_journal_since(cur1)

        cur2 = get_journal_cursor()
        chk2_out = run(["xenstore-control", "check"]).stdout.strip()
        chk2_journal = get_journal_since(cur2)

        tdb_trace_out = None
        if args.tdb_trace:
            tdb_path = os.path.join(args.out_dir, "xenstored_tdb.log")
            if os.path.exists(tdb_path):
                os.unlink(tdb_path)
            run(["xenstore-control", "logfile", tdb_path])
            run(["xenstore-control", "log", "+tdb"])
            run(["xenstore-control", "log", "on"])
            run(["xenstore-control", "check"])
            run(["xenstore-control", "log", "off"])
            run(["xenstore-control", "log", "-tdb"])
            tdb_trace_out = tdb_path

        post_status = read_proc_status(xspid)
        post_mem = take_memreport(os.path.join(args.out_dir, "memreport_post.txt"))

        for tag, nm in (("guest_a_console.log", name_a), ("guest_b_console.log", name_b)):
            src = f"/var/log/xen/console/guest-{nm}.log"
            if os.path.exists(src):
                with open(src, "rb") as fi, open(os.path.join(args.out_dir, tag), "wb") as fo:
                    fo.write(fi.read())

        with open(os.path.join(args.out_dir, "dorm_journal.log"), "w") as f:
            f.write(dorm_journal)
        with open(os.path.join(args.out_dir, "check1.log"), "w") as f:
            f.write(chk1_journal)
        with open(os.path.join(args.out_dir, "check2.log"), "w") as f:
            f.write(chk2_journal)

        c1_total, c1_gens = count_orphans(chk1_journal)
        c2_total, c2_gens = count_orphans(chk2_journal)

        summary = {
            "args": vars(args),
            "xspid": xspid,
            "dom_a": dom_a,
            "dom_b": dom_b,
            "states": {
                "a_shared": st_a1,
                "b_written": st_b1,
                "a_tx_open": st_a2,
                "b_released_before_rm": b_released,
                "a_done": st_a3,
            },
            "sample_dir_perm": sample_dir_perm,
            "sample_leaf_perm": sample_perm,
            "xl_list_after": xl_list_after.strip().splitlines(),
            "check1": {"cmd_out": chk1_out, "orphan_lines": c1_total, "gens": c1_gens},
            "check2": {"cmd_out": chk2_out, "orphan_lines": c2_total, "gens": c2_gens},
            "status_pre": pre_status,
            "status_post": post_status,
            "memreport_pre": pre_mem,
            "memreport_post": post_mem,
            "tdb_trace_file": tdb_trace_out,
        }
        with open(os.path.join(args.out_dir, "summary.json"), "w") as f:
            json.dump(summary, f, indent=2)
        print(json.dumps(summary, indent=2))

    finally:
        for nm in (name_a, name_b):
            if run(["xl", "domid", nm], check=False).returncode == 0:
                run(["xl", "destroy", nm], check=False)


if __name__ == "__main__":
    main()
