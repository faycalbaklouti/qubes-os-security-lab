#!/usr/bin/python3
import json
import os
import re
import shlex
import subprocess
import sys
import time

L = "/root/e2e/EXP-U62-ver"
V = "/var/tmp/exp-u62-ver"
CAP = f"{L}/captures"
LOGS = f"{L}/logs"
SA = "e2e-exp-u62-ver-sa"
TM = "e2e-exp-u62-ver-tm"
QLOG = "/var/log/qubes"
TAGS = (b"CSI_", b"OSC_", b"DCS_", b"C1_", b"C0:", b"UNI:", b"BADUTF8:",
        b"CR_SPOOF", b"U62V")
STATUS_RE = re.compile(rb"^(\S+) (pending|updating|done) (\S+)$")


def set_mode(qube, mode):
    if mode is None:
        cmd = "rm -f /root/u62v_mode"
    else:
        cmd = f"printf '%s\\n' {shlex.quote(mode)} > /root/u62v_mode"
    subprocess.run(["qvm-run", "--pass-io", "-u", "root", qube, cmd], check=True)


def command(variant, args):
    if variant == "stock":
        return ["/usr/bin/qubes-vm-update", *args], {}
    return [sys.executable, "-m", "vmupdate.vmupdate", *args], {"PYTHONPATH": f"{V}/cal-main"}


def nonprintable(line):
    return sorted({b for b in line.rstrip(b"\r") if b < 0x20 or b > 0x7E})


def scan(data):
    tagged = [line for line in data.split(b"\n") if any(t in line for t in TAGS)]
    bad = [(line[:90].decode("latin1"), [hex(b) for b in nonprintable(line)])
           for line in tagged if nonprintable(line)]
    return {
        "bytes": len(data),
        "tagged_lines": len(tagged),
        "tagged_lines_with_nonprintable": len(bad),
        "examples": bad[:12],
        "esc_bytes_total": data.count(b"\x1b"),
        "high_bytes_total": sum(1 for b in data if b >= 0x80),
    }


def attribution(out, err):
    out_lines = [line for line in out.split(b"\n") if line]
    err_lines = [line for line in err.split(b"\n") if line]
    prefixes = (SA.encode() + b":", TM.encode() + b":")
    spoof = [line for line in out_lines if b"SPOOF" in line]
    return {
        "stdout_lines": len(out_lines),
        "stdout_lines_without_dom0_prefix": [l[:90].decode("latin1") for l in out_lines
                                             if not l.startswith(prefixes)][:10],
        "spoof_lines": [l[:100].decode("latin1") for l in spoof],
        "spoof_lines_not_under_sa": [l[:100].decode("latin1") for l in spoof
                                     if not l.startswith(SA.encode() + b":")],
        "tm_stdout_lines": [l[:100].decode("latin1") for l in out_lines
                            if l.startswith(TM.encode() + b":")],
        "stderr_lines_not_status": [l[:100].decode("latin1") for l in err_lines
                                    if not STATUS_RE.match(l)][:10],
        "tm_status_values": sorted({l.decode("latin1") for l in err_lines
                                    if l.startswith(TM.encode() + b" ")}),
        "sa_final_status": [l.decode("latin1") for l in err_lines
                            if l.startswith(SA.encode() + b" done ")][-1:],
    }


def size(path):
    try:
        return os.path.getsize(path)
    except OSError:
        return 0


def read_from(path, offset):
    try:
        with open(path, "rb") as f:
            f.seek(offset)
            return f.read()
    except OSError:
        return b""


def run(name, variant, args, tty, timeout=600):
    logs = {"sa_log": f"{QLOG}/update-{SA}.log", "tm_log": f"{QLOG}/update-{TM}.log",
            "main_log": f"{QLOG}/qubes-vm-update.log"}
    offsets = {k: size(p) for k, p in logs.items()}
    cmd, extra = command(variant, args)
    env = dict(os.environ, **extra)
    rec = {"name": name, "variant": variant, "cmd": " ".join(cmd), "env": extra, "tty": tty}
    t0 = time.monotonic()
    if tty:
        ts = f"{CAP}/{name}__{variant}.typescript"
        inner = " ".join(f"{k}={shlex.quote(v)}" for k, v in extra.items())
        inner = (inner + " " if inner else "") + " ".join(shlex.quote(c) for c in cmd)
        p = subprocess.run(["script", "-q", "-e", "-c", inner, ts], stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL, timeout=timeout, env=env)
        with open(ts, "rb") as f:
            data = f.read()
        rec["capture"] = ts
        rec["tty_scan"] = scan(data)
    else:
        p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                           timeout=timeout, env=env)
        for stream, data in (("stdout", p.stdout), ("stderr", p.stderr)):
            with open(f"{CAP}/{name}__{variant}.{stream}", "wb") as f:
                f.write(data)
        rec["stdout_scan"] = scan(p.stdout)
        rec["stderr_scan"] = scan(p.stderr)
        rec["max_stdout_line_bytes"] = max((len(l) + 1 for l in p.stdout.split(b"\n")), default=0)
        rec["attribution"] = attribution(p.stdout, p.stderr)
        rec["stdout_head"] = p.stdout[:700].decode("latin1")
    rec["rc"] = p.returncode
    rec["secs"] = round(time.monotonic() - t0, 1)
    for key, path in logs.items():
        new = read_from(path, offsets[key])
        if new:
            with open(f"{LOGS}/{name}__{variant}.{key}", "wb") as f:
                f.write(new)
        rec[f"{key}_scan"] = scan(new)
    return rec


CASES = [
    ("esc_default_tty", "esc", ["--force-update", "--targets", SA], True),
    ("esc_show_tty", "esc", ["--force-update", "--show-output", "--targets", SA], True),
    ("esc_noprog_show_tty", "esc",
     ["--force-update", "--no-progress", "--show-output", "--targets", SA], True),
    ("esc_jpp_show_pipes", "esc",
     ["--force-update", "--just-print-progress", "--show-output", "--targets", f"{SA},{TM}"], False),
    ("esc_noprog_show_pipes", "esc",
     ["--force-update", "--no-progress", "--show-output", "--targets", f"{SA},{TM}"], False),
    ("fail_noprog_show_pipes", "fail",
     ["--force-update", "--no-progress", "--show-output", "--targets", SA], False),
    ("fail_show_pipes", "fail", ["--force-update", "--show-output", "--targets", SA], False),
    ("long64k_jpp_show_pipes", "long64k",
     ["--force-update", "--just-print-progress", "--show-output", "--targets", SA], False),
]

REAL_CASES = [
    ("real_noprog_show_pipes", None,
     ["--force-update", "--no-progress", "--show-output", "--targets", SA], False),
    ("real_show_pipes", None, ["--force-update", "--show-output", "--targets", SA], False),
]


def main():
    which = sys.argv[1]
    cases = CASES if which == "stand-in" else REAL_CASES
    results = []
    for name, mode, args, tty in cases:
        set_mode(SA, mode)
        for variant in ("stock", "main"):
            rec = run(name, variant, args, tty)
            results.append(rec)
            print(f"{name:26s} {variant:5s} rc={rec['rc']:3d} {rec['secs']:6.1f}s", flush=True)
    out = f"{L}/cli_{which}_results.json"
    with open(out, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=1)
    print("WROTE", out)


if __name__ == "__main__":
    main()
