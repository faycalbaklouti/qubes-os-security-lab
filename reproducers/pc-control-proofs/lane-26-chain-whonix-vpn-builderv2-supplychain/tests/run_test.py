#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Multi-Hop PC-Control Proof Runner for Lane 26
(lane-26-chain-whonix-vpn-builderv2-supplychain).

Covers:
  - Chain C8-A: Whonix-Workstation -> sys-whonix -> Time Server 3-hop chain
    (52-MEDIUM AppArmor rUx + 51-MEDIUM status-files/tb-starter/bindp ->
     34/49-MEDIUM onion-grater -> 34/49-MEDIUM sdwdate url_to_unixtime +
     sclockadj.c + whonix-firewall).
  - Chain C8-B: 53-HIGH-OPTIN 3-stage build-pipeline supply-chain model
    (Untrusted git repo .git/config core.fsmonitor & bare-parent config
     gpg.program -> qubes-builderv2 fetch-cage copy_out -> host git execution
     + qubes-builder-archlinux pacman master secret key disk-leak check).
  - Chain C8-C: Multi-hop network chain
    (AppVM -> User VPN ProxyVM [#11321 conntrack + 41-MEDIUM IPv6 RDNSS +
     Forum #13749/#3354] -> Compromised Upstream sys-net [#11320 missing
     iifgroup 1]) across nft_do_chain() virtual registers and fail-closed
    reference rulesets.

Execution modes:
  1. Full Lab Mode (when /srv/qubes-lab is mounted, or --require-lab):
     - Fails closed (exit 2) if --require-lab is passed and /srv/qubes-lab
       repositories or verified patches are absent.
     - Compiles and runs test_chain_whonix_sclockadj_bindp.c across GCC and
       Clang under both native (-O2 -g -Wall -Wextra -Werror) and ASan/UBSan
       (-fsanitize=address,undefined, with -fno-sanitize=function on Clang)
       across pre-fix and -DFIX_APPLIED builds (8 builds total).
     - Verifies 9/9 modeled C functions on all 4 native binaries plus real
       upstream sdwdate sclockadj.o (GCC & Clang) with
       common/elf_cfg_check.py --assert-zero-indirect-calls.
     - Runs common/py_ast_boundary_check.py --assert-clean and executes all
       4 pytest suites in test_chain_whonix_and_builderv2.py.
  2. Clean-Clone Standalone Mode (when /srv/qubes-lab is absent or masked by
     an empty tmpfs):
     - Runs all 8 GCC/Clang native + ASan/UBSan pre/post C builds, all 4
       9-function elf_cfg_check.py --assert-zero-indirect-calls checks,
       py_ast_boundary_check.py --assert-clean, and all 4 pytest suites
       standalone with zero /srv/qubes-lab dependency.

All temporary compiler outputs and Python caches stay strictly inside
/tmp/pc_lane26_* and are deleted unconditionally on exit.
"""

from __future__ import annotations

import argparse
import os
import shlex
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent


def resolve_common_dir() -> Path:
    env_c = os.environ.get("PC_COMMON_DIR", "")
    candidates = [
        LANE_DIR.parent / "common",
        Path(env_c) if env_c else None,
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if (
            cand is not None
            and (cand / "pc_guard.h").is_file()
            and (cand / "elf_cfg_check.py").is_file()
            and (cand / "py_ast_boundary_check.py").is_file()
        ):
            return cand
    raise RuntimeError("Cannot locate common/ (pc_guard.h, elf_cfg_check.py, py_ast_boundary_check.py)")


COMMON_DIR = resolve_common_dir()
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

REPOS_DIR = Path("/srv/qubes-lab/repos")
EXPANSION_PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches/verified/expansion")
E5_REFERENCE_DIR = Path("/srv/qubes-lab/tracker/advisories/03-community-vpn-guides-leaks/reference")

C_SRC = TESTS_DIR / "test_chain_whonix_sclockadj_bindp.c"
PY_SUITE = TESTS_DIR / "test_chain_whonix_and_builderv2.py"

MODELED_C_FUNCTIONS = [
    "chain_c8a_bindp_mock_real_bind",
    "chain_c8a_bindp_get_address_family",
    "chain_c8a_bindp_parse_port",
    "chain_c8a_bindp_bind",
    "chain_c8a_sclockadj_parse_int",
    "chain_c8a_sclockadj_step_timestamp",
    "chain_c8a_sclockadj_slew_entry",
    "chain_c8c_nft_eval_verdict_reg",
    "chain_c8c_multi_hop_packet_sim",
]


def lab_sources_present() -> bool:
    return (
        (REPOS_DIR / "onion-grater").is_dir()
        and (REPOS_DIR / "sdwdate").is_dir()
        and (REPOS_DIR / "qubes-builderv2").is_dir()
        and (REPOS_DIR / "qubes-builderv2-github").is_dir()
        and (REPOS_DIR / "qubes-core-agent-linux").is_dir()
        and EXPANSION_PATCHES_DIR.is_dir()
        and E5_REFERENCE_DIR.is_dir()
    )


def run_step(title: str, cmd: list[str], env: dict[str, str] | None = None, cwd: Path | None = None) -> str:
    print(f"\n=== [STEP] {title} ===", flush=True)
    print("$ " + " ".join(shlex.quote(c) for c in cmd), flush=True)
    step_env = dict(os.environ if env is None else env)
    step_env["PYTHONDONTWRITEBYTECODE"] = "1"
    proc = subprocess.run(
        cmd,
        env=step_env,
        cwd=str(cwd) if cwd is not None else None,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    if proc.stdout:
        print(proc.stdout.rstrip(), flush=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Step '{title}' failed with exit code {proc.returncode}")
    return proc.stdout


def extract_git_archive(repo_dir: Path, ref: str, dest: Path) -> None:
    dest.mkdir(parents=True, exist_ok=True)
    p1 = subprocess.Popen(["git", "-C", str(repo_dir), "archive", ref], stdout=subprocess.PIPE)
    assert p1.stdout is not None
    subprocess.run(["tar", "-x", "-C", str(dest)], stdin=p1.stdout, check=True)
    if p1.wait() != 0:
        raise RuntimeError(f"git archive failed for {repo_dir}")


def assert_lane_dir_clean() -> None:
    bad = []
    for p in LANE_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".so"):
            bad.append(str(p))
    if bad:
        raise RuntimeError(f"Unexpected build or cache artifacts in lane directory: {bad}")


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 26 Multi-Hop Whonix, VPN ProxyVM, & BuilderV2 Supply-Chain PC Proof Runner"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed if /srv/qubes-lab repositories or verified patches are absent",
    )
    args = ap.parse_args()

    lab_present = lab_sources_present()
    if args.require_lab and not lab_present:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab repositories or verified patches are missing.",
            file=sys.stderr,
        )
        return 2

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    if len(compilers) < 2:
        raise RuntimeError(f"Both gcc and clang are required; found: {compilers}")

    mode_label = "FULL_LAB_CROSSCHECK" if lab_present else "CLEAN_CLONE_STANDALONE"
    scratch = Path(tempfile.mkdtemp(prefix="pc_lane26_run_", dir="/tmp"))
    try:
        print(
            f"Lane 26 (lane-26-chain-whonix-vpn-builderv2-supplychain) Proof Suite [mode={mode_label}]",
            flush=True,
        )

        san_env = dict(
            os.environ,
            ASAN_OPTIONS="detect_leaks=0",
            UBSAN_OPTIONS="print_stacktrace=0",
            PYTHONDONTWRITEBYTECODE="1",
            PYTHONPYCACHEPREFIX=str(scratch / "pycache"),
            PC_COMMON_DIR=str(COMMON_DIR),
        )
        fn_args = [tok for fn in MODELED_C_FUNCTIONS for tok in ("--fn", fn)]

        # 1. Compile, disassemble (native), and execute all 8 C builds
        for cc in compilers:
            san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
            if cc == "clang":
                san_flags.append("-fno-sanitize=function")

            for build_tag, extra_flags in (("native", []), ("asan_ubsan", san_flags)):
                for fix_tag, defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
                    bin_out = scratch / f"test_chain_whonix_sclockadj_bindp_{cc}_{build_tag}_{fix_tag}"
                    run_step(
                        f"Compile test_chain_whonix_sclockadj_bindp.c ({cc} {build_tag} {fix_tag})",
                        [
                            cc,
                            "-O2",
                            "-g",
                            "-Wall",
                            "-Wextra",
                            "-Werror",
                            "-I",
                            str(COMMON_DIR),
                            *extra_flags,
                            *defs,
                            str(C_SRC),
                            "-o",
                            str(bin_out),
                        ],
                        env=san_env,
                    )
                    if build_tag == "native":
                        run_step(
                            f"ELF CFG indirect-call check ({cc} native {fix_tag}, 9 modeled functions)",
                            [
                                sys.executable,
                                "-B",
                                str(ELF_CFG_CHECK),
                                str(bin_out),
                                *fn_args,
                                "--assert-zero-indirect-calls",
                            ],
                            env=san_env,
                        )
                    out = run_step(
                        f"Run test_chain_whonix_sclockadj_bindp ({cc} {build_tag} {fix_tag})",
                        [str(bin_out)],
                        env=san_env,
                    )
                    if "PC_CONTROLLED=1" in out or "PC_CONTROLLED=UNKNOWN" in out:
                        raise RuntimeError(
                            f"Unexpected PC_CONTROLLED=1 or UNKNOWN in {cc} {build_tag} {fix_tag}"
                        )
                    mode_hdr = "POST-FIX" if fix_tag == "post" else "PRE-FIX"
                    expected_summary = (
                        f"LANE26_C_SUMMARY [{mode_hdr}]: total=5 observed_PC_CONTROLLED_0=5 "
                        "PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0 sys_whonix_pc=0"
                    )
                    if expected_summary not in out:
                        raise RuntimeError(
                            f"Missing expected summary '{expected_summary}' in {cc} {build_tag} {fix_tag}"
                        )

        # 2. In live-lab mode, compile and verify real upstream sdwdate sclockadj.o under GCC and Clang
        if lab_present:
            sdw_tree = scratch / "upstream_sdwdate"
            extract_git_archive(REPOS_DIR / "sdwdate", "origin/HEAD", sdw_tree)
            sclockadj_c = sdw_tree / "usr/src/sdwdate/sclockadj.c"
            for cc in compilers:
                sclock_o = scratch / f"sclockadj_{cc}.o"
                run_step(
                    f"Compile upstream sdwdate sclockadj.c ({cc} -O2 -g -Wall -Wextra -Werror)",
                    [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-c", str(sclockadj_c), "-o", str(sclock_o)],
                    env=san_env,
                )
                run_step(
                    f"ELF CFG check on upstream sdwdate sclockadj_{cc}.o (--assert-zero-indirect-calls)",
                    [sys.executable, "-B", str(ELF_CFG_CHECK), str(sclock_o), "--assert-zero-indirect-calls"],
                    env=san_env,
                )

        # 3. Static Python AST Cleanliness Check on Lane 26 Python sources
        run_step(
            "Static Python AST boundary check on Lane 26 sources (py_ast_boundary_check.py --assert-clean)",
            [
                sys.executable,
                "-B",
                str(PY_AST_CHECK),
                "--assert-clean",
                str(TESTS_DIR / "run_test.py"),
                str(PY_SUITE),
            ],
            env=san_env,
        )

        # 4. Run full pytest multi-hop verification suite
        pytest_env = dict(san_env)
        if args.require_lab:
            pytest_env["PC_LANE26_REQUIRE_LAB"] = "1"
        run_step(
            f"Run pytest on test_chain_whonix_and_builderv2.py [mode={mode_label}]",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                f"--basetemp={scratch / 'pytest_tmp'}",
                str(PY_SUITE),
            ],
            env=pytest_env,
            cwd=scratch,
        )

        assert_lane_dir_clean()
        print(
            f"\nLANE_26_ALL_PROOFS_PASSED [mode={mode_label}]: "
            "Chains C8-A (Whonix 3-hop), C8-B (BuilderV2 3-stage supply chain + Arch pacman key), "
            "and C8-C (Multi-hop VPN ProxyVM) verified.",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
