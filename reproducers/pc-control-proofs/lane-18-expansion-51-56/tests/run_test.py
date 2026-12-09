#!/usr/bin/env python3
"""
Standalone & Lab-Integrated PC-Control Proof Runner for Lane 18
(lane-18-expansion-51-56: Expansion Advisories 51-MEDIUM..56-MEDIUM, E5 Forum
fail-closed reference scripts 50-sys-dns-fail-closed & 50-vpn-fail-closed,
v3-windows-gui/GW-1, p1-xen-419/0019, and p3-qemu-902/0019-0020).

Execution modes:
  1. Full Lab Mode (when /srv/qubes-lab/tracker/patches/verified/expansion is
     mounted, or --require-lab is passed):
     - Fails closed (exit 2) if --require-lab is passed and
       /srv/qubes-lab/tracker/patches/verified/expansion is missing.
     - Compiles & runs test_pc_expansion_c.c across GCC and Clang under both
       native (-O2 -g -Wall -Wextra -Werror) and AddressSanitizer/UBSan
       (-fsanitize=address,undefined, with -fno-sanitize=function on Clang)
       across both pre-fix and -DFIX_APPLIED builds (8 builds total).
     - Verifies 19/19 modeled C functions on all 4 native binaries plus real
       patched upstream objects (qubes-pecheck/winpe.o,
       qubes-core-vchan-socket/vchan/{ring,socket}.o) with
       common/elf_cfg_check.py --assert-zero-indirect-calls.
     - Runs common/py_ast_boundary_check.py --assert-clean and executes all 5
       pytest suites in test_pc_expansion_py.py (including 71/71 SHA-256
       digests, shell syntax checks, and upstream AST cross-checks).
  2. Clean-Clone Standalone Mode (when /srv/qubes-lab is absent or masked by
     tmpfs):
     - Runs all 8 GCC/Clang native + ASan/UBSan pre/post C builds, all 4
       19-function elf_cfg_check.py --assert-zero-indirect-calls checks,
       py_ast_boundary_check.py --assert-clean, and all 5 pytest suites
       standalone with zero /srv/qubes-lab dependency.

All temporary compiler outputs and Python caches stay strictly inside
/tmp/pc_lane18_* and are removed unconditionally on exit.
"""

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
COMMON_DIR = LANE_DIR.parent / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

EXPANSION_PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches/verified/expansion")
E5_REFERENCE_DIR = Path("/srv/qubes-lab/tracker/advisories/03-community-vpn-guides-leaks/reference")
REPOS_DIR = Path("/srv/qubes-lab/repos")

C_SRC = TESTS_DIR / "test_pc_expansion_c.c"
PY_SUITE = TESTS_DIR / "test_pc_expansion_py.py"

MODELED_C_FUNCTIONS = [
    "bindp_bind_model",
    "bindp_get_address_family_model",
    "bindp_parse_port_model",
    "kloak_check_screen_touch_model",
    "kloak_traverse_line_model",
    "kloak_validate_layer_and_env_model",
    "vchan_ring_size_calc_model",
    "vchan_check_sun_path_model",
    "vchan_node_parse_args_model",
    "pecheck_get_section_name_model",
    "pecheck_validate_align_and_sig_model",
    "xen_bunzip2_get_bits_model",
    "xen_bunzip2_huffman_step_model",
    "gw1_send_screen_grants_model",
    "gw1_start_frame_processing_model",
    "qemu_uas_free_req_model",
    "qemu_uas_cancel_io_model",
    "qemu_ide_trim_drain_model",
    "qrexec_sanitize_name_model",
]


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


def assert_tests_dir_clean() -> None:
    bad = []
    for p in LANE_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".so"):
            bad.append(str(p))
    if bad:
        raise RuntimeError(f"Unexpected build/cache artifacts in lane directory: {bad}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 18 Expansion Advisories 51-56 PC-Control Proof Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed if /srv/qubes-lab/tracker/patches/verified/expansion is absent",
    )
    args = ap.parse_args()

    lab_present = EXPANSION_PATCHES_DIR.is_dir() and E5_REFERENCE_DIR.is_dir()
    if args.require_lab and not lab_present:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab/tracker/patches/verified/expansion "
            "or E5 reference directory is missing.",
            file=sys.stderr,
        )
        return 2

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    if len(compilers) < 2:
        raise RuntimeError(f"Both gcc and clang are required; found: {compilers}")

    mode_label = "FULL_LAB_CROSSCHECK" if lab_present else "CLEAN_CLONE_STANDALONE"
    scratch = Path(tempfile.mkdtemp(prefix="pc_lane18_run_", dir="/tmp"))
    try:
        print(f"Lane 18 (lane-18-expansion-51-56) PC-Control Proof Suite [mode={mode_label}]", flush=True)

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
                    bin_out = scratch / f"test_pc_expansion_c_{cc}_{build_tag}_{fix_tag}"
                    run_step(
                        f"Compile test_pc_expansion_c.c ({cc} {build_tag} {fix_tag})",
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
                            f"ELF CFG indirect-call check ({cc} native {fix_tag}, 19 modeled functions)",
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
                        f"Run test_pc_expansion_c ({cc} {build_tag} {fix_tag})",
                        [str(bin_out)],
                        env=san_env,
                    )
                    if "PC_CONTROLLED=1" in out:
                        raise RuntimeError(f"Unexpected PC_CONTROLLED=1 in {cc} {build_tag} {fix_tag}")
                    if fix_tag == "post":
                        expected_summary = (
                            "EXPANSION_C_SUMMARY [POST-FIX]: total=8 "
                            "observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0"
                        )
                    elif build_tag == "native":
                        expected_summary = (
                            "EXPANSION_C_SUMMARY [PRE-FIX]: total=8 "
                            "observed_PC_CONTROLLED_0=8 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0"
                        )
                    else:
                        expected_summary = (
                            "EXPANSION_C_SUMMARY [PRE-FIX]: total=8 "
                            "observed_PC_CONTROLLED_0=4 PC_CONTROLLED_UNKNOWN=4 PC_CONTROLLED_1=0 canary_hits=0"
                        )
                    if expected_summary not in out:
                        raise RuntimeError(
                            f"Missing expected summary '{expected_summary}' in {cc} {build_tag} {fix_tag}"
                        )

        # 2. In live-lab mode, also verify real patched upstream ELF objects (winpe.o, ring.o, socket.o)
        if lab_present and (REPOS_DIR / "qubes-pecheck").is_dir() and (REPOS_DIR / "qubes-core-vchan-socket").is_dir():
            pe_tree = scratch / "upstream_pecheck_post"
            extract_git_archive(REPOS_DIR / "qubes-pecheck", "origin/HEAD", pe_tree)
            run_step(
                "Apply verified qubes-pecheck.patch to scratch tree",
                [
                    "patch",
                    "-d",
                    str(pe_tree),
                    "-p1",
                    "--batch",
                    "--forward",
                    "-i",
                    str(EXPANSION_PATCHES_DIR / "e4-qubes-extra/qubes-pecheck.patch"),
                ],
                env=san_env,
            )
            winpe_o = scratch / "winpe_post.o"
            run_step(
                "Compile upstream patched qubes-pecheck winpe.o (-O2 -g -Wall -Wextra -Werror)",
                ["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-std=gnu11", "-c", str(pe_tree / "winpe.c"), "-o", str(winpe_o)],
                env=san_env,
            )
            run_step(
                "ELF CFG check on upstream patched winpe.o (--assert-zero-indirect-calls)",
                [sys.executable, "-B", str(ELF_CFG_CHECK), str(winpe_o), "--assert-zero-indirect-calls"],
                env=san_env,
            )

            vc_tree = scratch / "upstream_vchan_socket_post"
            extract_git_archive(REPOS_DIR / "qubes-core-vchan-socket", "origin/HEAD", vc_tree)
            run_step(
                "Apply verified qubes-core-vchan-socket.patch to scratch tree",
                [
                    "patch",
                    "-d",
                    str(vc_tree),
                    "-p1",
                    "--batch",
                    "--forward",
                    "-i",
                    str(EXPANSION_PATCHES_DIR / "e4-qubes-extra/qubes-core-vchan-socket.patch"),
                ],
                env=san_env,
            )
            for c_rel in ("vchan/ring.c", "vchan/socket.c"):
                obj_p = scratch / f"vchan_{Path(c_rel).stem}_post.o"
                run_step(
                    f"Compile upstream patched qubes-core-vchan-socket {c_rel} (-O2 -g -Wall -Wextra -Werror)",
                    ["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-std=gnu11", "-c", str(vc_tree / c_rel), "-o", str(obj_p)],
                    env=san_env,
                )
                run_step(
                    f"ELF CFG check on upstream patched {obj_p.name} (--assert-zero-indirect-calls)",
                    [sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_p), "--assert-zero-indirect-calls"],
                    env=san_env,
                )

        # 3. Static Python AST Cleanliness Check on Lane 18 Python sources
        run_step(
            "Static Python AST boundary check on Lane 18 sources (py_ast_boundary_check.py --assert-clean)",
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

        # 4. Run full pytest pre/post + SHA256SUMS + syntax/AST suite
        pytest_env = dict(san_env)
        if args.require_lab:
            pytest_env["PC_LANE18_REQUIRE_LAB"] = "1"
        run_step(
            f"Run pytest on test_pc_expansion_py.py [mode={mode_label}]",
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

        assert_tests_dir_clean()
        print(
            f"\nLANE_18_ALL_PROOFS_PASSED [mode={mode_label}]: "
            "Advisories 51-56, E5 fail-closed reference scripts, v3-windows-gui/GW-1, "
            "p1-xen-419/0019, and p3-qemu-902/0019-0020 verified (post-fix PC_CONTROLLED=0, build_host_cmd_hits=0).",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
