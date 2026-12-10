#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Verification Runner for Lane 25
(lane-25-chain-preload-policy-audio-converters).

Verifies end-to-end across C and Python:
  1. Chain C7-A (3-Step): 49-MEDIUM Preloaded DispVM bogus audiovm-dom0 tag &
     stale firewall -> 20/50-LOW @tag:audiovm-* / stale default_dispvm qrexec
     policy evaluation -> 35-LOW pipewire-qubes get_domid_from_qdb() returning
     domid = 0 (dom0) + local Class B spa_source teardown UAF.
  2. Chain C7-B (3-Hop): Sender Qube -> Disposable Img/PDF Converter Qube
     (33-MEDIUM qubesimgconverter msl:/ephemeral:/-write & qubespdfconverter)
     -> Receiver Qube Client RGB/PDF/Video Parser.
  3. Chain C7-C (2-Step): GUI Spoofing (#11316 / 08-MEDIUM P4-01 border/titlebar
     clip) -> 01-MEDIUM qubes.StartApp >37-char App-ID & 36-LOW qubes-manager
     RichText HTML markup.

All temporary compiler and Python outputs are confined to /tmp/pc_lane25_run_*
and deleted on exit.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
C_SRC = TESTS_DIR / "test_chain_pipewire_domid0.c"
PY_SUITE = TESTS_DIR / "test_chain_preload_policy_converters.py"

REPOS_ROOT = Path("/srv/qubes-lab/repos")
VERIFIED_PATCHES_ROOT = Path("/srv/qubes-lab/tracker/patches/verified")

REQUIRED_LAB_REPOS = (
    "qubes-core-admin",
    "qubes-core-qrexec",
    "qubes-gui-agent-linux",
    "qubes-linux-utils",
    "qubes-app-linux-pdf-converter",
    "qubes-core-agent-linux",
    "qubes-app-linux-img-converter",
    "qubes-manager",
)

C_BOUNDARY_FNS = (
    "pw_parse_number_model",
    "pw_get_domid_from_props_model",
    "pw_get_domid_from_qdb_model",
    "dom0_vchan_audio_gate_model",
    "pw_module_init_connect_chain_model",
    "pw_impl_decref_teardown_model",
    "c7b_receiver_rgba_header_parse_model",
    "c7c_guid_handle_map_reparent_model",
)

PREBUILT_ELF_CHECKS = (
    (
        Path("/srv/qubes-lab/runs/frontiers-20261203/live-bins/ga-r43/pipewire/qubes-pw-module.so"),
        ("get_domid_from_props@@Base",),
    ),
    (
        Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/pacat-simple-vchan.fc41"),
        ("vchan_rec_callback",),
    ),
    (
        Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qubes-guid.fc41"),
        ("handle_map", "moveresize_vm_window"),
    ),
)

UPSTREAM_AST_TARGETS = (
    REPOS_ROOT / "qubes-core-admin/qubes/ext/audio.py",
    REPOS_ROOT / "qubes-core-admin/qubes/ext/gui.py",
    REPOS_ROOT / "qubes-core-admin/qubes/firewall.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/dispvm.py",
    REPOS_ROOT / "qubes-core-admin/qubes/vm/mix/dvmtemplate.py",
    REPOS_ROOT / "qubes-core-qrexec/qrexec/policy",
    REPOS_ROOT / "qubes-linux-utils/imgconverter/qubesimgconverter",
    REPOS_ROOT / "qubes-app-linux-pdf-converter/qubespdfconverter",
    REPOS_ROOT / "qubes-core-agent-linux/qubes-rpc/qubes.StartApp",
    REPOS_ROOT / "qubes-core-agent-linux/qubesagent/xdg.py",
    REPOS_ROOT / "qubes-app-linux-img-converter/qimg-convert-client",
    REPOS_ROOT / "qubes-manager/qubesmanager/utils.py",
    REPOS_ROOT / "qubes-manager/qubesmanager/restore.py",
    REPOS_ROOT / "qubes-manager/qubesmanager/qvm_template_gui.py",
)

UPSTREAM_SHELL_SCRIPTS = (
    REPOS_ROOT / "qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA",
    REPOS_ROOT / "qubes-app-linux-img-converter/qvm-convert-img",
    REPOS_ROOT / "qubes-app-linux-img-converter/qvm-convert-img.gnome",
    REPOS_ROOT / "qubes-app-linux-pdf-converter/qvm-convert-pdf.gnome",
)


def resolve_common_dir() -> Path:
    candidates = [
        LANE_DIR.parent / "common",
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if (cand / "pc_guard.h").is_file() and (cand / "elf_cfg_check.py").is_file():
            return cand
    raise FileNotFoundError("Could not locate common/ directory (pc_guard.h, elf_cfg_check.py)")


def banner(msg: str) -> None:
    print(f"\n=== {msg} ===", flush=True)


def run_cmd(
    cmd: list[str],
    check: bool = True,
    env: dict[str, str] | None = None,
) -> subprocess.CompletedProcess[str]:
    if (
        cmd
        and Path(str(cmd[0])).name.startswith("clang")
        and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd)
        and "-fno-sanitize=function" not in [str(x) for x in cmd]
    ):
        cmd = [*cmd, "-fno-sanitize=function"]
    proc = subprocess.run(cmd, text=True, capture_output=True, env=env)
    if check and proc.returncode != 0:
        sys.stderr.write(f"COMMAND FAILED (rc={proc.returncode}): {' '.join(cmd)}\n")
        sys.stderr.write(proc.stdout or "")
        sys.stderr.write(proc.stderr or "")
        raise RuntimeError(f"Command failed: {' '.join(cmd)}")
    return proc


def assert_pc_guard_lines_honest(stdout: str) -> None:
    report_lines = [ln for ln in stdout.splitlines() if ln.startswith("[") and "PC_CONTROLLED=" in ln]
    if len(report_lines) != 5:
        raise RuntimeError(f"Expected 5 pc_guard report lines, got {len(report_lines)}:\n{stdout}")
    for ln in report_lines:
        if "msg_valid=1" not in ln or "pc_unknown=0" not in ln or "PC_CONTROLLED=UNKNOWN" in ln:
            raise RuntimeError(f"Invalid or unknown pc_guard telemetry line: {ln}")


def verify_c_matrix_and_elf_cfg(
    scratch: Path, common_dir: Path, base_env: dict[str, str], lab_mode: bool
) -> None:
    banner("PHASE 1: STATIC ELF CFG & 8-CONFIG C MATRIX (GCC & CLANG x NATIVE & ASAN/UBSAN)")
    elf_cfg = common_dir / "elf_cfg_check.py"

    for cc in ("gcc", "clang"):
        if not shutil.which(cc):
            raise RuntimeError(f"Required C compiler not found in PATH: {cc}")

        # 1. Compile .o objects and verify 0 dynamic indirect calls/jumps
        pre_o = scratch / f"chain_{cc}_pre.o"
        post_o = scratch / f"chain_{cc}_post.o"
        base_cflags = [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", f"-I{common_dir}"]
        run_cmd([*base_cflags, "-c", str(C_SRC), "-o", str(pre_o)], env=base_env)
        run_cmd([*base_cflags, "-DFIX_APPLIED", "-c", str(C_SRC), "-o", str(post_o)], env=base_env)

        fn_flags: list[str] = []
        for fn in C_BOUNDARY_FNS:
            fn_flags.extend(["--fn", fn])

        for obj in (pre_o, post_o):
            cfg_res = run_cmd(
                [sys.executable, "-B", str(elf_cfg), str(obj), *fn_flags, "--assert-zero-indirect-calls"],
                env=base_env,
            )
            print(cfg_res.stdout.strip(), flush=True)

        # 2. Native -O2 -g -Wall -Wextra -Werror pre-fix and post-fix pc_guard_run_forked
        pre_nat = scratch / f"chain_{cc}_pre_nat"
        post_nat = scratch / f"chain_{cc}_post_nat"
        run_cmd([*base_cflags, str(C_SRC), "-o", str(pre_nat)], env=base_env)
        run_cmd([*base_cflags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_nat)], env=base_env)

        pre_out = run_cmd([str(pre_nat)], env=base_env).stdout
        print(f"--- [{cc} native -O2 PRE-FIX] ---\n{pre_out.strip()}", flush=True)
        assert_pc_guard_lines_honest(pre_out)
        if "LANE25_C_PRE_FIX_VERIFIED" not in pre_out:
            raise RuntimeError(f"{cc} pre-fix verification marker missing")

        post_out = run_cmd([str(post_nat)], env=base_env).stdout
        print(f"--- [{cc} native -O2 POST-FIX (-DFIX_APPLIED)] ---\n{post_out.strip()}", flush=True)
        assert_pc_guard_lines_honest(post_out)
        if "LANE25_C_POST_FIX_PASS" not in post_out:
            raise RuntimeError(f"{cc} post-fix pass marker missing")

        # 3. ASan + UBSan (-fsanitize=address,undefined, -fno-sanitize=function on clang)
        san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]
        if cc == "clang":
            san_flags.append("-fno-sanitize=function")
        pre_san = scratch / f"chain_{cc}_pre_san"
        post_san = scratch / f"chain_{cc}_post_san"
        run_cmd([*base_cflags, *san_flags, str(C_SRC), "-o", str(pre_san)], env=base_env)
        run_cmd(
            [*base_cflags, "-DFIX_APPLIED", *san_flags, str(C_SRC), "-o", str(post_san)],
            env=base_env,
        )

        san_env = dict(base_env, ASAN_OPTIONS="detect_leaks=0:halt_on_error=1:exitcode=86")
        uaf_pairs = [
            ln.strip().split()
            for ln in run_cmd([str(pre_san), "--list-uaf"], env=san_env).stdout.splitlines()
            if ln.strip()
        ]
        for case_name, expects_uaf_s in uaf_pairs:
            expects_uaf = int(expects_uaf_s) == 1
            pre_case = run_cmd([str(pre_san), "--direct", case_name], check=False, env=san_env)
            if expects_uaf:
                if pre_case.returncode == 0:
                    raise RuntimeError(
                        f"{cc} ASan pre-fix unexpectedly passed local UAF case {case_name}"
                    )
                print(
                    f"[ASAN PRE {cc}]  {case_name}: caught local Class B spa_source UAF (rc={pre_case.returncode})",
                    flush=True,
                )
            else:
                if pre_case.returncode != 0:
                    raise RuntimeError(
                        f"{cc} ASan pre-fix failed cross-boundary case {case_name} (rc={pre_case.returncode})"
                    )
                print(
                    f"[ASAN PRE {cc}]  {case_name}: PASS (rc=0, 0 memory errors)",
                    flush=True,
                )

            post_case = run_cmd([str(post_san), "--direct", case_name], check=True, env=san_env)
            print(
                f"[ASAN POST {cc}] {case_name}: PASS (rc={post_case.returncode}, 0 sanitizer errors)",
                flush=True,
            )

    if lab_mode:
        banner("PHASE 1b: PRE-BUILT LAB BINARY ELF CFG CROSS-CHECKS")
        for bin_path, fns in PREBUILT_ELF_CHECKS:
            if not bin_path.is_file():
                raise FileNotFoundError(f"Expected pre-built lab binary missing: {bin_path}")
            cmd = [sys.executable, "-B", str(elf_cfg), str(bin_path)]
            for fn in fns:
                cmd.extend(["--fn", fn])
            cmd.append("--assert-zero-indirect-calls")
            res = run_cmd(cmd, env=base_env)
            print(res.stdout.strip(), flush=True)


def verify_python_ast_and_shell(
    common_dir: Path, base_env: dict[str, str], lab_mode: bool
) -> None:
    banner("PHASE 2: STATIC PYTHON AST & SHELL BOUNDARY CHECKS")
    ast_tool = common_dir / "py_ast_boundary_check.py"

    # Always scan Lane 25 Python files with --assert-clean
    local_res = run_cmd(
        [sys.executable, "-B", str(ast_tool), "--assert-clean", str( Path(__file__).resolve() ), str(PY_SUITE)],
        env=base_env,
    )
    print(local_res.stdout.strip(), flush=True)

    if lab_mode:
        existing_targets = [str(p) for p in UPSTREAM_AST_TARGETS if p.exists()]
        if len(existing_targets) != len(UPSTREAM_AST_TARGETS):
            missing = [str(p) for p in UPSTREAM_AST_TARGETS if not p.exists()]
            raise FileNotFoundError(f"Missing upstream AST scan targets: {missing}")
        up_res = run_cmd(
            [sys.executable, "-B", str(ast_tool), "--assert-clean", *existing_targets],
            env=base_env,
        )
        print(up_res.stdout.strip(), flush=True)

        eval_re = re.compile(r"(^|[;&|\s])eval(\s|$)")
        for script in UPSTREAM_SHELL_SCRIPTS:
            if not script.is_file():
                raise FileNotFoundError(f"Missing upstream shell script: {script}")
            run_cmd(["/bin/sh", "-n", str(script)], env=base_env)
            for idx, line in enumerate(script.read_text(encoding="utf-8").splitlines(), 1):
                stripped = line.strip()
                if stripped.startswith("#"):
                    continue
                if eval_re.search(stripped):
                    raise RuntimeError(f"Unexpected eval found in {script}:{idx}: {line}")
            print(f"[SH -n + 0-EVAL PASS] {script}", flush=True)


def verify_python_and_cross_language_chains(
    base_env: dict[str, str], require_lab: bool, lab_mode: bool
) -> None:
    banner("PHASE 3: MULTI-STEP CHAIN END-TO-END PYTEST & STANDALONE UNITTEST SUITE")
    pytest_env = dict(base_env)
    if require_lab:
        pytest_env["QUBES_PC_REQUIRE_LAB"] = "1"
    pytest_res = run_cmd(
        [sys.executable, "-B", "-m", "pytest", "-v", "-p", "no:cacheprovider", str(PY_SUITE)],
        env=pytest_env,
    )
    print(pytest_res.stdout.strip(), flush=True)

    standalone_env = dict(
        base_env,
        QUBES_PC_REPOS_ROOT="/nonexistent_clean_clone_check",
        QUBES_PC_PATCHES_ROOT="/nonexistent_clean_clone_check",
    )
    standalone_env.pop("QUBES_PC_REQUIRE_LAB", None)
    unit_res = run_cmd([sys.executable, "-B", str(PY_SUITE), "-v"], env=standalone_env)
    combined = (unit_res.stdout or "") + (unit_res.stderr or "")
    print(combined.strip(), flush=True)

    if lab_mode:
        dirty = []
        for rname in REQUIRED_LAB_REPOS:
            rdir = REPOS_ROOT / rname
            st = run_cmd(["git", "--no-optional-locks", "-C", str(rdir), "status", "-s"], env=base_env)
            if st.stdout.strip():
                dirty.append((rname, st.stdout.strip()))
        if dirty:
            raise RuntimeError(f"Read-only repository hygiene check failed: {dirty}")
        print(
            f"[REPO HYGIENE PASS] 0 modified/untracked files across {len(REQUIRED_LAB_REPOS)} upstream repos.",
            flush=True,
        )


def assert_tests_dir_clean() -> None:
    bad: list[str] = []
    for p in TESTS_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (
            ".pyc",
            ".pyo",
            ".o",
            ".so",
            ".ko",
        ):
            bad.append(str(p))
        elif p.is_file() and p.suffix == "" and p.name not in ("run_test.py",):
            with p.open("rb") as fh:
                if fh.read(4) == b"\x7fELF":
                    bad.append(str(p))
    if bad:
        raise RuntimeError(f"Tests directory contains build or cache artifacts: {bad}")


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 25 Multi-Step Preload + Policy + PipeWire + Converters + GUI Chain Verifier"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed unless /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches/verified are mounted",
    )
    args = ap.parse_args()

    lab_available = all((REPOS_ROOT / r).is_dir() for r in REQUIRED_LAB_REPOS) and (
        VERIFIED_PATCHES_ROOT.is_dir()
    )
    if args.require_lab and not lab_available:
        missing = [str(REPOS_ROOT / r) for r in REQUIRED_LAB_REPOS if not (REPOS_ROOT / r).is_dir()]
        if not VERIFIED_PATCHES_ROOT.is_dir():
            missing.append(str(VERIFIED_PATCHES_ROOT))
        sys.stderr.write(
            f"ERROR: --require-lab requested, but required lab paths are unavailable: {missing}\n"
        )
        return 2

    common_dir = resolve_common_dir()
    scratch = Path(tempfile.mkdtemp(prefix="pc_lane25_run_", dir="/tmp"))
    base_env = dict(
        os.environ,
        PYTHONDONTWRITEBYTECODE="1",
        PYTHONPYCACHEPREFIX=str(scratch / "pycache"),
    )

    try:
        mode = "FULL_LAB" if lab_available else "CLEAN_CLONE_STANDALONE"
        print(f"Lane 25 Chain Verification Suite [mode={mode}]", flush=True)
        verify_c_matrix_and_elf_cfg(scratch, common_dir, base_env, lab_available)
        verify_python_ast_and_shell(common_dir, base_env, lab_available)
        verify_python_and_cross_language_chains(base_env, args.require_lab, lab_available)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    assert_tests_dir_clean()
    banner("LANE 25 CHAIN VERIFICATION COMPLETE: ALL C7-A, C7-B, AND C7-C CHECKS PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
