#!/usr/bin/env python3
"""
Executable test runner for Lane 14 (`lane-14-firewall-nft-vpn`) of the
Qubes OS 4.3.2 Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof Suite.

Supports:
  - `--require-lab`: enforces full git-archived `/srv/qubes-lab/repos/qubes-core-agent-linux`
    + `/srv/qubes-lab/tracker/patches` + isolated-netns `nft --debug=netlink -c` verification.
  - Clean-clone / standalone mode: automatically falls back to `tests/standalone_fixtures/`
    when `/srv/qubes-lab/repos` is absent, placing all temporary worktrees in
    `tempfile.TemporaryDirectory(prefix="pc_lane14_")` under `/tmp` and writing zero
    `.pytest_cache` or `__pycache__` artifacts into `tests/`.
"""

from __future__ import annotations

import os
import sys

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

import argparse
import shutil
import subprocess
import tempfile
from datetime import datetime, timezone
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
if (LANE_DIR.parent / "common/py_ast_boundary_check.py").is_file():
    COMMON_DIR = LANE_DIR.parent / "common"
else:
    COMMON_DIR = Path("/srv/qubes-lab/runs/pc-control-20261209/common")

REPO_DIR = Path("/srv/qubes-lab/repos/qubes-core-agent-linux")


def run_step(title: str, cmd: list[str], cwd: Path | None = None, env: dict | None = None) -> None:
    print(f"\n=== {title} ===", flush=True)
    print("$ " + " ".join(cmd), flush=True)
    run_env = dict(env if env is not None else os.environ)
    run_env["PYTHONDONTWRITEBYTECODE"] = "1"
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        env=run_env,
        text=True,
        capture_output=True,
        check=False,
    )
    if proc.stdout:
        print(proc.stdout.rstrip(), flush=True)
    if proc.stderr:
        print(proc.stderr.rstrip(), flush=True)
    print(f"[exit_code={proc.returncode}]", flush=True)
    if proc.returncode != 0:
        raise SystemExit(proc.returncode)


def main() -> int:
    parser = argparse.ArgumentParser(description="Lane 14 PC/RIP Control Proof Runner")
    parser.add_argument(
        "--require-lab",
        action="store_true",
        help="Require /srv/qubes-lab/repos + patches + isolated-netns nft -c",
    )
    args = parser.parse_args()

    if args.require_lab:
        os.environ["PC_LANE14_REQUIRE_LAB"] = "1"

    with tempfile.TemporaryDirectory(prefix="pc_lane14_") as tmp_root:
        os.environ["PC_LANE14_WORK_ROOT"] = tmp_root
        sys.path.insert(0, str(TESTS_DIR))
        import test_pc_firewall_nft_vpn as suite

        print(
            f"Lane 14 PC/RIP Control Proof Runner — started {datetime.now(timezone.utc).isoformat()}",
            flush=True,
        )
        work_dir = suite.ensure_worktrees(require_lab=args.require_lab)
        pre_dir = work_dir / "pre_fix"
        post_dir = work_dir / "post_fix"
        stubs_dir = work_dir / "stubs"
        nft_cmd = suite.get_nft_netns_cmd(require_lab=args.require_lab)

        print(
            f"Materialized temporary snapshots in {work_dir} (mode={suite.WORKTREE_MODE}, "
            f"nft_netns={'enabled' if nft_cmd else 'unprivileged-fallback'}).",
            flush=True,
        )

        # 1. Static Python AST Boundary Check (py_ast_boundary_check.py)
        ast_targets = []
        if (REPO_DIR / "qubesagent/firewall.py").is_file():
            ast_targets.append(str(REPO_DIR / "qubesagent/firewall.py"))
        ast_targets.extend([
            str(pre_dir / "qubesagent/firewall.py"),
            str(post_dir / "qubesagent/firewall.py"),
            str(pre_dir / "network/qubes-setup-dnat-to-ns"),
            str(post_dir / "network/qubes-setup-dnat-to-ns"),
        ])
        run_step(
            "Step 1: Static Python AST Boundary Check (Class A2: 0 ctypes/cffi, 0 eval/exec, 0 shell=True)",
            [
                sys.executable,
                "-B",
                str(COMMON_DIR / "py_ast_boundary_check.py"),
                "--assert-clean",
                *ast_targets,
            ],
            cwd=work_dir,
        )

        # 2. Shell Syntax Gate (`bash -n`)
        bash_bin = shutil.which("bash") or "/usr/bin/bash"
        run_step(
            "Step 2: Shell Syntax Gate (bash -n on qubes-iptables, vif-route-qubes, setup-ip)",
            [
                bash_bin,
                "-n",
                str(pre_dir / "network/qubes-iptables"),
                str(post_dir / "network/qubes-iptables"),
                str(post_dir / "network/vif-route-qubes"),
                str(post_dir / "network/setup-ip"),
            ],
            cwd=work_dir,
        )

        # 3. Kernel nf_tables Netlink Bytecode Dry-Run (when netns nft -c is permitted; required under --require-lab)
        if nft_cmd is not None:
            run_step(
                "Step 3a: Kernel nf_tables Netlink Bytecode Dry-Run (post-fix network/qubes-ipv4.nft with #11320 iifgroup 1 drop)",
                [*nft_cmd, "--debug=netlink", "-c", "-f", str(post_dir / "network/qubes-ipv4.nft")],
                cwd=work_dir,
            )
            run_step(
                "Step 3b: Kernel nf_tables Netlink Bytecode Dry-Run (post-fix network/qubes-ipv6.nft with #11320 iifgroup 1 drop & P6-4 qbs-filter cleanup)",
                [*nft_cmd, "--debug=netlink", "-c", "-f", str(post_dir / "network/qubes-ipv6.nft")],
                cwd=work_dir,
            )
            run_step(
                "Step 3c: Kernel nf_tables Netlink Bytecode Dry-Run (post-fix network/qubes-ipv6-disabled.nft with P6-4 custom-forward preservation)",
                [*nft_cmd, "--debug=netlink", "-c", "-f", str(post_dir / "network/qubes-ipv6-disabled.nft")],
                cwd=work_dir,
            )
        else:
            print(
                "\n=== Step 3: Kernel nf_tables Netlink Bytecode Dry-Run (unprivileged clean-clone mode: privileged netns nft -c skipped; declarative grammar checks run in Step 5) ===",
                flush=True,
            )

        # 4. Upstream + Verified-Patch Regression Suite (29 tests)
        env_ut = dict(
            os.environ,
            PYTHONPATH=f"{post_dir}:{stubs_dir}",
            PYTHONDONTWRITEBYTECODE="1",
        )
        run_step(
            "Step 4: Upstream & Patch Regression Suite (qubesagent.test_firewall, test_firewall_leaks, test_qubes_iptables — 29 tests)",
            [
                sys.executable,
                "-B",
                "-m",
                "unittest",
                "-v",
                "qubesagent.test_firewall",
                "qubesagent.test_firewall_leaks",
                "qubesagent.test_qubes_iptables",
            ],
            cwd=post_dir,
            env=env_ut,
        )

        # 5. Lane 14 Adversarial Boundary & Pre/Post PC-Invariance Suite (14 pytest tests)
        env_pytest = dict(
            os.environ,
            PYTHONDONTWRITEBYTECODE="1",
            PC_LANE14_WORK_ROOT=str(work_dir),
        )
        run_step(
            "Step 5: Lane 14 Adversarial Boundary & Class A2 PC-Invariance Pytest Suite (14 tests)",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                str(TESTS_DIR / "test_pc_firewall_nft_vpn.py"),
            ],
            cwd=work_dir,
            env=env_pytest,
        )

    print(
        "\n=== ALL LANE 14 CHECKS PASSED: 0 shell execution, 0 native crash, 0 PC/RIP control (Class A2) in pre-fix & post-fix ===",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
