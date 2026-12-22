#!/usr/bin/env python3
import argparse
import collections
import hashlib
import io
import json
import subprocess
import sys
import time
from contextlib import redirect_stdout

import qubesadmin
import qubesadmin.app
import qubesadmin.exc
import qubesadmin.tools.qvm_ls


def run_qvm_ls_once(deny_mode=None):
    rpcs = []
    orig_call = qubesadmin.app.QubesLocal.qubesd_call

    def wrapped(self, dest, method, arg=None, payload=None, payload_stream=None):
        t0 = time.monotonic()
        err = None
        resp_len = 0
        try:
            if deny_mode and method == "admin.vm.GetAllData":
                if deny_mode == "PermissionDenied":
                    raise qubesadmin.exc.PermissionDenied("denied by simulated policy")
                raise qubesadmin.exc.QubesDaemonAccessError("denied by simulated qrexec policy")
            res = orig_call(self, dest, method, arg, payload, payload_stream)
            if isinstance(res, (bytes, bytearray)):
                resp_len = len(res)
            return res
        except Exception as exc:
            err = type(exc).__name__
            raise
        finally:
            rpcs.append({
                "method": method,
                "dur_ms": (time.monotonic() - t0) * 1000.0,
                "bytes": resp_len,
                "err": err,
            })

    qubesadmin.app.QubesLocal.qubesd_call = wrapped
    try:
        app = qubesadmin.Qubes()
        app.cache_enabled = True
        buf = io.StringIO()
        t0 = time.monotonic()
        with redirect_stdout(buf):
            qubesadmin.tools.qvm_ls.main([], app=app)
        wall_ms = (time.monotonic() - t0) * 1000.0
    finally:
        qubesadmin.app.QubesLocal.qubesd_call = orig_call

    out_text = buf.getvalue()
    by_m = {}
    for r in rpcs:
        m = r["method"]
        if m not in by_m:
            by_m[m] = {"count": 0, "total_ms": 0.0, "bytes": 0, "errors": 0}
        by_m[m]["count"] += 1
        by_m[m]["total_ms"] += r["dur_ms"]
        by_m[m]["bytes"] += r["bytes"]
        if r["err"]:
            by_m[m]["errors"] += 1
    for v in by_m.values():
        v["total_ms"] = round(v["total_ms"], 2)
    return {
        "wall_ms": round(wall_ms, 2),
        "lines": len(out_text.splitlines()),
        "sha256": hashlib.sha256(out_text.encode("utf-8")).hexdigest(),
        "total_rpcs": len(rpcs),
        "by_method": by_m,
    }, out_text


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--tag", required=True)
    p.add_argument("--trials", type=int, default=3)
    p.add_argument("--deny", choices=["PermissionDenied", "QubesDaemonAccessError"], default=None)
    p.add_argument("--save-stdout", default=None)
    p.add_argument("--out", required=True)
    args = p.parse_args()

    runs = []
    first_out = None
    for i in range(args.trials):
        rec, txt = run_qvm_ls_once(deny_mode=args.deny)
        if first_out is None:
            first_out = txt
        runs.append(rec)

    if args.save_stdout and first_out is not None:
        with open(args.save_stdout, "w") as f:
            f.write(first_out)

    policy_eval = {}
    for src in ("bench-vm-001", "sys-net"):
        cmd = ["qrexec-policy-eval", src, "dom0", "admin.vm.GetAllData", ""]
        try:
            cp = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
            policy_eval[src] = {
                "rc": cp.returncode,
                "stdout": cp.stdout.strip(),
                "stderr": cp.stderr.strip(),
            }
        except Exception as e:
            policy_eval[src] = {"err": str(e)}

    res = {
        "tag": args.tag,
        "deny": args.deny,
        "runs": runs,
        "policy_eval_non_dom0": policy_eval,
    }
    with open(args.out, "w") as f:
        json.dump(res, f, indent=2)
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
