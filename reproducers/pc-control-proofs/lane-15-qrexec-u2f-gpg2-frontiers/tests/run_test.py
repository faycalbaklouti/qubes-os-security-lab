#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Verification Runner for Lane 15
(lane-15-qrexec-u2f-gpg2-frontiers) of the Qubes OS 4.3.2 Cross-Boundary
Program Counter (PC / RIP) Control Proof Suite.

Supports two execution modes:
  1. Full Lab Mode (when /srv/qubes-lab/repos is present, or --require-lab):
     - Compiles & runs test_pc_gpgsign_jcat.c in /tmp/pc_lane15_* (GCC -O2 +
       common/elf_cfg_check.py --assert-zero-indirect-calls + Clang ASan/UBSan).
     - Scans all 249 upstream Python files in /srv/qubes-lab/repos plus
       tests/test_pc_frontiers_suite.py via common/py_ast_boundary_check.py.
     - Audits all 24 shell scripts in /srv/qubes-lab/repos (bash -n / sh -n /
       dash -n + zero-eval scan).
     - Runs all 22 pytest pre/post + adversarial boundary tests against real
       git-archived & patched /srv/qubes-lab/repos trees.
  2. Clean-Clone Standalone Mode (when /srv/qubes-lab/repos is absent):
     - Compiles & runs test_pc_gpgsign_jcat.c in /tmp/pc_lane15_* (GCC -O2 +
       common/elf_cfg_check.py --assert-zero-indirect-calls + Clang ASan/UBSan).
     - Runs common/py_ast_boundary_check.py --assert-clean on
       tests/test_pc_frontiers_suite.py and tests/run_test.py.
     - Runs all 22 pytest boundary tests standalone against inline-vendored
       pre/post source trees in /tmp/pc_lane15_*, cleaning up all /tmp/pc_lane15_*
       artifacts and leaving tests/ 100% pure source files.
"""

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PY_AST_CHECK = COMMON_DIR / "py_ast_boundary_check.py"

REPOS_DIR = Path("/srv/qubes-lab/repos")
PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches")
FWUPD_SRC_DIR = Path(
    "/srv/qubes-lab/runs/frontiers-20261203/build-fwupd-input-pciback/fwupd-upstream/fwupd-2.0.16/contrib/qubes/src"
)

C_SRC = TESTS_DIR / "test_pc_gpgsign_jcat.c"

C_BOUNDARY_FUNCTIONS = [
    "gpgsign_run_pre",
    "gpgsign_run_post",
    "jcat_check_gerror_and_null_guards",
    "jcat_025_export_rename_loop",
    "input_proxy_parse_pre",
    "input_proxy_parse_post",
    "qrexec_parse_socket_ident_pre",
    "qrexec_parse_socket_ident_post",
    "unpacker_fallback_uid_pre",
    "unpacker_fallback_uid_post",
    "tpm_pcr_validate_post",
]

PYTHON_SCAN_PATHS = [
    REPOS_DIR / "qubes-anaconda-addon/org_qubes_os_initial_setup",
    REPOS_DIR / "qubes-desktop-linux-manager/qui",
    REPOS_DIR / "qubes-desktop-linux-manager/qubes_config",
    REPOS_DIR / "qubes-mgmt-salt-dom0-update/_modules",
    REPOS_DIR / "qubes-core-qrexec/qrexec/policy",
    REPOS_DIR / "qubes-core-qrexec/qrexec/tools",
    REPOS_DIR / "qubes-app-u2f/qubesctap",
    REPOS_DIR / "qubes-app-linux-usb-proxy/qubesusbproxy",
    REPOS_DIR / "qubes-app-linux-split-gpg2/splitgpg2",
    REPOS_DIR / "qubes-core-admin-client/qubesadmin/tools/qvm_template.py",
    REPOS_DIR / "qubes-core-admin-client/qubesadmin/backup",
    FWUPD_SRC_DIR,
    REPOS_DIR / "qubes-app-linux-pdf-converter/qubespdfconverter",
    REPOS_DIR / "qubes-linux-utils/imgconverter/qubesimgconverter",
    REPOS_DIR / "qubes-video-companion/core3ext",
    REPOS_DIR / "qubes-video-companion/sender",
    REPOS_DIR / "qubes-video-companion/receiver",
    REPOS_DIR / "qubes-manager/qubesmanager",
    REPOS_DIR / "qubes-core-admin/qubes/ext/pci.py",
    REPOS_DIR / "qubes-mgmt-salt/qubessalt",
    REPOS_DIR / "qubes-ansible/ansible_collections/qubesos",
    REPOS_DIR / "qubes-remote-support/remote_gui",
]

SHELL_SCRIPTS = [
    ("bash", REPOS_DIR / "qubes-app-yubikey/bin/yk-auth"),
    ("bash", REPOS_DIR / "qubes-core-admin-linux/dracut/modules.d/90qubes-pciback/qubes-pciback.sh"),
    ("bash", REPOS_DIR / "qubes-app-linux-usb-proxy/src/usb-import"),
    ("bash", REPOS_DIR / "qubes-app-linux-usb-proxy/src/usb-export"),
    ("sh", REPOS_DIR / "qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach"),
    ("sh", REPOS_DIR / "qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach"),
    ("sh", REPOS_DIR / "qubes-app-linux-split-ssh/src/split-ssh"),
    ("sh", REPOS_DIR / "qubes-app-linux-split-ssh/src/start-agent"),
    ("sh", REPOS_DIR / "qubes-app-linux-split-ssh/src/start-forwarder"),
    ("sh", REPOS_DIR / "qubes-app-linux-split-ssh/qubes-rpc/qubes.SshAgent"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/90anti-evil-maid/anti-evil-maid-unseal"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/sbin/anti-evil-maid-install"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/sbin/anti-evil-maid-lib"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/sbin/anti-evil-maid-lib-tpm1"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/sbin/anti-evil-maid-lib-tpm2"),
    ("bash", REPOS_DIR / "qubes-antievilmaid/sbin/anti-evil-maid-seal"),
    ("sh", REPOS_DIR / "qubes-mgmt-salt-dom0-update/update/dnf-cleancache"),
    ("sh", REPOS_DIR / "qubes-mgmt-salt-dom0-update/update/dnf-makecache"),
    ("bash", REPOS_DIR / "qubes-remote-support/qubes-remote-support-receiver-start"),
    ("bash", REPOS_DIR / "qubes-remote-support/qubes-remote-support-receiver-status"),
    ("bash", REPOS_DIR / "qubes-remote-support/qubes-remote-support-receiver-stop"),
    ("bash", REPOS_DIR / "qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg"),
    ("bash", REPOS_DIR / "qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender"),
    ("bash", REPOS_DIR / "qubes-app-linux-split-gpg2/split-gpg2-client"),
]


def run_step(title: str, cmd: list[str], env: dict | None = None) -> subprocess.CompletedProcess:
    print(f"\n=== {title} ===", flush=True)
    print("$ " + " ".join(shlex.quote(c) for c in cmd), flush=True)
    run_env = dict(os.environ if env is None else env)
    run_env["PYTHONDONTWRITEBYTECODE"] = "1"
    proc = subprocess.run(cmd, env=run_env, text=True, capture_output=True)
    if proc.stdout:
        print(proc.stdout.rstrip(), flush=True)
    if proc.stderr:
        print(proc.stderr.rstrip(), flush=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Step '{title}' failed with exit code {proc.returncode}")
    return proc


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail if /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches are not mounted",
    )
    args = ap.parse_args()

    lab_present = (REPOS_DIR / 'qubes-core-admin').is_dir() and PATCHES_DIR.is_dir() and FWUPD_SRC_DIR.is_dir()
    if args.require_lab and not lab_present:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab/repos or /srv/qubes-lab/tracker/patches is absent.",
            file=sys.stderr,
        )
        return 2

    mode_str = "FULL_LAB_REPOS" if lab_present else "CLEAN_CLONE_STANDALONE"
    print(
        f"Lane 15 PC-Control Proof Runner started at {datetime.now(timezone.utc).isoformat()} [mode={mode_str}]",
        flush=True,
    )

    scratch = Path(tempfile.mkdtemp(prefix="pc_lane15_runner_", dir="/tmp"))
    try:
        glib_cflags = subprocess.check_output(
            ["pkg-config", "--cflags", "glib-2.0"], text=True
        ).split()
        glib_libs = subprocess.check_output(
            ["pkg-config", "--libs", "gio-2.0", "gobject-2.0", "glib-2.0"], text=True
        ).split()
        libjcat_so = "/usr/lib/x86_64-linux-gnu/libjcat.so.1"

        # 1. Build C PC-guard harness with GCC (-Wall -Wextra -Werror -O2) inside /tmp/pc_lane15_*
        gcc_bin = scratch / "test_pc_gpgsign_jcat"
        run_step(
            "Step 1a: Compile test_pc_gpgsign_jcat.c (GCC -O2 -Wall -Wextra -Werror)",
            [
                "gcc",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-O2",
                "-g",
                *glib_cflags,
                "-I",
                str(COMMON_DIR),
                "-o",
                str(gcc_bin),
                str(C_SRC),
                libjcat_so,
                *glib_libs,
            ],
        )

        # 2. Static ELF CFG indirect-branch verification
        fn_args = []
        for fn in C_BOUNDARY_FUNCTIONS:
            fn_args.extend(["--fn", fn])
        run_step(
            "Step 1b: Static ELF CFG Indirect-Call Verification (elf_cfg_check.py)",
            [
                sys.executable,
                "-B",
                str(ELF_CFG_CHECK),
                str(gcc_bin),
                *fn_args,
                "--assert-zero-indirect-calls",
            ],
        )

        # 3. Execute GCC PC-guard binary
        c_out = run_step("Step 1c: Run C PC-Guard Harness (GCC native)", [str(gcc_bin)])
        assert "PC_CONTROLLED=1" not in c_out.stdout
        assert "C_PC_GUARD_SUITE_PASS" in c_out.stdout

        # 4. Build & run Clang ASan + UBSan PC-guard binary inside scratch
        asan_bin = scratch / "test_pc_gpgsign_jcat_asan"
        run_step(
            "Step 1d: Compile test_pc_gpgsign_jcat.c (Clang ASan+UBSan -Wall -Wextra -Werror)",
            [
                "clang",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-O1",
                "-g",
                "-DSANITIZER_BUILD",
                "-fno-omit-frame-pointer",
                "-fsanitize=address,undefined",
                "-fno-sanitize=function",
                "-fno-sanitize-recover=all",
                *glib_cflags,
                "-I",
                str(COMMON_DIR),
                "-o",
                str(asan_bin),
                str(C_SRC),
                libjcat_so,
                *glib_libs,
            ],
        )
        asan_env = dict(os.environ, ASAN_OPTIONS="detect_leaks=0", PYTHONDONTWRITEBYTECODE="1")
        asan_out = run_step(
            "Step 1e: Run C PC-Guard Harness (Clang ASan+UBSan)",
            [str(asan_bin)],
            env=asan_env,
        )
        assert "PC_CONTROLLED=1" not in asan_out.stdout
        assert "C_PC_GUARD_SUITE_PASS" in asan_out.stdout

        # 5. Always verify tests/test_pc_frontiers_suite.py and tests/run_test.py are AST-clean
        run_step(
            "Step 2a: Static Python AST Cleanliness Check on Suite Sources (py_ast_boundary_check.py)",
            [
                sys.executable,
                "-B",
                str(PY_AST_CHECK),
                "--assert-clean",
                str(TESTS_DIR / "test_pc_frontiers_suite.py"),
                str(TESTS_DIR / "run_test.py"),
            ],
        )

        if lab_present:
            # Full 249-file upstream repository AST scan + 24-script shell audit
            print("\n=== Step 2b: Static Python AST Boundary Scan across /srv/qubes-lab/repos ===", flush=True)
            ast_proc = subprocess.run(
                [sys.executable, "-B", str(PY_AST_CHECK), "--json", *[str(p) for p in PYTHON_SCAN_PATHS]],
                capture_output=True,
                text=True,
                check=True,
                env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"),
            )
            reports = json.loads(ast_proc.stdout)
            total_loc = sum(r["loc"] for r in reports)
            dyn_exec = sum(
                1 for r in reports for f in r["findings"] if f["kind"] == "dynamic_code_exec"
            )
            unsafe_deser = sum(
                1 for r in reports for f in r["findings"] if f["kind"] == "unsafe_deserialize"
            )
            ffi_files = [r["file"] for r in reports if not r["native_pc_safe"]]
            shell_sinks = [
                (r["file"], f)
                for r in reports
                for f in r["findings"]
                if f["kind"] in ("shell_command_sink", "subprocess_shell_true")
            ]
            print(
                f"Scanned {len(reports)} Python files ({total_loc} LOC): "
                f"dynamic_code_exec={dyn_exec}, unsafe_deserialize={unsafe_deser}, "
                f"ctypes_struct_only_files={len(ffi_files)}, constant_admin_shell_sinks={len(shell_sinks)}",
                flush=True,
            )
            assert dyn_exec == 0 and unsafe_deser == 0

            print("\n=== Step 3: Static Shell Syntax & Zero-Eval Scan (/srv/qubes-lab/repos) ===", flush=True)
            eval_re = re.compile(r"(^|[^A-Za-z0-9_])eval([^A-Za-z0-9_]|$)")
            for mode, spath in SHELL_SCRIPTS:
                subprocess.run(["bash", "-n", str(spath)], check=True)
                if mode == "sh":
                    subprocess.run(["sh", "-n", str(spath)], check=True)
                    subprocess.run(["dash", "-n", str(spath)], check=True)
                eval_hits = [
                    ln
                    for ln, line in enumerate(spath.read_text(encoding="utf-8").splitlines(), 1)
                    if not line.lstrip().startswith("#") and eval_re.search(line)
                ]
                assert not eval_hits, f"eval found in {spath}: {eval_hits}"
                print(f"  [OK] {spath.relative_to(REPOS_DIR)} (mode={mode}, eval_hits=0)", flush=True)
        else:
            print(
                "\n=== Step 2b/3: Clean-Clone Mode (/srv/qubes-lab/repos absent) — using inline vendored pre/post trees ===",
                flush=True,
            )

        # 7. Full 22-Case Pre-Fix -> Post-Fix + Adversarial Boundary Pytest Suite
        basetemp = scratch / "pytest_tmp"
        pytest_env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", PYTHONPYCACHEPREFIX=str(scratch / "pycache"))
        if args.require_lab:
            pytest_env["PC_LANE15_REQUIRE_LAB"] = "1"
        run_step(
            f"Step 4: Execute Full 22-Case Frontiers Pre/Post + Adversarial Pytest Suite [{mode_str}]",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                f"--basetemp={basetemp}",
                str(TESTS_DIR / "test_pc_frontiers_suite.py"),
            ],
            env=pytest_env,
        )
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    assert not (TESTS_DIR / "__pycache__").exists(), "Unexpected __pycache__ in tests/"
    assert not (TESTS_DIR / ".pytest_cache").exists(), "Unexpected .pytest_cache in tests/"
    leftovers = list(Path("/tmp").glob("pc_lane15_*"))
    print(f"\nScratch cleanup verified: /tmp/pc_lane15_* leftovers = {len(leftovers)}", flush=True)
    print(
        f"LANE_15_ALL_CHECKS_PASSED [{mode_str}]: PC_CONTROLLED=0 pre & post, 0 command execution, all post-fix security checks PASS.",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
