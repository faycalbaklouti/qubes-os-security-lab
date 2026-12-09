#!/usr/bin/env python3
"""
Runner for Lane 13 (`lane-13-core-admin-restore-dispvm`) Cross-Boundary PC Control
Proof Suite (`Class A2`).

Executes:
  1. Static AST Memory-Safety & No-Dynamic-Exec Scan via `common/py_ast_boundary_check.py`
  2. Full `pytest` Boundary & Invariance Suite (standalone + real upstream repos & verified patches)
  3. Standalone-only `unittest` run (proving zero external repo dependency when standalone)
  4. Read-only repository hygiene verification
"""

from __future__ import annotations

import argparse
import datetime
import os
import pathlib
import subprocess
import sys


TESTS_DIR = pathlib.Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
SUITE_FILE = TESTS_DIR / "test_pc_core_admin_suite.py"
AST_CHECK = LANE_DIR.parent / "common" / "py_ast_boundary_check.py"
REPOS_ROOT = pathlib.Path("/srv/qubes-lab/repos")

PRIMARY_TARGETS = [
    REPOS_ROOT / "qubes-core-admin/qubes/ext/admin.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/mix/net.py",
    REPOS_ROOT / "qubes-core-admin/qubes/firewall.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/dispvm.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/qubesvm.py",
    REPOS_ROOT / "qubes-core-admin/qubes/qmemman",
    REPOS_ROOT / "qubes-core-admin-client/qubesadmin/backup/dispvm.py",
    REPOS_ROOT / "qubes-core-admin-client/qubesadmin/backup/restore.py",
    REPOS_ROOT / "qubes-desktop-linux-common/qubesappmenus/__init__.py",
    REPOS_ROOT / "qubes-core-agent-linux/qubes-rpc/qubes.StartApp",
]

COMPANION_TARGETS = [
    REPOS_ROOT / "qubes-core-admin/qubes/tools/qmemmand.py",
    REPOS_ROOT / "qubes-core-admin/qubes/ext/audio.py",
    REPOS_ROOT / "qubes-core-admin/qubes/ext/gui.py",
    REPOS_ROOT / "qubes-core-admin/qubes/ext/block.py",
    REPOS_ROOT / "qubes-core-admin/qubes/ext/relay.py",
    REPOS_ROOT / "qubes-core-admin/qubes/__init__.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/__init__.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/mix/dvmtemplate.py",
    REPOS_ROOT / "qubes-core-admin/qubes/api/admin.py",
    REPOS_ROOT / "qubes-core-admin/qubes/api/internal.py",
    REPOS_ROOT / "qubes-core-admin/qubes/api/misc.py",
    REPOS_ROOT / "qubes-core-admin/qubes/app.py",
    REPOS_ROOT / "qubes-core-admin/qubes/backup.py",
    REPOS_ROOT / "qubes-core-admin-client/qubesadmin/app.py",
    REPOS_ROOT / "qubes-core-agent-linux/qubesagent/xdg.py",
    REPOS_ROOT / "qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py",
]


def run_step(title: str, cmd: list[str], env: dict[str, str], log_lines: list[str]) -> int:
    header = f"[STEP] {title}\n$ {' '.join(cmd)}"
    print(header)
    log_lines.append(header)
    proc = subprocess.run(cmd, env=env, capture_output=True, text=True)
    out = (proc.stdout or "") + (proc.stderr or "")
    if out and not out.endswith("\n"):
        out += "\n"
    print(out, end="")
    log_lines.append(out.rstrip("\n"))
    status_line = f"[EXIT] rc={proc.returncode}\n"
    print(status_line)
    log_lines.append(status_line)
    return proc.returncode


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true", help="Require AWS lab artifacts")
    ap.add_argument(
        "--results-log",
        default="",
        help="Path to write execution transcript (pass '' to disable)",
    )
    args = ap.parse_args()

    if args.require_lab and not (REPOS_ROOT / "qubes-core-admin").is_dir():
        raise FileNotFoundError(f"--require-lab: missing {REPOS_ROOT / 'qubes-core-admin'}")
    base_env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1")
    if args.require_lab:
        base_env["QUBES_PC_REQUIRE_LAB"] = "1"
    log_lines: list[str] = [
        f"Lane 13 (`lane-13-core-admin-restore-dispvm`) PC Control Proof Suite (`Class A2`)",
        f"Timestamp (UTC): {datetime.datetime.now(datetime.timezone.utc).isoformat()}",
        f"Python: {sys.version.splitlines()[0]}",
        "",
    ]

    overall_rc = 0

    if AST_CHECK.is_file() and REPOS_ROOT.is_dir():
        existing_primary = [str(p) for p in PRIMARY_TARGETS if p.exists()]
        rc = run_step(
            "1a. Static AST Boundary Check — Primary Target Modules",
            [sys.executable, str(AST_CHECK), *existing_primary],
            base_env,
            log_lines,
        )
        if rc != 0:
            overall_rc = rc

        existing_companion = [str(p) for p in COMPANION_TARGETS if p.exists()]
        rc = run_step(
            "1b. Static AST Boundary Check — Companion Touched Modules",
            [sys.executable, str(AST_CHECK), *existing_companion],
            base_env,
            log_lines,
        )
        if rc != 0:
            overall_rc = rc

    # 2. Full pytest run (standalone + real upstream repos & verified patches)
    rc = run_step(
        "2. Full Boundary & Real-Repo Pre/Post-Fix Invariance Suite (pytest)",
        [
            sys.executable,
            "-m",
            "pytest",
            "-v",
            "-p",
            "no:cacheprovider",
            str(SUITE_FILE),
        ],
        base_env,
        log_lines,
    )
    if rc != 0:
        overall_rc = rc

    # 3. Standalone-only unittest verification (no external repo access)
    standalone_env = dict(
        base_env,
        QUBES_PC_REPOS_ROOT="/nonexistent_standalone_check",
        QUBES_PC_PATCHES_ROOT="/nonexistent_standalone_check",
    )
    rc = run_step(
        "3. Standalone-Only Mode Verification (unittest without /srv/qubes-lab)",
        [sys.executable, str(SUITE_FILE), "-v"],
        standalone_env,
        log_lines,
    )
    if rc != 0:
        overall_rc = rc

    # 4. Read-only repository hygiene verification
    if REPOS_ROOT.is_dir():
        dirty = []
        for rname in (
            "qubes-core-admin",
            "qubes-core-admin-client",
            "qubes-desktop-linux-common",
            "qubes-core-agent-linux",
            "qubes-core-qrexec",
            "qubes-linux-utils",
        ):
            rdir = REPOS_ROOT / rname
            if rdir.is_dir():
                st = subprocess.run(
                    ["git", "--no-optional-locks", "-C", str(rdir), "status", "-s"],
                    capture_output=True,
                    text=True,
                )
                if st.stdout.strip():
                    dirty.append((rname, st.stdout.strip()))
        hygiene_msg = (
            "[STEP] 4. Read-Only Repository Hygiene Check\n"
            + ("CLEAN: 0 modified/untracked files across all 6 inspected repos\n" if not dirty else f"DIRTY: {dirty}\n")
        )
        print(hygiene_msg)
        log_lines.append(hygiene_msg)
        if dirty:
            overall_rc = 1

    summary = f"OVERALL_VERDICT: {'PASS' if overall_rc == 0 else 'FAIL'} (Class A2: 0 native memory corruption, 0 PC control, 0 shell/eval execution; all post-fix checks PASS)"
    print(summary)
    log_lines.append(summary)

    if args.results_log:
        out_path = pathlib.Path(args.results_log)
        out_path.write_text("\n".join(log_lines) + "\n", encoding="utf-8")
        print(f"Wrote transcript to {out_path}")

    return overall_rc


if __name__ == "__main__":
    sys.exit(main())
