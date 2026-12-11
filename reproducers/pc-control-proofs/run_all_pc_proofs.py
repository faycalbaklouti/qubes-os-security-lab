#!/usr/bin/env python3
"""Master Cross-Boundary Program Counter (PC / RIP / EIP) Control Proof Runner.

Executes:
  1. Positive, negative, and UNKNOWN-telemetry calibration selftest of
     common/pc_guard.h (common/selftest_pc_guard.c, 11/11 cases) under GCC
     and Clang across both native (-O2 -g -Wall -Wextra -Werror) and
     AddressSanitizer/UBSan (-fsanitize=address,undefined, with
     -fno-sanitize=function on Clang) builds, verifying discrimination of:
       - benign return, NULL+0x18 data-load fault, and ud2 trap inside r-xp .text (PC_CONTROLLED=0)
       - raw _exit(1) without telemetry or canary hit (msg_valid=0, pc_unknown=1, PC_CONTROLLED=UNKNOWN)
       - corrupted callback, canonical wild-RIP, non-canonical #GP(0) indirect branch,
         canary+int3, canary+_exit(1), cs-prefixed non-canonical call, and non-exec r--p ELF header jump (PC_CONTROLLED=1)
  2. All 17 per-issue/expansion PC-control proof suites (lane-01..lane-16, lane-18)
     covering the analyzed findings across all 16 active linked qubes-issues
     (#11315-#11322, #11324-#11331; closed #11323 documented) and all 76
     advisories in folders 01, 02, and 03.
  3. All 9 multi-step & cross-component chain suites (lane-19..lane-27),
     testing 2- to 8-hop combinations across stubdomains, Xen P2M/grants,
     Linux 6.18 kmalloc-1k SLUB reclaim & refcount_t saturation, ASLR leaks,
     QWT OpenURL->Pipe SYSTEM, Wyng/restore/Pillow barriers, Whonix, and
     build-host git pipelines.
  4. All 5 obscure-mechanism deep-proof suites (lane-17-obscure-*) covering all
     12 obscure indirect PC-control mechanisms (M1-M12: saved-RBP two-frame
     stack pivot, format-string %n, GOT/.fini_array RELRO, glibc hooks/tcache
     safe-linking/_IO_vtable_check, Linux SLUB +512 freeptr & non-kernel-.text
     upper-32-bit pointer wrap, deferred async callbacks, DMA/IOMMU/grant code
     pages, setjmp/signal reentrancy, negative movslq sign-extension,
     LD_PRELOAD/BASH_ENV/Shellshock environment smuggling, YAML/Jinja2/XXE/
     GraphicsMagick/CLI option delegates, symlink/.bashrc//proc/self/mem
     overwrites, and Xen x86_emulate W^X stubs).

Works both standalone from a clean git clone of qubes-os-security-lab and in
full lab cross-check mode (--require-lab) when /srv/qubes-lab is mounted.
All temporary compiler outputs and Python bytecode caches are written to an
auto-cleaned /tmp/pc_* directory; zero binaries or caches touch the repo.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
COMMON = HERE / "common"


def run_selftest(scratch: Path) -> None:
    src = COMMON / "selftest_pc_guard.c"
    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    if not compilers:
        raise RuntimeError("Neither gcc nor clang found in PATH")
    for cc in compilers:
        san_extra = ["-fsanitize=address,undefined"]
        if cc == "clang":
            san_extra.append("-fno-sanitize=function")
        for tag, extra in (("native -O2", []), ("ASan+UBSan", san_extra)):
            out = scratch / f"selftest_pc_guard_{cc}_{tag.split()[0]}"
            cmd = [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", *extra, str(src), "-o", str(out)]
            subprocess.run(cmd, check=True)
            res = subprocess.run(
                [str(out)],
                capture_output=True,
                text=True,
                check=True,
                env=dict(os.environ, ASAN_OPTIONS="detect_leaks=0"),
            )
            if "SELFTEST_PASS" not in res.stdout:
                raise RuntimeError(f"pc_guard selftest failed under {cc} ({tag}):\n{res.stdout}")
            print(f"[CALIBRATION PASS] {cc} ({tag}) selftest_pc_guard.c (11/11 positive+negative+UNKNOWN RIP cases)", flush=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--lane", action="append", default=[], help="Filter by lane substring(s)")
    ap.add_argument("--require-lab", action="store_true", help="Require /srv/qubes-lab ELF/repo cross-checks")
    ap.add_argument("--verbose", action="store_true", help="Stream full per-lane stdout")
    ap.add_argument("--json-out", default="", help="Optional JSON summary output path")
    ap.add_argument("--log-dir", default="", help="Optional per-lane log output directory")
    args = ap.parse_args()

    lanes = sorted(HERE.glob("lane-*"))
    if args.lane:
        lanes = [l for l in lanes if any(tok in l.name for tok in args.lane)]
    if not lanes:
        print("ERROR: no matching lane-* directories found", file=sys.stderr)
        return 2

    scratch = Path(tempfile.mkdtemp(prefix="pc_all_", dir="/tmp"))
    t0 = time.monotonic()
    summary = []
    failures = 0

    try:
        print("========================================================================================", flush=True)
        print("Qubes OS 4.3.2 Cross-Boundary & Obscure-Mechanism PC / RIP / EIP Proof Suite (31 Lanes)", flush=True)
        print("========================================================================================", flush=True)
        run_selftest(scratch)
        print("----------------------------------------------------------------------------------------", flush=True)

        env = dict(
            os.environ,
            PYTHONDONTWRITEBYTECODE="1",
            PYTHONPYCACHEPREFIX=str(scratch / "pycache"),
        )

        for idx, lane in enumerate(lanes, 1):
            runner = lane / "tests" / "run_test.py"
            cmd = [sys.executable, "-B", str(runner)]
            if args.require_lab:
                cmd.append("--require-lab")
            lt0 = time.monotonic()
            proc = subprocess.run(cmd, env=env, capture_output=not args.verbose, text=True, timeout=180)
            dt = time.monotonic() - lt0
            ok = proc.returncode == 0
            status = "PASS" if ok else f"FAIL(rc={proc.returncode})"
            print(f"[{idx:02d}/{len(lanes):02d}] {lane.name:52s} {status:10s} ({dt:5.2f}s)", flush=True)
            if not ok:
                failures += 1
                if not args.verbose:
                    print("  --- STDOUT (tail) ---\n" + (proc.stdout or "")[-1500:], file=sys.stderr)
                    print("  --- STDERR (tail) ---\n" + (proc.stderr or "")[-1500:], file=sys.stderr)
            summary.append({
                "lane": lane.name,
                "returncode": proc.returncode,
                "passed": ok,
                "seconds": round(dt, 3),
            })
            if args.log_dir and not args.verbose:
                ld = Path(args.log_dir)
                ld.mkdir(parents=True, exist_ok=True)
                host_re = re.compile(r"\bip-172-(?:1[6-9]|2[0-9]|3[0-1])-[0-9-]+\b")
                out_s = proc.stdout or ""
                err_s = proc.stderr or ""
                combined_log = out_s + (("\n--- STDERR ---\n" + err_s) if err_s.strip() else "")
                combined_log = host_re.sub("<aws-lab-host>", combined_log)
                (ld / f"{lane.name}.log").write_text(combined_log, encoding="utf-8")
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    total_dt = time.monotonic() - t0
    print("----------------------------------------------------------------------------------------", flush=True)
    print(f"Completed {len(lanes)} lanes in {total_dt:.2f}s: passed={len(lanes) - failures}, failed={failures}")
    if args.json_out:
        Path(args.json_out).write_text(json.dumps({
            "total_lanes": len(lanes),
            "passed": len(lanes) - failures,
            "failed": failures,
            "total_seconds": round(total_dt, 3),
            "lanes": summary,
        }, indent=2) + "\n", encoding="utf-8")

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
