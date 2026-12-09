#!/usr/bin/env python3
"""
Standalone & Live-Lab End-to-End PC-Control Proof Runner for Lane 17d
(lane-17-obscure-m9-m10-m11-env-delegates-fs: M9 Environment Smuggling,
M10 Hidden Interpreter/Parser/Option-Injection/Delegate Sinks, M11 Symlink/
Hardlink/FIFO/proc-self-mem Startup-File Overwrites).

Supports two execution modes:
  1. Live-lab mode (--require-lab, or default when /srv/qubes-lab/repos and
     /srv/qubes-lab/tracker/patches/verified are accessible): extracts clean
     origin/HEAD trees from /srv/qubes-lab/repos/* into /tmp/pc_lane17d_run_*,
     applies verified patches from /srv/qubes-lab/tracker/patches/verified/*,
     compiles C objects/harnesses (-j2 max, -Wall -Wextra -Werror +
     -fsanitize=address,undefined), runs elf_cfg_check.py, runs
     py_ast_boundary_check.py --assert-clean, and runs pytest.
  2. Clean-clone standalone mode (under `sudo -n unshare -m` with tmpfs over
     /srv/qubes-lab, or with --vendor-only): uses tests/vendor_extracts/ with
     zero dependency on /srv/qubes-lab.

All temporary files and build outputs live strictly in /tmp/pc_lane17d_run_*
and are unconditionally cleaned on exit. Zero ELF, .o, .so, __pycache__, or
.pytest_cache artifacts are ever written inside tests/.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
import platform
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
SUITE_COMMON_DIR = LANE_DIR.parent / "common"
VENDOR_DIR = TESTS_DIR / "vendor_extracts"
REPOS_DIR = Path("/srv/qubes-lab/repos")
VERIFIED_PATCHES_DIR = Path("/srv/qubes-lab/tracker/patches/verified")


def resolve_common_dir() -> Path:
    return SUITE_COMMON_DIR


def run_step(title: str, cmd: list[str], env=None, cwd=None) -> str:
    print(f"\n=== [STEP] {title} ===", flush=True)
    print(f"$ {' '.join(cmd)}", flush=True)
    step_env = (env or os.environ).copy()
    step_env["PYTHONDONTWRITEBYTECODE"] = "1"
    step_env.setdefault("ASAN_OPTIONS", "detect_leaks=0:halt_on_error=1:exitcode=86")
    step_env.setdefault("UBSAN_OPTIONS", "halt_on_error=1:exitcode=87")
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


def extract_git_archive(repo_dir: Path, ref: str, dest: Path) -> None:
    dest.mkdir(parents=True, exist_ok=True)
    archive_tar = dest.parent / f"{dest.name}.tar"
    subprocess.run(
        ["git", "-C", str(repo_dir), "archive", "--format=tar", "-o", str(archive_tar), ref],
        check=True,
    )
    subprocess.run(["tar", "-xf", str(archive_tar), "-C", str(dest)], check=True)
    archive_tar.unlink(missing_ok=True)


def apply_patch(tree_dir: Path, patch_file: Path) -> None:
    subprocess.run(
        ["patch", "-d", str(tree_dir), "-p1", "--batch", "--forward", "-i", str(patch_file)],
        check=True,
        stdout=subprocess.DEVNULL,
    )


def build_live_bundle(tmpdir: Path) -> Path:
    """Assemble fresh pre/post source bundle from /srv/qubes-lab/repos + verified patches."""
    print("\n=== [STEP] Assemble live-lab bundle from /srv/qubes-lab/repos (origin/HEAD + verified patches) ===", flush=True)
    raw = tmpdir / "raw_trees"
    bundle = tmpdir / "live_bundle"
    for sub in (
        "c_src/qrexec_lib",
        "c_src/libqrexec",
        "c_src/split_gpg_pre",
        "c_src/split_gpg_post",
        "c_src/qfile_unpacker",
        "py_pkgs",
        "scripts",
    ):
        (bundle / sub).mkdir(parents=True, exist_ok=True)

    # 1. qubes-linux-utils
    lu = raw / "linux-utils"
    extract_git_archive(REPOS_DIR / "qubes-linux-utils", "origin/HEAD", lu)
    (bundle / "py_pkgs/pre_imgconv/qubesimgconverter").mkdir(parents=True, exist_ok=True)
    shutil.copy2(lu / "imgconverter/qubesimgconverter/__init__.py", bundle / "py_pkgs/pre_imgconv/qubesimgconverter/__init__.py")
    apply_patch(lu, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-linux-utils-main.patch")
    apply_patch(lu, VERIFIED_PATCHES_DIR / "post-saturation/p5-ipc-userspace/qubes-linux-utils-main.patch")
    apply_patch(lu, VERIFIED_PATCHES_DIR / "frontiers/qubes-linux-utils-imgconverter-main.patch")
    for f in (
        "pure.h",
        "libqubes-rpc-filecopy.h",
        "ioall.h",
        "ioall.c",
        "crc32.h",
        "crc32.c",
        "copy-file.c",
        "qube-name.c",
        "parse-integer.c",
        "unicode-allowlist-table.c",
        "unicode.c",
        "unpack.c",
    ):
        shutil.copy2(lu / "qrexec-lib" / f, bundle / "c_src/qrexec_lib" / f)
    (bundle / "py_pkgs/qubesimgconverter").mkdir(parents=True, exist_ok=True)
    shutil.copy2(lu / "imgconverter/qubesimgconverter/__init__.py", bundle / "py_pkgs/qubesimgconverter/__init__.py")

    # 2. qubes-core-qrexec
    qr = raw / "qrexec"
    extract_git_archive(REPOS_DIR / "qubes-core-qrexec", "origin/HEAD", qr)
    apply_patch(qr, VERIFIED_PATCHES_DIR / "userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch")
    apply_patch(qr, VERIFIED_PATCHES_DIR / "core-python/h02-qubes-core-qrexec-policy-main.patch")
    apply_patch(qr, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch")
    apply_patch(qr, VERIFIED_PATCHES_DIR / "post-saturation/p5-ipc-userspace/qubes-core-qrexec-main.patch")
    for f in ("qrexec.h", "libqrexec-utils.h", "private.h", "exec.c", "buffer.c", "log.c", "toml.c"):
        shutil.copy2(qr / "libqrexec" / f, bundle / "c_src/libqrexec" / f)
    shutil.copy2(qr / "fuzz/libvchan.h", bundle / "c_src/libqrexec/libvchan.h")
    (bundle / "py_pkgs/qrexec/policy").mkdir(parents=True, exist_ok=True)
    for f in ("__init__.py", "exc.py", "utils.py"):
        shutil.copy2(qr / "qrexec" / f, bundle / "py_pkgs/qrexec" / f)
    for f in ("__init__.py", "parser.py", "utils.py"):
        shutil.copy2(qr / "qrexec/policy" / f, bundle / "py_pkgs/qrexec/policy" / f)

    # 3. qubes-core-agent-linux & qubes-core-admin-linux
    ag = raw / "agent-linux"
    extract_git_archive(REPOS_DIR / "qubes-core-agent-linux", "origin/HEAD", ag)
    apply_patch(ag, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch")
    shutil.copy2(ag / "qubes-rpc/qfile-unpacker.c", bundle / "c_src/qfile_unpacker/qfile-unpacker-post.c")
    shutil.copy2(ag / "qubes-rpc/qubes.GetImageRGBA", bundle / "scripts/qubes.GetImageRGBA")

    adl = raw / "admin-linux"
    extract_git_archive(REPOS_DIR / "qubes-core-admin-linux", "origin/HEAD", adl)
    shutil.copy2(adl / "dom0-updates/qfile-dom0-unpacker.c", bundle / "c_src/qfile_unpacker/qfile-dom0-unpacker.c")

    # 4. qubes-app-linux-split-gpg
    sg = raw / "split-gpg"
    extract_git_archive(REPOS_DIR / "qubes-app-linux-split-gpg", "origin/HEAD", sg)
    for f in ("gpg-common.h", "gpg-common.c", "gpg-list-options.c", "multiplex.h"):
        shutil.copy2(sg / "src" / f, bundle / "c_src/split_gpg_pre" / f)
    apply_patch(sg, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch")
    for f in ("gpg-common.h", "gpg-common.c", "gpg-list-options.c", "multiplex.h"):
        shutil.copy2(sg / "src" / f, bundle / "c_src/split_gpg_post" / f)

    # 5. qubes-app-yubikey
    yk = raw / "yubikey"
    extract_git_archive(REPOS_DIR / "qubes-app-yubikey", "origin/HEAD", yk)
    shutil.copy2(yk / "bin/yk-auth", bundle / "scripts/yk-auth-pre")
    apply_patch(yk, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-app-yubikey-main.patch")
    shutil.copy2(yk / "bin/yk-auth", bundle / "scripts/yk-auth-post")

    # 6. onion-grater
    og = raw / "onion-grater"
    extract_git_archive(REPOS_DIR / "onion-grater", "origin/HEAD", og)
    apply_patch(og, VERIFIED_PATCHES_DIR / "frontiers/onion-grater-main.patch")
    shutil.copy2(og / "usr/lib/onion-grater", bundle / "scripts/onion-grater-post.py")
    shutil.copy2(og / "usr/lib/onion-grater-merger", bundle / "scripts/onion-grater-merger-post.py")

    # 7. qubes-app-linux-img-converter
    ic = raw / "img-converter"
    extract_git_archive(REPOS_DIR / "qubes-app-linux-img-converter", "origin/HEAD", ic)
    shutil.copy2(ic / "qvm-convert-img", bundle / "scripts/qvm-convert-img-pre")
    apply_patch(ic, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-img-converter-main.patch")
    shutil.copy2(ic / "qvm-convert-img", bundle / "scripts/qvm-convert-img-post")
    shutil.copy2(ic / "qimg-convert-client", bundle / "scripts/qimg-convert-client.py")

    # 8. qubes-mgmt-salt
    ms = raw / "mgmt-salt"
    extract_git_archive(REPOS_DIR / "qubes-mgmt-salt", "origin/HEAD", ms)
    shutil.copy2(ms / "ssh-wrapper", bundle / "scripts/ssh-wrapper-pre.py")
    apply_patch(ms, VERIFIED_PATCHES_DIR / "saturation/s5-admin-salt-ansible-aem/qubes-mgmt-salt.patch")
    shutil.copy2(ms / "ssh-wrapper", bundle / "scripts/ssh-wrapper-post.py")
    (bundle / "py_pkgs/qubessalt").mkdir(parents=True, exist_ok=True)
    shutil.copy2(ms / "qubessalt/__init__.py", bundle / "py_pkgs/qubessalt/__init__.py")

    # 9. qubes-app-linux-split-gpg2
    sg2 = raw / "split-gpg2"
    extract_git_archive(REPOS_DIR / "qubes-app-linux-split-gpg2", "origin/HEAD", sg2)
    apply_patch(sg2, VERIFIED_PATCHES_DIR / "saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch")
    apply_patch(sg2, VERIFIED_PATCHES_DIR / "post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch")
    (bundle / "py_pkgs/splitgpg2").mkdir(parents=True, exist_ok=True)
    shutil.copy2(sg2 / "splitgpg2/__init__.py", bundle / "py_pkgs/splitgpg2/__init__.py")
    shutil.copy2(sg2 / "splitgpg2/stdiostream.py", bundle / "py_pkgs/splitgpg2/stdiostream.py")

    # 10. qubes-core-admin-client
    ac = raw / "admin-client"
    extract_git_archive(REPOS_DIR / "qubes-core-admin-client", "origin/HEAD", ac)
    apply_patch(ac, VERIFIED_PATCHES_DIR / "core-python/h08-01-qubes-core-admin-client-qvm-template-main.patch")
    apply_patch(ac, VERIFIED_PATCHES_DIR / "saturation/s5-admin-salt-ansible-aem/qubes-core-admin-client-s5b-main.patch")
    for d in ("events", "utils", "vm", "backup", "tools"):
        (bundle / "py_pkgs/qubesadmin" / d).mkdir(parents=True, exist_ok=True)
    for f in (
        "__init__.py",
        "app.py",
        "base.py",
        "config.py",
        "device_protocol.py",
        "devices.py",
        "exc.py",
        "features.py",
        "firewall.py",
        "label.py",
        "log.py",
        "spinner.py",
        "storage.py",
        "tags.py",
    ):
        shutil.copy2(ac / "qubesadmin" / f, bundle / "py_pkgs/qubesadmin" / f)
    for f in ("__init__.py", "utils.py"):
        shutil.copy2(ac / "qubesadmin/events" / f, bundle / "py_pkgs/qubesadmin/events" / f)
    shutil.copy2(ac / "qubesadmin/utils/__init__.py", bundle / "py_pkgs/qubesadmin/utils/__init__.py")
    shutil.copy2(ac / "qubesadmin/vm/__init__.py", bundle / "py_pkgs/qubesadmin/vm/__init__.py")
    for f in ("__init__.py", "core3.py"):
        shutil.copy2(ac / "qubesadmin/backup" / f, bundle / "py_pkgs/qubesadmin/backup" / f)
    for f in ("__init__.py", "qvm_kill.py", "qvm_remove.py", "qvm_shutdown.py", "qvm_template.py"):
        shutil.copy2(ac / "qubesadmin/tools" / f, bundle / "py_pkgs/qubesadmin/tools" / f)
    shutil.copy2(ac / "scripts/qvm-console", bundle / "scripts/qvm-console-post")

    # 11. qubes-manager
    qm = raw / "manager"
    extract_git_archive(REPOS_DIR / "qubes-manager", "origin/HEAD", qm)
    apply_patch(qm, VERIFIED_PATCHES_DIR / "frontiers/qubes-manager-main.patch")
    (bundle / "py_pkgs/qubesmanager").mkdir(parents=True, exist_ok=True)
    (bundle / "py_pkgs/qubesmanager/__init__.py").write_text("", encoding="utf-8")
    shutil.copy2(qm / "qubesmanager/utils.py", bundle / "py_pkgs/qubesmanager/utils.py")

    # 12. qubes-desktop-linux-common
    dc = raw / "desktop-common"
    extract_git_archive(REPOS_DIR / "qubes-desktop-linux-common", "origin/HEAD", dc)
    (bundle / "py_pkgs/pre_appmenus/qubesappmenus").mkdir(parents=True, exist_ok=True)
    shutil.copy2(dc / "qubesappmenus/__init__.py", bundle / "py_pkgs/pre_appmenus/qubesappmenus/__init__.py")
    apply_patch(dc, VERIFIED_PATCHES_DIR / "core-python/11324-qubes-desktop-linux-common-appicons-main.patch")
    (bundle / "py_pkgs/qubesappmenus").mkdir(parents=True, exist_ok=True)
    shutil.copy2(dc / "qubesappmenus/__init__.py", bundle / "py_pkgs/qubesappmenus/__init__.py")

    # 13. qubes-whonix
    qw = raw / "whonix"
    extract_git_archive(REPOS_DIR / "qubes-whonix", "origin/HEAD", qw)
    shutil.copy2(qw / "usr/lib/qubes-whonix/replace-ips", bundle / "scripts/replace-ips-pre.py")
    apply_patch(qw, VERIFIED_PATCHES_DIR / "frontiers/qubes-whonix-main.patch")
    apply_patch(qw, VERIFIED_PATCHES_DIR / "saturation/s8-whonix-kicksecure/qubes-whonix.patch")
    shutil.copy2(qw / "usr/lib/qubes-whonix/replace-ips", bundle / "scripts/replace-ips-post.py")
    shutil.copy2(qw / "usr/bin/qubes-remote-support-provider", bundle / "scripts/qubes-remote-support-provider-post")

    # 14. qubes-core-admin & qubes-desktop-linux-manager extracts
    ca = raw / "core-admin"
    extract_git_archive(REPOS_DIR / "qubes-core-admin", "origin/HEAD", ca)
    (bundle / "py_pkgs/qubes_core_extract").mkdir(parents=True, exist_ok=True)
    shutil.copytree(ca / "templates", bundle / "py_pkgs/qubes_core_extract/templates", dirs_exist_ok=True)
    shutil.copy2(ca / "qubes/vm/__init__.py", bundle / "py_pkgs/qubes_core_extract/vm_init.py")
    shutil.copy2(ca / "qubes/firewall.py", bundle / "py_pkgs/qubes_core_extract/firewall.py")

    qui = raw / "qui"
    extract_git_archive(REPOS_DIR / "qubes-desktop-linux-manager", "origin/HEAD", qui)
    apply_patch(qui, VERIFIED_PATCHES_DIR / "saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch")
    (bundle / "py_pkgs/qui_extract").mkdir(parents=True, exist_ok=True)
    shutil.copy2(qui / "qui/decorators.py", bundle / "py_pkgs/qui_extract/decorators.py")
    shutil.copy2(qui / "qui/devices/device_widget.py", bundle / "py_pkgs/qui_extract/device_widget.py")

    print("Live-lab bundle assembled cleanly (16 upstream repos + verified patches).", flush=True)
    return bundle


def compile_parallel_j2(jobs: list[tuple[str, list[str]]]) -> None:
    """Compile C translation units with max concurrency capped strictly at -j2."""
    with ThreadPoolExecutor(max_workers=2) as pool:
        futs = [pool.submit(subprocess.run, cmd, check=True, capture_output=True, text=True) for _, cmd in jobs]
        for (label, cmd), fut in zip(jobs, futs):
            res = fut.result()
            print(f"  [CC -j2] {label}: ok ({' '.join(cmd[:4])} ...)", flush=True)
            if res.stdout:
                print(res.stdout.rstrip(), flush=True)


def assert_tests_dir_clean() -> None:
    forbidden = []
    for p in TESTS_DIR.rglob("*"):
        if p.name in ("__pycache__", ".pytest_cache") or p.suffix in (".pyc", ".pyo", ".o", ".so", ".ko"):
            forbidden.append(str(p))
        elif p.is_file() and p.suffix == "" and p.parent == TESTS_DIR:
            with p.open("rb") as fh:
                if fh.read(4) == b"\x7fELF":
                    forbidden.append(str(p))
    if forbidden:
        raise RuntimeError(f"Tests directory hygiene violation: {forbidden}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 17d Obscure M9/M10/M11 PC-Control Proof Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches/verified",
    )
    ap.add_argument(
        "--vendor-only",
        action="store_true",
        help="Force clean-clone standalone mode using tests/vendor_extracts/",
    )
    args = ap.parse_args()

    os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
    sys.dont_write_bytecode = True

    lab_available = (REPOS_DIR / "qubes-core-qrexec").is_dir() and VERIFIED_PATCHES_DIR.is_dir()
    if args.require_lab and not lab_available:
        print(
            "ERROR: --require-lab specified, but /srv/qubes-lab/repos or /srv/qubes-lab/tracker/patches/verified is absent.",
            file=sys.stderr,
        )
        return 1

    using_live_lab = lab_available and not args.vendor_only
    mode_label = "live-lab (/srv/qubes-lab/repos)" if using_live_lab else "clean-clone (tests/vendor_extracts)"
    common_dir = resolve_common_dir()

    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane17d_run_"))
    try:
        print("Lane 17d: Obscure M9/M10/M11 Cross-Boundary PC Control Proof Suite")
        print(f"Execution mode: {mode_label}")
        print(f"Host kernel: {platform.release()} ({platform.machine()})")
        print(f"Temp workspace: {tmpdir}")

        bundle_dir = build_live_bundle(tmpdir) if using_live_lab else VENDOR_DIR
        build_dir = tmpdir / "c_build"
        build_dir.mkdir(parents=True, exist_ok=True)

        # 1. Compile clean non-instrumented .o files (-j2 max) for ELF CFG indirect-call checks
        print("\n=== [STEP] Compile C objects (-j2 max, -O2 -g -Wall -Wextra -Werror) & run elf_cfg_check.py ===", flush=True)
        base_cflags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
        cfg_jobs: list[tuple[str, list[str]]] = []
        for f in ("ioall", "crc32", "qube-name", "parse-integer", "unicode", "unpack"):
            cfg_jobs.append(
                (
                    f"cfg_qlib_{f}.o",
                    [
                        "gcc",
                        *base_cflags,
                        "-DQUBES_PURE_IMPLEMENTATION",
                        f"-I{bundle_dir / 'c_src/qrexec_lib'}",
                        "-c",
                        str(bundle_dir / f"c_src/qrexec_lib/{f}.c"),
                        "-o",
                        str(build_dir / f"cfg_qlib_{f}.o"),
                    ],
                )
            )
        for f in ("exec", "log"):
            cfg_jobs.append(
                (
                    f"cfg_libq_{f}.o",
                    [
                        "gcc",
                        *base_cflags,
                        "-D_GNU_SOURCE=1",
                        f"-I{bundle_dir / 'c_src/libqrexec'}",
                        "-c",
                        str(bundle_dir / f"c_src/libqrexec/{f}.c"),
                        "-o",
                        str(build_dir / f"cfg_libq_{f}.o"),
                    ],
                )
            )
        for tag, sub in (("pre", "split_gpg_pre"), ("post", "split_gpg_post")):
            for f in ("gpg-common", "gpg-list-options"):
                cfg_jobs.append(
                    (
                        f"cfg_gpg_{tag}_{f}.o",
                        [
                            "gcc",
                            *base_cflags,
                            f"-I{bundle_dir / 'c_src' / sub}",
                            "-c",
                            str(bundle_dir / f"c_src/{sub}/{f}.c"),
                            "-o",
                            str(build_dir / f"cfg_gpg_{tag}_{f}.o"),
                        ],
                    )
                )
        compile_parallel_j2(cfg_jobs)

        elf_cfg_py = str(common_dir / "elf_cfg_check.py")
        for obj_name in (
            "cfg_qlib_ioall.o",
            "cfg_qlib_crc32.o",
            "cfg_qlib_qube-name.o",
            "cfg_qlib_parse-integer.o",
            "cfg_qlib_unicode.o",
            "cfg_qlib_unpack.o",
            "cfg_libq_log.o",
            "cfg_gpg_pre_gpg-common.o",
            "cfg_gpg_pre_gpg-list-options.o",
            "cfg_gpg_post_gpg-common.o",
            "cfg_gpg_post_gpg-list-options.o",
        ):
            run_step(
                f"ELF CFG zero-indirect-call check on {obj_name}",
                [sys.executable, "-B", elf_cfg_py, str(build_dir / obj_name), "--assert-zero-indirect-calls"],
            )
        run_step(
            "ELF CFG zero-indirect-call check on libqrexec exec_qubes_rpc2 & parse_qubes_rpc_command",
            [
                sys.executable,
                "-B",
                elf_cfg_py,
                str(build_dir / "cfg_libq_exec.o"),
                "--fn",
                "exec_qubes_rpc2",
                "--fn",
                "parse_qubes_rpc_command",
                "--assert-zero-indirect-calls",
            ],
        )

        # 2. Build AT_SECURE helper binaries + ASan/UBSan + pc_guard.h native verifier (-j2 max)
        print("\n=== [STEP] Build AT_SECURE helpers & ASan/UBSan + pc_guard.h native verifier (-j2 max) ===", flush=True)
        asan_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined"]
        helper_src = str(TESTS_DIR / "at_secure_helpers.c")
        preload_so = build_dir / "libbenign_preload.so"
        probe_bin = build_dir / "at_secure_probe"
        driver_bin = build_dir / "at_secure_driver"
        inspector_bin = build_dir / "rpc_env_inspector"

        asan_jobs: list[tuple[str, list[str]]] = [
            ("libbenign_preload.so", ["gcc", *base_cflags, "-fPIC", "-shared", "-DBUILD_BENIGN_PRELOAD_SO", helper_src, "-o", str(preload_so)]),
            ("at_secure_probe", ["gcc", *base_cflags, "-DBUILD_AT_SECURE_PROBE", helper_src, "-o", str(probe_bin)]),
            ("at_secure_driver", ["gcc", *base_cflags, "-DBUILD_AT_SECURE_SETUID_DRIVER", helper_src, "-o", str(driver_bin)]),
            ("rpc_env_inspector", ["gcc", *base_cflags, "-DBUILD_RPC_ENV_INSPECTOR", helper_src, "-o", str(inspector_bin)]),
        ]

        q_objs = []
        for f in ("ioall", "crc32", "copy-file", "qube-name", "parse-integer", "unicode", "unpack"):
            out_o = build_dir / f"asan_qlib_{f}.o"
            q_objs.append(str(out_o))
            asan_jobs.append(
                (
                    out_o.name,
                    [
                        "gcc",
                        *asan_flags,
                        "-DQUBES_PURE_IMPLEMENTATION",
                        f"-I{bundle_dir / 'c_src/qrexec_lib'}",
                        "-c",
                        str(bundle_dir / f"c_src/qrexec_lib/{f}.c"),
                        "-o",
                        str(out_o),
                    ],
                )
            )

        l_objs = []
        for f in ("exec", "buffer", "log", "toml"):
            out_o = build_dir / f"asan_libq_{f}.o"
            l_objs.append(str(out_o))
            asan_jobs.append(
                (
                    out_o.name,
                    [
                        "gcc",
                        *asan_flags,
                        "-D_GNU_SOURCE=1",
                        f"-I{bundle_dir / 'c_src/libqrexec'}",
                        "-c",
                        str(bundle_dir / f"c_src/libqrexec/{f}.c"),
                        "-o",
                        str(out_o),
                    ],
                )
            )

        gpre_defs = [
            "-Dparse_options=pre_gpg_parse_options",
            "-Dmove_fds=pre_gpg_move_fds",
            "-Dprepare_pipes_and_run=pre_gpg_prepare_pipes",
            "-Dsanitize_option_list=pre_gpg_sanitize_option_list",
            "-Dprocess_io=gpg_process_io",
        ]
        gpost_defs = [
            "-Dparse_options=post_gpg_parse_options",
            "-Dmove_fds=post_gpg_move_fds",
            "-Dprepare_pipes_and_run=post_gpg_prepare_pipes",
            "-Dsanitize_option_list=post_gpg_sanitize_option_list",
            "-Dprocess_io=gpg_process_io",
        ]
        g_objs = []
        for tag, sub, defs in (("pre", "split_gpg_pre", gpre_defs), ("post", "split_gpg_post", gpost_defs)):
            for f in ("gpg-common", "gpg-list-options"):
                out_o = build_dir / f"asan_gpg_{tag}_{f}.o"
                g_objs.append(str(out_o))
                asan_jobs.append(
                    (
                        out_o.name,
                        [
                            "gcc",
                            *asan_flags,
                            *defs,
                            f"-I{bundle_dir / 'c_src' / sub}",
                            "-c",
                            str(bundle_dir / f"c_src/{sub}/{f}.c"),
                            "-o",
                            str(out_o),
                        ],
                    )
                )

        compile_parallel_j2(asan_jobs)

        native_bin = build_dir / "test_pc_m9_m10_m11_native"
        run_step(
            "Link ASan/UBSan + pc_guard.h native verifier",
            [
                "gcc",
                *asan_flags,
                f"-I{common_dir}",
                f"-I{bundle_dir / 'c_src/qrexec_lib'}",
                f"-I{bundle_dir / 'c_src/libqrexec'}",
                str(TESTS_DIR / "test_pc_m9_m10_m11_native.c"),
                *q_objs,
                *l_objs,
                *g_objs,
                "-o",
                str(native_bin),
            ],
        )

        # 3. Static Python AST Boundary Check across tests/ AND active bundle
        run_step(
            f"Run py_ast_boundary_check.py --assert-clean ({mode_label})",
            [
                sys.executable,
                "-B",
                str(common_dir / "py_ast_boundary_check.py"),
                "--assert-clean",
                str(TESTS_DIR / "run_test.py"),
                str(TESTS_DIR / "test_pc_obscure_env_delegates_fs.py"),
                str(bundle_dir / "py_pkgs"),
                str(bundle_dir / "scripts/onion-grater-post.py"),
                str(bundle_dir / "scripts/onion-grater-merger-post.py"),
                str(bundle_dir / "scripts/qimg-convert-client.py"),
                str(bundle_dir / "scripts/ssh-wrapper-pre.py"),
                str(bundle_dir / "scripts/ssh-wrapper-post.py"),
                str(bundle_dir / "scripts/replace-ips-pre.py"),
                str(bundle_dir / "scripts/replace-ips-post.py"),
            ],
        )

        # 4. Run full pytest suite
        pytest_env = os.environ.copy()
        pytest_env["PYTHONDONTWRITEBYTECODE"] = "1"
        pytest_env["PC_LANE17D_MODE"] = "live-lab" if using_live_lab else "vendor"
        pytest_env["PC_LANE17D_BUNDLE_DIR"] = str(bundle_dir)
        pytest_env["PC_LANE17D_NATIVE_BIN"] = str(native_bin)
        pytest_env["PC_LANE17D_INSPECTOR_BIN"] = str(inspector_bin)
        pytest_env["PC_LANE17D_AT_SECURE_PROBE"] = str(probe_bin)
        pytest_env["PC_LANE17D_AT_SECURE_DRIVER"] = str(driver_bin)
        pytest_env["PC_LANE17D_PRELOAD_SO"] = str(preload_so)

        run_step(
            f"Execute pytest on test_pc_obscure_env_delegates_fs.py (-p no:cacheprovider, mode={pytest_env['PC_LANE17D_MODE']})",
            [
                sys.executable,
                "-B",
                "-m",
                "pytest",
                "-v",
                "-p",
                "no:cacheprovider",
                str(TESTS_DIR / "test_pc_obscure_env_delegates_fs.py"),
            ],
            env=pytest_env,
            cwd=str(tmpdir),
        )

        assert_tests_dir_clean()
        print(
            f"\nLANE_17D_ALL_PROOFS_PASSED ({mode_label}): PC_CONTROLLED=0 pre-fix & post-fix across M9, M10, and M11."
        )
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
