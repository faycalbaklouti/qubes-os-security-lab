#!/usr/bin/env python3
"""
Standalone, non-weaponized end-to-end PC-control proof runner for Lane 16
(Whonix & Kicksecure: Advisories 15, 34, 44, and 49-Whonix).

Supports two execution modes:
  1. Live-lab mode (when /srv/qubes-lab/repos/tirdad is present or --require-lab
     is passed): extracts clean trees from /srv/qubes-lab/repos/*, applies
     verified patches from /srv/qubes-lab/tracker/patches/*, runs Linux Kbuild +
     userspace ELF CFG checks, runs pc_guard.h + ASan/UBSan C tests, runs
     py_ast_boundary_check.py across upstream repos, and executes all pytest
     suites.
  2. Clean-clone standalone mode (when /srv/qubes-lab/repos is absent, e.g. from
     a standalone clone of qubes-os-security-lab): compiles test_pc_tirdad.c
     against tests/vendor_extracts/ (pc_guard.h + ASan/UBSan + elf_cfg_check.py
     --assert-zero-indirect-calls) and runs py_ast_boundary_check.py + all
     pytest suites standalone (rc=0).

All temporary build artifacts are isolated in /tmp/pc_lane16_run_* and
unconditionally removed on exit. Zero __pycache__, .pytest_cache, or ELF
binaries are ever written inside tests/. Compile concurrency is capped at -j2.
"""

import argparse
import os
import platform
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
VENDOR_DIR = TESTS_DIR / "vendor_extracts"
REPOS_DIR = Path("/srv/qubes-lab/repos")
PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches")


def find_python_files(root: Path) -> list[Path]:
    found = []
    for p in sorted(root.rglob("*")):
        if not p.is_file():
            continue
        if p.suffix == ".py":
            found.append(p)
            continue
        try:
            with p.open("rb") as fh:
                first = fh.readline(128)
            if first.startswith(b"#!") and b"python" in first:
                found.append(p)
        except OSError:
            pass
    return found


def run_step(title: str, cmd: list[str], env=None, cwd=None) -> str:
    print(f"\n=== [STEP] {title} ===", flush=True)
    print(f"$ {' '.join(cmd)}", flush=True)
    step_env = (env or os.environ).copy()
    step_env["PYTHONDONTWRITEBYTECODE"] = "1"
    proc = subprocess.run(
        cmd,
        env=step_env,
        cwd=cwd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    if proc.stdout:
        print(proc.stdout.rstrip(), flush=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Step '{title}' failed with exit code {proc.returncode}")
    return proc.stdout


def extract_git_archive(repo_dir: Path, ref: str, dest: Path):
    dest.mkdir(parents=True, exist_ok=True)
    p1 = subprocess.Popen(["git", "-C", str(repo_dir), "archive", ref], stdout=subprocess.PIPE)
    assert p1.stdout is not None
    subprocess.run(["tar", "-x", "-C", str(dest)], stdin=p1.stdout, check=True)
    if p1.wait() != 0:
        raise RuntimeError(f"git archive failed for {repo_dir}")


def assert_tests_dir_clean():
    forbidden = []
    for p in TESTS_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".ko"):
            forbidden.append(str(p))
    if forbidden:
        raise RuntimeError(f"Tests directory hygiene violation (unexpected artifacts): {forbidden}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 16 Whonix & Kicksecure PC-Control Proof Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches (fail if absent)",
    )
    ap.add_argument(
        "--vendor-only",
        action="store_true",
        help="Force clean-clone standalone mode using tests/vendor_extracts/",
    )
    args = ap.parse_args()

    os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
    sys.dont_write_bytecode = True

    lab_available = (REPOS_DIR / "tirdad").is_dir() and (PATCHES_DIR / "verified").is_dir()
    if args.require_lab and not lab_available:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab/repos/tirdad or /srv/qubes-lab/tracker/patches is absent.",
            file=sys.stderr,
        )
        return 1

    using_live_lab = lab_available and not args.vendor_only
    mode_label = "live-lab (/srv/qubes-lab/repos)" if using_live_lab else "clean-clone (tests/vendor_extracts)"

    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane16_run_"))
    try:
        print("Lane 16: Whonix & Kicksecure Cross-Boundary PC Control Proof Suite")
        print(f"Execution mode: {mode_label}")
        print(f"Host kernel: {platform.release()} ({platform.machine()})")
        print(f"Temp workspace: {tmpdir}")

        if using_live_lab:
            tirdad_pre = tmpdir / "tirdad_pre"
            tirdad_post = tmpdir / "tirdad_post"
            extract_git_archive(REPOS_DIR / "tirdad", "origin/HEAD", tirdad_pre)
            extract_git_archive(REPOS_DIR / "tirdad", "origin/HEAD", tirdad_post)
            run_step(
                "Apply verified tirdad.patch to temporary post-fix tree",
                [
                    "patch",
                    "-d",
                    str(tirdad_post),
                    "-p1",
                    "--batch",
                    "--forward",
                    "-i",
                    str(PATCHES_DIR / "verified/saturation/s8-whonix-kicksecure/tirdad.patch"),
                ],
            )
            tirdad_pre_c = tirdad_pre / "module/tirdad.c"
            tirdad_post_c = tirdad_post / "module/tirdad.c"
            sclockadj_c = REPOS_DIR / "sdwdate/usr/src/sdwdate/sclockadj.c"

            # 1. Real Linux Kbuild ELF CFG inspection (if /lib/modules/<rel>/build exists)
            kbuild_dir = Path(f"/lib/modules/{platform.release()}/build")
            if kbuild_dir.is_dir():
                kcc = shutil.which("x86_64-linux-gnu-gcc-13") or "gcc"
                run_step(
                    f"Kbuild pre-fix tirdad.o against {kbuild_dir} (-j2)",
                    ["make", "-j2", "-C", str(kbuild_dir), f"M={tirdad_pre / 'module'}", f"CC={kcc}", "modules"],
                )
                run_step(
                    "ELF CFG check on Kbuild pre-fix tirdad.o (--assert-zero-indirect-calls)",
                    [
                        sys.executable,
                        "-B",
                        str(COMMON_DIR / "elf_cfg_check.py"),
                        str(tirdad_pre / "module/tirdad.o"),
                        "--assert-zero-indirect-calls",
                    ],
                )
                run_step(
                    f"Kbuild post-fix tirdad.o against {kbuild_dir} (-j2)",
                    ["make", "-j2", "-C", str(kbuild_dir), f"M={tirdad_post / 'module'}", f"CC={kcc}", "modules"],
                )
                run_step(
                    "ELF CFG check on Kbuild post-fix tirdad.o (--assert-zero-indirect-calls)",
                    [
                        sys.executable,
                        "-B",
                        str(COMMON_DIR / "elf_cfg_check.py"),
                        str(tirdad_post / "module/tirdad.o"),
                        "--assert-zero-indirect-calls",
                    ],
                )
        else:
            tirdad_pre_c = VENDOR_DIR / "tirdad_pre.c"
            tirdad_post_c = VENDOR_DIR / "tirdad_post.c"
            sclockadj_c = VENDOR_DIR / "sclockadj.c"
            for req in (tirdad_pre_c, tirdad_post_c, sclockadj_c):
                if not req.is_file():
                    raise RuntimeError(f"Missing vendored C extract: {req}")

        # 2. Userspace C ELF CFG checks (tirdad pre/post/legacy + sdwdate sclockadj.c)
        kshim_inc = f"-I{TESTS_DIR / 'tirdad_kshim'}"
        u_pre_o = tmpdir / "tirdad_usr_pre.o"
        u_post_o = tmpdir / "tirdad_usr_post.o"
        u_leg_o = tmpdir / "tirdad_usr_post_legacy.o"
        sclock_o = tmpdir / "sclockadj.o"

        run_step(
            "Compile userspace pre-fix tirdad.o (-O2 -g -Wall -Wextra -Werror)",
            [
                "gcc",
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-Wno-unused-parameter",
                "-Wno-strict-prototypes",
                kshim_inc,
                "-c",
                str(tirdad_pre_c),
                "-o",
                str(u_pre_o),
            ],
        )
        run_step(
            "ELF CFG check on userspace pre-fix tirdad.o",
            [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(u_pre_o), "--assert-zero-indirect-calls"],
        )

        run_step(
            "Compile userspace post-fix tirdad.o (6.18+ API, strict -Wall -Wextra -Werror)",
            [
                "gcc",
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-DTIRDAD_HAS_SEQ_AND_TS_OFF=1",
                kshim_inc,
                "-c",
                str(tirdad_post_c),
                "-o",
                str(u_post_o),
            ],
        )
        run_step(
            "ELF CFG check on userspace post-fix tirdad.o (6.18+ API)",
            [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(u_post_o), "--assert-zero-indirect-calls"],
        )

        run_step(
            "Compile userspace post-fix legacy tirdad.o (<6.18.17 API, strict -Wall -Wextra -Werror)",
            [
                "gcc",
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-DTIRDAD_HAS_SEQ_AND_TS_OFF=0",
                kshim_inc,
                "-c",
                str(tirdad_post_c),
                "-o",
                str(u_leg_o),
            ],
        )
        run_step(
            "ELF CFG check on userspace post-fix legacy tirdad.o",
            [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(u_leg_o), "--assert-zero-indirect-calls"],
        )

        run_step(
            "Compile sdwdate sclockadj.o (-O2 -g -Wall -Wextra -Werror)",
            [
                "gcc",
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-c",
                str(sclockadj_c),
                "-o",
                str(sclock_o),
            ],
        )
        run_step(
            "ELF CFG check on sdwdate sclockadj.o",
            [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(sclock_o), "--assert-zero-indirect-calls"],
        )

        # 3. Build & execute ASan/UBSan + pc_guard.h harness test_pc_tirdad
        asan_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined"]
        pre_asan_o = tmpdir / "tirdad_pre_asan.o"
        post_asan_o = tmpdir / "tirdad_post_asan.o"
        leg_asan_o = tmpdir / "tirdad_leg_asan.o"
        bin_tirdad = tmpdir / "test_pc_tirdad"

        run_step(
            "Compile ASan/UBSan pre-fix tirdad object",
            [
                "gcc",
                *asan_flags,
                "-Wno-unused-parameter",
                "-Wno-strict-prototypes",
                kshim_inc,
                "-D_s_out=pre__s_out",
                "-Dget_isn_ts=pre_get_isn_ts",
                "-Dsecure_tcp_seq_and_ts_off_hooked=pre_secure_tcp_seq_and_ts_off_hooked",
                "-Dsecure_tcpv6_seq_and_ts_off_hooked=pre_secure_tcpv6_seq_and_ts_off_hooked",
                "-Dhook_init=pre_hook_init",
                "-Dhook_exit=pre_hook_exit",
                "-c",
                str(tirdad_pre_c),
                "-o",
                str(pre_asan_o),
            ],
        )
        run_step(
            "Compile ASan/UBSan post-fix tirdad object (6.18+ API)",
            [
                "gcc",
                *asan_flags,
                "-DTIRDAD_HAS_SEQ_AND_TS_OFF=1",
                kshim_inc,
                "-D_s_out=post__s_out",
                "-Dsecure_tcp_seq_and_ts_off_hooked=post_secure_tcp_seq_and_ts_off_hooked",
                "-Dsecure_tcpv6_seq_and_ts_off_hooked=post_secure_tcpv6_seq_and_ts_off_hooked",
                "-Dhook_init=post_hook_init",
                "-Dhook_exit=post_hook_exit",
                "-c",
                str(tirdad_post_c),
                "-o",
                str(post_asan_o),
            ],
        )
        run_step(
            "Compile ASan/UBSan post-fix legacy tirdad object",
            [
                "gcc",
                *asan_flags,
                "-DTIRDAD_HAS_SEQ_AND_TS_OFF=0",
                kshim_inc,
                "-D_s_out=post_leg__s_out",
                "-Dget_isn=post_leg_get_isn",
                "-Dsecure_tcp_seq_hooked=post_leg_secure_tcp_seq_hooked",
                "-Dsecure_tcpv6_seq_hooked=post_leg_secure_tcpv6_seq_hooked",
                "-Dhook_init=post_leg_hook_init",
                "-Dhook_exit=post_leg_hook_exit",
                "-c",
                str(tirdad_post_c),
                "-o",
                str(leg_asan_o),
            ],
        )
        run_step(
            "Link ASan/UBSan test_pc_tirdad with pc_guard.h",
            [
                "gcc",
                *asan_flags,
                kshim_inc,
                str(TESTS_DIR / "test_pc_tirdad.c"),
                str(pre_asan_o),
                str(post_asan_o),
                str(leg_asan_o),
                "-o",
                str(bin_tirdad),
            ],
        )
        run_step("Execute test_pc_tirdad (pc_guard.h + ASan/UBSan)", [str(bin_tirdad)])

        # 4. Static Python AST Boundary Audit
        if using_live_lab:
            py_targets = [
                REPOS_DIR / "onion-grater/usr/lib/onion-grater",
                REPOS_DIR / "onion-grater/usr/lib/onion-grater-merger",
                REPOS_DIR / "sdwdate/usr/bin/url_to_unixtime",
                REPOS_DIR / "sdwdate/usr/libexec/sdwdate/sdwdate",
                REPOS_DIR / "sdwdate/usr/lib/python3/dist-packages/sdwdate",
                REPOS_DIR / "sdwdate-gui/usr/bin/sdwdate-gui-server",
                REPOS_DIR / "sdwdate-gui/usr/bin/sdwdate-gui-client",
                REPOS_DIR / "sdwdate-gui/usr/libexec/sdwdate-gui/sdwdate-gui-config-read",
                REPOS_DIR / "sdwdate-gui/usr/lib/python3/dist-packages/sdwdate_gui",
                REPOS_DIR / "qubes-whonix/usr/lib/qubes-whonix/replace-ips",
                REPOS_DIR / "qubes-core-admin-addon-whonix/qubeswhonix",
                REPOS_DIR / "qubes-core-admin-addon-kicksecure/qubeskicksecure",
            ]
        else:
            py_targets = find_python_files(VENDOR_DIR / "pre") + find_python_files(VENDOR_DIR / "post")

        run_step(
            f"Run py_ast_boundary_check.py --assert-clean ({mode_label})",
            [
                sys.executable,
                "-B",
                str(COMMON_DIR / "py_ast_boundary_check.py"),
                "--assert-clean",
                *[str(p) for p in py_targets],
            ],
        )

        # 5. Execute Python pre-fix & post-fix verification suite
        pytest_env = os.environ.copy()
        pytest_env["PYTHONDONTWRITEBYTECODE"] = "1"
        pytest_env["PC_LANE16_MODE"] = "live-lab" if using_live_lab else "vendor"
        if args.require_lab:
            pytest_env["PC_LANE16_REQUIRE_LAB"] = "1"

        run_step(
            f"Execute pytest on test_pc_whonix_suite.py (-p no:cacheprovider, mode={pytest_env['PC_LANE16_MODE']})",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                str(TESTS_DIR / "test_pc_whonix_suite.py"),
            ],
            env=pytest_env,
            cwd=str(tmpdir),
        )

        assert_tests_dir_clean()
        print(
            f"\nLANE_16_ALL_PROOFS_PASSED ({mode_label}): PC_CONTROLLED=0 pre-fix & post-fix across Advisories 15, 34, 44, and 49-Whonix."
        )
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
