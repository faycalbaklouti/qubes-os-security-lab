#!/usr/bin/env python3
"""
Standalone portable runner for Lane 09 (lane-09-11316-p4-gui-daemon) of the
Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite.

Executes:
  1. Static ELF hardening (readelf -W -h -l -d -n -s) and CFG indirect-branch
     audit (elf_cfg_check.py) on pre-built dom0 qubes-guid binaries on AWS
     (when present) and on freshly compiled pre-fix / post-fix .o objects.
  2. Python AST boundary verification (py_ast_boundary_check.py --assert-clean)
     on qubesguidaemon/mic.py (23-MEDIUM H03-04) and s4-dom0-wm-gui Python GUI
     components (qui, qubes_config, qubesmanager, menu_settings, qubes-i3status,
     webcam_formats) when present.
  3. 8-configuration C verification matrix (GCC & Clang x Native & ASan/UBSan/LSan
     x Pre-Fix & Post-Fix -DFIX_APPLIED) proving PC_CONTROLLED == 0 and
     canary_hits == 0 across all 7 forked test suites both pre-fix and post-fix,
     and exit == 0 with 0/6 security invariant failures post-fix.
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
C_SRC = TESTS_DIR / "test_pc_gui_daemon_and_wm.c"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

TARGET_C_FUNCTIONS = [
    "handle_configure_from_vm",
    "handle_map",
    "get_net_workarea",
    "update_work_area",
    "handle_clipboard_req",
    "handle_clipboard_data",
    "handle_wmhints",
    "handle_normal_hints",
    "do_shm_update",
    "moveresize_vm_window",
    "process_xevent_mapnotify",
    "dump_window_grant_refs",
    "process_request",
    "getQubesLabel",
    "readQubesVmNameProp",
    "window_update_qubes_label",
    "shm_segsz_mfns",
]

AWS_STAGE_GUID = Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid")
AWS_UNSTRIPPED_GUID = Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qubes-guid.fc41")
AWS_RPM_V4320_GUID = Path(
    "/srv/qubes-lab/runs/expansion-20261209/verify-carbon-v4/build/rpm-v4320/usr/bin/qubes-guid"
)
AWS_POST_P4_GUID = Path(
    "/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/p4-fable-fix/bin/qubes-guid.plain-v4320-post-p4"
)

AWS_PYTHON_TARGETS = [
    Path("/srv/qubes-lab/repos/qubes-gui-daemon/qubesguidaemon/mic.py"),
    Path("/srv/qubes-lab/repos/qubes-desktop-linux-manager/qui"),
    Path("/srv/qubes-lab/repos/qubes-desktop-linux-manager/qubes_config/global_config/device_attachments.py"),
    Path("/srv/qubes-lab/repos/qubes-manager/qubesmanager/qube_manager.py"),
    Path("/srv/qubes-lab/repos/qubes-manager/qubesmanager/template_manager.py"),
    Path("/srv/qubes-lab/repos/qubes-manager/qubesmanager/utils.py"),
    Path("/srv/qubes-lab/repos/qubes-desktop-linux-menu/qubes_menu_settings/menu_settings.py"),
    Path("/srv/qubes-lab/repos/qubes-desktop-linux-i3-settings-qubes/qubes-i3status.py"),
    Path("/srv/qubes-lab/repos/qubes-video-companion/scripts/webcam-formats/webcam_formats.py"),
]


def run_cmd(cmd, env=None, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    print(f"$ {" ".join(str(x) for x in cmd)}", flush=True)
    proc = subprocess.run(cmd, text=True, capture_output=True, env=env)
    if proc.stdout:
        print(proc.stdout, end="" if proc.stdout.endswith("\n") else "\n", flush=True)
    if proc.stderr:
        print(proc.stderr, end="" if proc.stderr.endswith("\n") else "\n", flush=True)
    if check and proc.returncode != 0:
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {" ".join(str(x) for x in cmd)}")
    return proc


def inspect_elf_hardening(bin_path: Path, label: str):
    print(f"\n=== [ELF Hardening Inspection: {label}] ===", flush=True)
    proc = run_cmd(["readelf", "-W", "-h", "-l", "-d", "-n", str(bin_path)])
    sym_proc = run_cmd(["readelf", "-W", "-s", str(bin_path)], check=False)
    out = proc.stdout
    pie = ("DYN (Position-Independent Executable file)" in out) or ("PIE" in out)
    relro = "GNU_RELRO" in out
    bind_now = ("BIND_NOW" in out) or ("Flags: NOW" in out)
    nx_stack = bool(re.search(r"GNU_STACK\s+0x[0-9a-f]+\s+0x[0-9a-f]+\s+0x[0-9a-f]+\s+0x[0-9a-f]+\s+0x[0-9a-f]+\s+RW\s", out))
    cet_ibt = "IBT" in out
    cet_shstk = "SHSTK" in out
    stack_chk = "__stack_chk_fail" in sym_proc.stdout
    print(
        f"[{label} HARDENING SUMMARY] PIE={pie} GNU_RELRO={relro} BIND_NOW={bind_now} "
        f"NX_GNU_STACK_RW={nx_stack} CET_IBT={cet_ibt} CET_SHSTK={cet_shstk} "
        f"STACK_CHK_FAIL={stack_chk}",
        flush=True,
    )
    if not (pie and relro and nx_stack):
        raise AssertionError(f"Expected baseline PIE + GNU_RELRO + NX stack on {bin_path}")


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true")
    args = ap.parse_args()
    if args.require_lab:
        if not AWS_STAGE_GUID.is_file() or not any(p.exists() for p in AWS_PYTHON_TARGETS):
            raise FileNotFoundError("--require-lab: missing AWS qubes-guid or Python repos")
    tmp_dir = Path(tempfile.mkdtemp(prefix="pc_lane09_"))
    try:
        print("=== Lane 09: Cross-Boundary PC/RIP Control Verification Runner ===", flush=True)
        print(f"Temp build workspace: {tmp_dir}", flush=True)

        # 1. Real dom0 qubes-guid static ELF hardening & CFG inspection (when on AWS)
        if AWS_STAGE_GUID.exists():
            inspect_elf_hardening(AWS_STAGE_GUID, "stage-dom0-qubes-guid")
            run_cmd([sys.executable, str(ELF_CFG_CHECK), str(AWS_STAGE_GUID)])

        if AWS_UNSTRIPPED_GUID.exists():
            print("\n=== [ELF CFG Audit: Unstripped Companion qubes-guid.fc41] ===", flush=True)
            guid_fns = [
                "--fn", "main",
                "--fn", "process_xevent_core",
                "--fn", "handle_map",
                "--fn", "do_shm_update",
                "--fn", "moveresize_vm_window",
                "--fn", "force_on_screen",
                "--fn", "validate_override_redirect",
                "--fn", "update_work_area",
                "--fn", "x11_error_handler",
                "--fn", "save_clipboard_metadata",
                "--fn", "load_clipboard_metadata",
                "--fn", "get_clipboard_xevent_timestamp",
                "--assert-zero-indirect-calls",
            ]
            run_cmd([sys.executable, str(ELF_CFG_CHECK), str(AWS_UNSTRIPPED_GUID), *guid_fns])

        if AWS_RPM_V4320_GUID.exists():
            inspect_elf_hardening(AWS_RPM_V4320_GUID, "official-rpm-v4.3.20-fc41-qubes-guid")

        if AWS_POST_P4_GUID.exists():
            print("\n=== [ELF CFG Audit: Post-P4 RPM-flags qubes-guid.plain-v4320-post-p4] ===", flush=True)
            post_p4_fns = [
                "--fn", "main",
                "--fn", "process_xevent_core",
                "--fn", "handle_map",
                "--fn", "moveresize_vm_window",
                "--fn", "update_work_area",
                "--fn", "handle_clipboard_data",
                "--fn", "handle_wmname",
                "--fn", "validate_override_redirect",
                "--fn", "force_on_screen",
                "--fn", "x11_error_handler",
                "--assert-zero-indirect-calls",
            ]
            run_cmd([sys.executable, str(ELF_CFG_CHECK), str(AWS_POST_P4_GUID), *post_p4_fns])

        # 2. Python AST boundary check on mic.py & s4-dom0-wm-gui Python files
        existing_py = [str(p) for p in AWS_PYTHON_TARGETS if p.exists()]
        if existing_py and PY_AST_CHECK.exists():
            print("\n=== [Python AST Boundary Check: mic.py & qui / s4-dom0-wm-gui] ===", flush=True)
            run_cmd([sys.executable, str(PY_AST_CHECK), "--assert-clean", *existing_py])
        else:
            print("\n[INFO] AWS Python repositories not mounted locally; skipping repo AST scan.", flush=True)

        # 3. Compile pre.o & post.o and assert zero dynamic indirect calls across all 17 functions
        print("\n=== [Compiled Object CFG Verification: pre.o & post.o] ===", flush=True)
        fn_args = []
        for fn in TARGET_C_FUNCTIONS:
            fn_args.extend(["--fn", fn])

        pre_o = tmp_dir / "test_pre.o"
        post_o = tmp_dir / "test_post.o"
        run_cmd(["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-c", str(C_SRC), "-o", str(pre_o)])
        run_cmd(["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-DFIX_APPLIED", "-c", str(C_SRC), "-o", str(post_o)])
        run_cmd([sys.executable, str(ELF_CFG_CHECK), str(pre_o), "--assert-zero-indirect-calls", *fn_args])
        run_cmd([sys.executable, str(ELF_CFG_CHECK), str(post_o), "--assert-zero-indirect-calls", *fn_args])

        # 4. Dynamic 8-Configuration Verification Matrix
        compilers = ["gcc"]
        if shutil.which("clang"):
            compilers.append("clang")

        base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
        san_flags = [
            "-fsanitize=address,undefined",
            "-fno-sanitize-recover=all",
            "-fno-omit-frame-pointer",
        ]

        configs = []
        for cc in compilers:
            configs.append((f"{cc}_pre_native", cc, base_flags, False, False))
            configs.append((f"{cc}_post_native", cc, base_flags + ["-DFIX_APPLIED"], True, False))
            configs.append((f"{cc}_pre_asan_ubsan", cc, base_flags + san_flags, False, True))
            configs.append((f"{cc}_post_asan_ubsan_lsan", cc, base_flags + san_flags + ["-DFIX_APPLIED"], True, True))

        total_runs = 0
        for name, cc, flags, is_post, use_san in configs:
            print(f"\n=== [Dynamic Matrix Config: {name}] ===", flush=True)
            bin_out = tmp_dir / name
            run_cmd([cc, *flags, str(C_SRC), "-o", str(bin_out)])

            env = os.environ.copy()
            if use_san:
                env["ASAN_OPTIONS"] = "detect_leaks=1:halt_on_error=1"
                env["UBSAN_OPTIONS"] = "halt_on_error=1:print_stacktrace=1"

            proc = run_cmd([str(bin_out)], env=env, check=False)
            expected_rc = 0 if is_post else 1
            if proc.returncode != expected_rc:
                raise AssertionError(
                    f"{name}: expected returncode {expected_rc}, got {proc.returncode}"
                )

            if "ALL_PC_CONTROLLED=0 ALL_CANARY_HITS=0" not in proc.stdout:
                raise AssertionError(f"{name}: missing ALL_PC_CONTROLLED=0 ALL_CANARY_HITS=0 summary")
            if "PC_CONTROLLED=1" in proc.stdout:
                raise AssertionError(f"{name}: unexpected PC_CONTROLLED=1 detected!")

            expected_fail_tag = (
                "security_invariant_failures=0/6"
                if is_post
                else "security_invariant_failures=6/6"
            )
            if expected_fail_tag not in proc.stdout:
                raise AssertionError(f"{name}: expected {expected_fail_tag} in output")

            if not is_post:
                pc_only_proc = run_cmd([str(bin_out), "--pc-only"], env=env, check=True)
                if pc_only_proc.returncode != 0:
                    raise AssertionError(f"{name} --pc-only failed")

            total_runs += 7

        print(
            f"\n=== [LANE 09 ALL CHECKS PASSED: {len(configs)} configs, "
            f"{total_runs} forked pc_guard runs, PC_CONTROLLED=0, canary_hits=0] ===",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
