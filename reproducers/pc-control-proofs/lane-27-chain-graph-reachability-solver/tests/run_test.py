#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Runner for Lane 27
(lane-27-chain-graph-reachability-solver: All-Pairs Multi-Hop Qubes OS 4.3.2
75-Advisory Trust-Boundary & Primitive Composition Reachability Solver).

Execution modes:
  1. Full Lab Cross-Check Mode (--require-lab, or when /srv/qubes-lab advisory
     tree is mounted):
     - Fails closed (exit 2) if --require-lab is passed and /srv/qubes-lab
       advisory/patch paths are absent or masked by tmpfs.
     - Cross-checks all 75 advisory Markdown files (14 in 01/, 58 in 02/, 3 in
       03/) and 21 key verified patch files on disk.
     - Compiles & runs test_chain_primitive_algebra.c across GCC and Clang under
       both native (-O2 -g -Wall -Wextra -Werror) and AddressSanitizer/UBSan
       (-fsanitize=address,undefined, with -fno-sanitize=function on Clang)
       across pre-fix and -DFIX_APPLIED builds (8 C builds total).
     - Verifies 12/12 modeled C state-machine functions on all 4 native binaries
       with common/elf_cfg_check.py --assert-zero-indirect-calls.
     - Runs common/py_ast_boundary_check.py --assert-clean on Python sources.
     - Executes standalone CLI report and 5/5 pytest proofs in
       test_chain_graph_solver.py.
  2. Clean-Clone Standalone Mode (when /srv/qubes-lab is absent or masked):
     - Executes all 8 GCC/Clang native + ASan/UBSan pre/post C builds, all 4
       12-function elf_cfg_check.py checks, py_ast_boundary_check.py
       --assert-clean, standalone CLI solver report, and all 5 pytest proofs
       with zero dependency on /srv/qubes-lab.

All temporary compiler outputs and Python caches stay strictly inside
/tmp/pc_lane27_run_* and are deleted unconditionally on exit.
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

LAB_CANDIDATE_ROOTS: tuple[Path, ...] = (
    Path("/srv/qubes-lab/tracker"),
    Path("/srv/qubes-lab/tracker"),
)

COMMON_CANDIDATES: tuple[Path, ...] = (
    LANE_DIR.parent / "common",
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
)

C_SRC = TESTS_DIR / "test_chain_primitive_algebra.c"
PY_SOLVER = TESTS_DIR / "test_chain_graph_solver.py"

MODELED_C_FUNCTIONS: tuple[str, ...] = (
    "algebra_compose_primitives_step",
    "algebra_eval_chain1_stubdom_11325",
    "algebra_eval_chain2_xsa543_11327_01",
    "algebra_eval_chain3_win_pv_f2",
    "algebra_eval_chain4_win_qwt_open_pipe",
    "algebra_eval_chain5_builderv2_git",
    "algebra_eval_broken_11322_aslr_11315",
    "algebra_eval_broken_11317_11324_png",
    "algebra_eval_broken_wyng_downgrade_symlink",
    "algebra_eval_broken_whonix_and_sysusb_iommu",
    "algebra_run_8hop_closure_census",
    "algebra_verify_cutset_matrix",
)


def resolve_common_dir() -> Path:
    for cand in COMMON_CANDIDATES:
        if (cand / "pc_guard.h").is_file() and (cand / "elf_cfg_check.py").is_file():
            return cand
    raise FileNotFoundError(
        f"Unable to locate common/ verification helpers in {[str(c) for c in COMMON_CANDIDATES]}"
    )


def has_lab_advisories() -> bool:
    return any(
        (root / "advisories" / "01-in-qubes-threat-model-qsb").is_dir()
        and (root / "advisories" / "02-outside-threat-model-worth-fixing").is_dir()
        and (root / "advisories" / "03-community-vpn-guides-leaks").is_dir()
        for root in LAB_CANDIDATE_ROOTS
    )


def run_step(
    title: str,
    cmd: list[str],
    env: dict[str, str] | None = None,
    cwd: Path | None = None,
) -> str:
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


def assert_tests_dir_clean() -> None:
    bad: list[str] = []
    for p in LANE_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".so"):
            bad.append(str(p))
    if bad:
        raise RuntimeError(f"Unexpected build/cache artifacts in lane directory: {bad}")


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 27 75-Advisory Multi-Hop Trust-Boundary & Primitive Reachability Proof Runner"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed (exit 2) if /srv/qubes-lab advisory/patch directories are absent or masked",
    )
    args = ap.parse_args()

    lab_present = has_lab_advisories()
    if args.require_lab and not lab_present:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab advisory directories are missing or masked.",
            file=sys.stderr,
        )
        return 2

    common_dir = resolve_common_dir()
    elf_cfg_check = common_dir / "elf_cfg_check.py"
    py_ast_check = common_dir / "py_ast_boundary_check.py"

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    if len(compilers) < 2:
        raise RuntimeError(f"Both gcc and clang are required; found: {compilers}")

    mode_label = "FULL_LAB_CROSSCHECK" if lab_present else "CLEAN_CLONE_STANDALONE"
    scratch = Path(tempfile.mkdtemp(prefix="pc_lane27_run_", dir="/tmp"))

    try:
        print(
            f"Lane 27 (lane-27-chain-graph-reachability-solver) Multi-Hop Proof Suite [mode={mode_label}]",
            flush=True,
        )
        san_env = dict(
            os.environ,
            ASAN_OPTIONS="detect_leaks=0",
            UBSAN_OPTIONS="print_stacktrace=0",
            PYTHONDONTWRITEBYTECODE="1",
            PYTHONPYCACHEPREFIX=str(scratch / "pycache"),
        )
        fn_args = [tok for fn in MODELED_C_FUNCTIONS for tok in ("--fn", fn)]

        # 1. Compile, disassemble (native), and execute all 8 C builds
        for cc in compilers:
            san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
            if cc == "clang":
                san_flags.append("-fno-sanitize=function")

            for build_tag, extra_flags in (("native", []), ("asan_ubsan", san_flags)):
                for fix_tag, defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
                    bin_out = scratch / f"test_chain_primitive_algebra_{cc}_{build_tag}_{fix_tag}"
                    run_step(
                        f"Compile test_chain_primitive_algebra.c ({cc} {build_tag} {fix_tag})",
                        [
                            cc,
                            "-O2",
                            "-g",
                            "-Wall",
                            "-Wextra",
                            "-Werror",
                            "-I",
                            str(common_dir),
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
                            f"ELF CFG zero-indirect-call check ({cc} native {fix_tag}, 12 modeled C functions)",
                            [
                                sys.executable,
                                "-B",
                                str(elf_cfg_check),
                                str(bin_out),
                                *fn_args,
                                "--assert-zero-indirect-calls",
                            ],
                            env=san_env,
                        )
                    out = run_step(
                        f"Run test_chain_primitive_algebra ({cc} {build_tag} {fix_tag})",
                        [str(bin_out)],
                        env=san_env,
                    )
                    if "PC_CONTROLLED=1" in out or "PC_CONTROLLED=UNKNOWN" in out:
                        raise RuntimeError(
                            f"Unexpected PC_CONTROLLED status in {cc} {build_tag} {fix_tag}"
                        )
                    if fix_tag == "pre":
                        expected_summary = (
                            "LANE27_ALGEBRA_C_SUMMARY [PRE-FIX]: total=8 "
                            "observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 "
                            "PC_CONTROLLED_1=0 canary_hits=0 canonical_classD_chains=5 "
                            "raw_cross_boundary_pc_paths=7 intra_domain_pc_paths=1 "
                            "unassisted_guest_to_dom0=0 chains_with_ge2_cutsets=3"
                        )
                    else:
                        expected_summary = (
                            "LANE27_ALGEBRA_C_SUMMARY [POST-FIX]: total=8 "
                            "observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 "
                            "PC_CONTROLLED_1=0 canary_hits=0 canonical_classD_chains=0 "
                            "raw_cross_boundary_pc_paths=0 intra_domain_pc_paths=0 "
                            "unassisted_guest_to_dom0=0 chains_with_ge2_cutsets=3"
                        )
                    if expected_summary not in out:
                        raise RuntimeError(
                            f"Missing expected C summary '{expected_summary}' in {cc} {build_tag} {fix_tag}"
                        )

        # 2. Static Python AST boundary cleanliness check
        run_step(
            "Static Python AST boundary check on Lane 27 sources (py_ast_boundary_check.py --assert-clean)",
            [
                sys.executable,
                "-B",
                str(py_ast_check),
                "--assert-clean",
                str(TESTS_DIR / "run_test.py"),
                str(PY_SOLVER),
            ],
            env=san_env,
        )

        # 3. Standalone CLI graph solver execution
        cli_cmd = [sys.executable, "-B", str(PY_SOLVER)]
        if args.require_lab:
            cli_cmd.append("--require-lab")
        cli_out = run_step(
            f"Run standalone CLI 75-advisory graph solver report [mode={mode_label}]",
            cli_cmd,
            env=san_env,
            cwd=scratch,
        )
        if "LANE27_SOLVER_CLI_PASS:" not in cli_out:
            raise RuntimeError("Standalone CLI solver report did not emit LANE27_SOLVER_CLI_PASS")

        # 4. Full pytest automated proof suite (5 tests)
        pytest_env = dict(san_env)
        if args.require_lab:
            pytest_env["PC_LANE27_REQUIRE_LAB"] = "1"
        run_step(
            f"Run pytest automated graph proofs on test_chain_graph_solver.py [mode={mode_label}]",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                f"--basetemp={scratch / 'pytest_tmp'}",
                str(PY_SOLVER),
            ],
            env=pytest_env,
            cwd=scratch,
        )

        assert_tests_dir_clean()
        print(
            f"\nLANE_27_ALL_PROOFS_PASSED [mode={mode_label}]: "
            "75/75 advisories modeled, 5 pre-fix Class D multi-hop chains -> "
            "0 post-fix TARGET_PC_CONTROL paths across 1..8 hops, 3 chains with >=2 "
            "independent patch cut-sets, 8 C builds PC_CONTROLLED=0.",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
