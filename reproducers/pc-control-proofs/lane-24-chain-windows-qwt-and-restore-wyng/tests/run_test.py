#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Multi-Step Chain Proof Runner for Lane 24
(lane-24-chain-windows-qwt-and-restore-wyng):
  1. Chain C6-A (40-MEDIUM-OPTIN): 2-step Cross-Qube QWT OpenURL/OpenInVM
     (F2/F8) -> Named-Pipe DACL / Token NT AUTHORITY\\SYSTEM (F1) chain
     modeled in test_chain_qwt_to_system.c across GCC & Clang, native -O2 &
     ASan/UBSan, and 4 circuit-breaker configurations (PRE_FIX,
     -DFIX_STAGE1_ONLY, -DFIX_STAGE2_ONLY, -DFIX_APPLIED).
  2. Chain C6-B (#11317 + #11324): 3-step dom0 paranoid backup restore tag &
     feature injection -> Appmenus.appicons_create() ../ path traversal ->
     Pillow Image.open() + save(..., "PNG") binary PNG barrier proving
     dom0_startup_pc = 0 pre-fix and 0 outside writes post-fix.
  3. Chain C6-C (55-HIGH-COMMUNITY): 3-step Wyng remote backup UUID-swap &
     same-UUID plaintext archive downgrade -> dom0 qmeta.tgz symlink & XML
     DOCTYPE extraction -> fixed-filename notes.txt secret exfiltration vs.
     attempted .bashrc / /etc/qubes-rpc overwrite (dom0_pc_controlled = 0),
     and independent Stage-1 / Stage-2 post-fix circuit-breakers.

All temporary compiler outputs and Python caches stay strictly inside
/tmp/pc_lane24_* and are deleted unconditionally on exit.
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent

COMMON_CANDIDATES = [
    LANE_DIR.parent / "common",
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
]

REQUIRED_LAB_PATHS = [
    Path("/srv/qubes-lab/repos/qubes-core-agent-windows"),
    Path("/srv/qubes-lab/repos/qubes-core-admin"),
    Path("/srv/qubes-lab/repos/qubes-core-admin-client"),
    Path("/srv/qubes-lab/repos/qubes-desktop-linux-common"),
    Path("/srv/qubes-lab/community-repos/tasket__wyng-backup"),
    Path("/srv/qubes-lab/community-repos/tasket__wyng-util-qubes"),
    Path("/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/qubes-core-agent-windows.patch"),
    Path("/srv/qubes-lab/tracker/patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-r43.patch"),
    Path("/srv/qubes-lab/tracker/patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-r43.patch"),
    Path("/srv/qubes-lab/tracker/patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-r43.patch"),
    Path("/srv/qubes-lab/tracker/patches/verified/expansion/c1-top-community/tasket__wyng-backup.patch"),
    Path("/srv/qubes-lab/tracker/patches/verified/expansion/c1-top-community/tasket__wyng-util-qubes.patch"),
]

C_SRC = TESTS_DIR / "test_chain_qwt_to_system.c"
PY_SUITE = TESTS_DIR / "test_chain_restore_appicons_wyng.py"

MODELED_C_FUNCTIONS = [
    "qwt_pipe_check_sddl_dacl",
    "qwt_agent_read_client_string",
    "qwt_agent_set_request_user",
    "qwt_wrapper_dispatch_service",
    "qwt_is_allowed_url",
    "qwt_openurl_handle_request",
    "qwt_vfe_is_dangerous_ext",
    "qwt_vfe_get_temp_filepath",
    "qwt_openinvm_handle_request",
    "qwt_run_two_step_chain",
]

EXPECTED_SUMMARIES = {
    "pre": (
        "C6A_QWT_CHAIN_SUMMARY [PRE_FIX]: cases=17 cross_qube_stage1_user_exec=9 "
        "cross_qube_stage2_system_exec=9 forced_stage1_to_stage2_system_exec=4 "
        "observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0"
    ),
    "stage1_only": (
        "C6A_QWT_CHAIN_SUMMARY [POST_FIX_STAGE1_ONLY]: cases=17 cross_qube_stage1_user_exec=0 "
        "cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=4 "
        "observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0"
    ),
    "stage2_only": (
        "C6A_QWT_CHAIN_SUMMARY [POST_FIX_STAGE2_ONLY]: cases=17 cross_qube_stage1_user_exec=9 "
        "cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=0 "
        "observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0"
    ),
    "post": (
        "C6A_QWT_CHAIN_SUMMARY [POST_FIX_APPLIED]: cases=17 cross_qube_stage1_user_exec=0 "
        "cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=0 "
        "observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0"
    ),
}


def resolve_common_dir() -> Path:
    for cand in COMMON_CANDIDATES:
        if (cand / "pc_guard.h").is_file() and (cand / "py_ast_boundary_check.py").is_file():
            return cand
    raise FileNotFoundError(
        f"Unable to locate common/ verification primitives (checked: {COMMON_CANDIDATES})"
    )


def run_step(title: str, cmd: list[str], env: dict[str, str], cwd: Path | None = None) -> str:
    print(f"\n=== [STEP] {title} ===", flush=True)
    print("$ " + " ".join(shlex.quote(c) for c in cmd), flush=True)
    proc = subprocess.run(
        cmd,
        env=env,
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


def assert_lane_dir_clean() -> None:
    bad = []
    for p in LANE_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".so"):
            bad.append(str(p))
    if bad:
        raise RuntimeError(f"Unexpected build or cache artifacts in lane directory: {bad}")


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 24 Multi-Step Windows QWT, Restore/Appicons, and Wyng Chain Proof Runner"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed (exit 2) if /srv/qubes-lab repositories or verified patches are absent",
    )
    args = ap.parse_args()

    lab_present = all(p.exists() for p in REQUIRED_LAB_PATHS)
    if args.require_lab and not lab_present:
        missing = [str(p) for p in REQUIRED_LAB_PATHS if not p.exists()]
        print(
            f"ERROR: --require-lab specified, but required /srv/qubes-lab paths are missing: {missing}",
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
    scratch = Path(tempfile.mkdtemp(prefix="pc_lane24_run_", dir="/tmp"))
    try:
        print(
            f"Lane 24 (lane-24-chain-windows-qwt-and-restore-wyng) Multi-Step Chain Suite [mode={mode_label}]",
            flush=True,
        )

        run_env = dict(
            os.environ,
            ASAN_OPTIONS="detect_leaks=0",
            UBSAN_OPTIONS="print_stacktrace=1:halt_on_error=1",
            PYTHONDONTWRITEBYTECODE="1",
            PYTHONPYCACHEPREFIX=str(scratch / "pycache"),
        )
        if args.require_lab:
            run_env["PC_LANE24_REQUIRE_LAB"] = "1"

        # 1. Static Python AST Cleanliness Check on Lane 24 Python sources
        run_step(
            "Static Python AST boundary check on Lane 24 sources (py_ast_boundary_check.py --assert-clean)",
            [
                sys.executable,
                "-B",
                str(py_ast_check),
                "--assert-clean",
                str(TESTS_DIR / "run_test.py"),
                str(PY_SUITE),
            ],
            env=run_env,
        )

        # 2. Compile, disassemble (native), and execute all 16 C builds (GCC & Clang x native/ASan+UBSan x 4 defines)
        fn_args = [tok for fn in MODELED_C_FUNCTIONS for tok in ("--fn", fn)]
        fix_variants = (
            ("pre", []),
            ("stage1_only", ["-DFIX_STAGE1_ONLY"]),
            ("stage2_only", ["-DFIX_STAGE2_ONLY"]),
            ("post", ["-DFIX_APPLIED"]),
        )

        for cc in compilers:
            san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
            if cc == "clang":
                san_flags.append("-fno-sanitize=function")

            for build_tag, extra_flags in (("native", []), ("asan_ubsan", san_flags)):
                for fix_tag, defs in fix_variants:
                    bin_out = scratch / f"test_chain_qwt_{cc}_{build_tag}_{fix_tag}"
                    run_step(
                        f"Compile test_chain_qwt_to_system.c ({cc} {build_tag} {fix_tag})",
                        [
                            cc,
                            "-O2",
                            "-g",
                            "-fshort-wchar",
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
                        env=run_env,
                    )
                    if build_tag == "native":
                        run_step(
                            f"ELF CFG indirect-call check ({cc} native {fix_tag}, 10 modeled QWT functions)",
                            [
                                sys.executable,
                                "-B",
                                str(elf_cfg_check),
                                str(bin_out),
                                *fn_args,
                                "--assert-zero-indirect-calls",
                            ],
                            env=run_env,
                        )
                    out = run_step(
                        f"Run test_chain_qwt_to_system ({cc} {build_tag} {fix_tag})",
                        [str(bin_out)],
                        env=run_env,
                    )
                    if "PC_CONTROLLED=1" in out or "PC_CONTROLLED=UNKNOWN" in out:
                        raise RuntimeError(f"Unexpected PC_CONTROLLED state in {cc} {build_tag} {fix_tag}")
                    exp_line = EXPECTED_SUMMARIES[fix_tag]
                    if exp_line not in out:
                        raise RuntimeError(
                            f"Missing expected summary '{exp_line}' in {cc} {build_tag} {fix_tag}"
                        )

        # 3. Run pytest on Chain C6-B (#11317 + #11324 + Pillow PNG) & Chain C6-C (Wyng 3-step chain)
        run_step(
            f"Run pytest on test_chain_restore_appicons_wyng.py [mode={mode_label}]",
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
            env=run_env,
            cwd=scratch,
        )

        assert_lane_dir_clean()
        print(
            f"\nLANE_24_ALL_CHAIN_PROOFS_PASSED [mode={mode_label}]: "
            "Chain C6-A (QWT OpenURL/OpenInVM -> Pipe SYSTEM double circuit-breaker), "
            "Chain C6-B (#11317 -> #11324 -> Pillow PNG dom0_startup_pc=0 & 0 post-fix outside writes), and "
            "Chain C6-C (Wyng UUID-swap downgrade -> qmeta.tgz symlink notes.txt exfiltration vs "
            "dom0_pc_controlled=0 & independent Stage-1/Stage-2 fixes) verified.",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
