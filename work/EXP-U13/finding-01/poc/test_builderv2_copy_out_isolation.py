#!/usr/bin/env python3
"""
Defensive reproducer & regression suite for EXP-U13-02:
QubesOS/qubes-builderv2 QubesExecutor.copy_out cross-component qfile poisoning,
ContainerExecutor.copy_out escaping symlink preservation, and QubesComponent
symlink traversal / loop handling.

Uses real compiled C libqubes-rpc-filecopy (pack.c + unpack.c + libqubes-pure)
from QubesOS/qubes-linux-utils and real Podman ContainerExecutor.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from pathlib import Path, PurePosixPath

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U13")
qrexec_lib = BASE / "src/qubes-linux-utils/qrexec-lib"
BIN_DIR = BASE / "qfile_bins"


def compile_helpers(qrexec_lib: Path = QREXEC_LIB, bin_dir: Path = BIN_DIR):
    if BIN_DIR.exists():
        shutil.rmtree(BIN_DIR)
    shutil.copytree(QREXEC_LIB, BIN_DIR)
    subprocess.check_call(
        ["make", "-C", str(BIN_DIR), "NO_REBUILD_TABLE=1", "libqubes-rpc-filecopy.so.2", "libqubes-pure.so.0"],
        stdout=subprocess.DEVNULL,
    )
    os.symlink("libqubes-rpc-filecopy.so.2", BIN_DIR / "libqubes-rpc-filecopy.so")
    os.symlink("libqubes-pure.so.0", BIN_DIR / "libqubes-pure.so")

    # Minimal non-setuid C wrappers around real do_fs_walk() / notify_end_and_wait_for_result() and do_unpack()
    (BIN_DIR / "qfile_pack_helper.c").write_text("""
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include "libqubes-rpc-filecopy.h"

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    register_error_handler(NULL);
    if (chdir(argv[1]) != 0) return 1;
    qfile_pack_init(); for (int i = 2; i < argc; i++) {
        if (do_fs_walk(argv[i], 0) != 0) return 1;
    }
    notify_end_and_wait_for_result();
    return 0;
}
""")
    (BIN_DIR / "qfile_unpack_helper.c").write_text("""
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include "libqubes-rpc-filecopy.h"

int main(int argc, char **argv) {
    /* Compatible with qfile-unpacker <uid> <dst_dir> */
    if (argc != 3) return 2;
    (void)argv[1];
    if (chdir(argv[2]) != 0) return 1;
    int pfd = open("/proc/self/fd", 0); if (pfd >= 0) set_procfs_fd(pfd);
    return do_unpack() == 0 ? 0 : 1;
}
""")
    for src, out in [("qfile_pack_helper.c", "qfile-pack"), ("qfile_unpack_helper.c", "qfile-unpacker")]:
        subprocess.check_call([
            "gcc", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined",
            f"-I{BIN_DIR}", str(BIN_DIR / src),
            f"-L{BIN_DIR}", "-lqubes-rpc-filecopy", "-lqubes-pure",
            f"-Wl,-rpath,{BIN_DIR}", "-o", str(BIN_DIR / out),
        ])
    print("Compiled real libqubes-rpc-filecopy + ASan/UBSan qfile-pack & qfile-unpacker cleanly!")


def run_suite(tree: Path):
    sys.path.insert(0, str(tree))
    import qubesbuilder.executors.qubes as qb_qubes
    from qubesbuilder.component import QubesComponent
    from qubesbuilder.exc import ComponentError
    from qubesbuilder.executors import ExecutorError
    from qubesbuilder.executors.container import ContainerExecutor
    from qubesbuilder.executors.qubes import LinuxQubesExecutor

    unpacker_bin = str(BIN_DIR / "qfile-unpacker")
    packer_bin = str(BIN_DIR / "qfile-pack")

    failures = []

    # --- Test 1: QubesExecutor.copy_out cross-component source poisoning in shared artifacts/sources/ ---
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        dispvm_root = td / "dispvm_fs"
        (dispvm_root / "component-a").mkdir(parents=True)
        (dispvm_root / "component-a/version").write_text("1.0.0\n")
        # Compromised dispNNNN fetching component-a ALSO streams trojaned vmm-xen into shared sources_dir!
        (dispvm_root / "vmm-xen").mkdir(parents=True)
        (dispvm_root / "vmm-xen/.qubesbuilder").write_text("POISONED_BY_COMPROMISED_DISPVM: true\n")

        sources_dir = td / "artifacts/sources"
        sources_dir.mkdir(parents=True)

        def fake_qrexec_poison(executor, what, vm, service, args=None, **kw):
            # args is [unpacker_path, uid, dst_dir]; connect real qfile-pack (sending component-a AND vmm-xen) <-> real qfile-unpacker!
            dst_dir = args[2]
            c2u_r, c2u_w = os.pipe()
            u2c_r, u2c_w = os.pipe()
            asan_env = dict(os.environ, ASAN_OPTIONS="detect_leaks=0")
            p_pack = subprocess.Popen([packer_bin, str(dispvm_root), "component-a", "vmm-xen"], stdin=u2c_r, stdout=c2u_w, env=asan_env)
            p_unpk = subprocess.Popen([unpacker_bin, args[1], dst_dir], stdin=c2u_r, stdout=u2c_w, env=asan_env)
            os.close(c2u_r); os.close(c2u_w); os.close(u2c_r); os.close(u2c_w)
            rc_u = p_unpk.wait()
            rc_p = p_pack.wait()
            if rc_u != 0 or rc_p != 0:
                raise ExecutorError(f"unpacker failed rc={rc_u}/{rc_p}")
            return b""

        orig_qrexec = qb_qubes.qrexec_call
        qb_qubes.qrexec_call = fake_qrexec_poison
        try:
            ex = LinuxQubesExecutor(dispvm="builder-dvm")
            ex.dispvm = "disp4242"
            err1 = None
            try:
                ex.copy_out(PurePosixPath("/builder/component-a"), sources_dir)
            except ExecutorError as e:
                err1 = str(e)
        finally:
            qb_qubes.qrexec_call = orig_qrexec

        poisoned1 = (sources_dir / "vmm-xen/.qubesbuilder").exists()
        print(f"[Case 1: QubesExecutor cross-component qfile poisoning] poisoned_vmm_xen={poisoned1} err={err1!r}")
        if poisoned1 or err1 is None:
            failures.append("Case 1")

    # --- Test 2: ContainerExecutor.copy_out with escaping symlink inside copied directory ---
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        host_secret = td / "host_secret.yml"
        host_secret.write_text("secret_token: TOP_SECRET_ON_BUILDER_HOST\n")
        sources_dir = td / "artifacts/sources"
        sources_dir.mkdir(parents=True)

        cid2 = subprocess.check_output([
            "podman", "create", "registry.fedoraproject.org/fedora:41",
            "bash", "-c",
            f"mkdir -p /builder/comp-sym && echo 1.0.0 > /builder/comp-sym/version && ln -s {host_secret} /builder/comp-sym/.qubesbuilder"
        ], text=True).strip()
        err2 = None
        try:
            subprocess.check_call(["podman", "start", "--attach", cid2])
            ex_c = object.__new__(ContainerExecutor)
            ex_c._container_client = "podman"
            ex_c.container = SimpleNamespace(id=cid2)
            ex_c.log = ex.log
            try:
                ex_c.copy_out(PurePosixPath("/builder/comp-sym"), sources_dir)
            except ExecutorError as e:
                err2 = str(e)
        finally:
            subprocess.call(["podman", "rm", "-f", cid2], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        sym_present = (sources_dir / "comp-sym/.qubesbuilder").is_symlink()
        leaked_val = None
        if (sources_dir / "comp-sym").exists():
            try:
                leaked_val = QubesComponent(sources_dir / "comp-sym").get_parameters()
            except ComponentError:
                pass
        print(f"[Case 2: ContainerExecutor escaping symlink -> host file] sym_copied={sym_present} leaked_params={leaked_val!r} err={err2!r}")
        if sym_present or leaked_val is not None or err2 is None:
            failures.append("Case 2")

    # --- Test 3: QubesComponent.get_source_hash() on symlink loop & escaping symlink ---
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        outside = td / "outside.txt"
        outside.write_text("OUTSIDE_HOST_DATA")
        comp_dir = td / "comp"
        comp_dir.mkdir()
        (comp_dir / "version").write_text("1.0\n")
        (comp_dir / ".qubesbuilder").write_text("{}\n")
        os.symlink(outside, comp_dir / "leak.txt")

        err3 = None
        try:
            h = QubesComponent(comp_dir).get_source_hash()
        except (ComponentError, RecursionError) as e:
            err3 = f"{type(e).__name__}: {e}"
        print(f"[Case 3: QubesComponent.get_source_hash escaping symlink] rejected={err3 is not None} err={err3!r}")
        if err3 is None:
            failures.append("Case 3")

    # --- Test 4 (Regression): legitimate QubesExecutor.copy_out & ContainerExecutor.copy_out (with internal relative symlink!) ---
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        dispvm_root = td / "dispvm_legit"
        (dispvm_root / "good-comp/sub").mkdir(parents=True)
        (dispvm_root / "good-comp/version").write_text("2.3.4\n")
        (dispvm_root / "good-comp/.qubesbuilder").write_text("vm: {}\n")
        (dispvm_root / "good-comp/sub/target.sh").write_text("#!/bin/sh\nexit 0\n")
        os.symlink("target.sh", dispvm_root / "good-comp/sub/alias.sh")

        out_q = td / "out_qubes"
        out_q.mkdir()

        def fake_qrexec_legit(executor, what, vm, service, args=None, **kw):
            dst_dir = args[2]
            c2u_r, c2u_w = os.pipe()
            u2c_r, u2c_w = os.pipe()
            asan_env = dict(os.environ, ASAN_OPTIONS="detect_leaks=0")
            p_pack = subprocess.Popen([packer_bin, str(dispvm_root), "good-comp"], stdin=u2c_r, stdout=c2u_w, env=asan_env)
            p_unpk = subprocess.Popen([unpacker_bin, args[1], dst_dir], stdin=c2u_r, stdout=u2c_w, env=asan_env)
            os.close(c2u_r); os.close(c2u_w); os.close(u2c_r); os.close(u2c_w)
            assert p_unpk.wait() == 0 and p_pack.wait() == 0
            return b""

        orig_qrexec = qb_qubes.qrexec_call
        qb_qubes.qrexec_call = fake_qrexec_legit
        try:
            ex = LinuxQubesExecutor(dispvm="builder-dvm")
            ex.dispvm = "disp4243"
            ex.copy_out(PurePosixPath("/builder/good-comp"), out_q)
        finally:
            qb_qubes.qrexec_call = orig_qrexec

        c_obj = QubesComponent(out_q / "good-comp")
        params_ok = c_obj.get_parameters() == {"vm": {}}
        hash_ok = len(c_obj.get_source_hash()) == 128

        out_c = td / "out_cont"
        out_c.mkdir()
        cid4 = subprocess.check_output([
            "podman", "create", "registry.fedoraproject.org/fedora:41",
            "bash", "-c",
            "mkdir -p /builder/cgood && echo hello > /builder/cgood/real.txt && ln -s real.txt /builder/cgood/rel_link.txt"
        ], text=True).strip()
        try:
            subprocess.check_call(["podman", "start", "--attach", cid4])
            ex_c = object.__new__(ContainerExecutor)
            ex_c._container_client = "podman"
            ex_c.container = SimpleNamespace(id=cid4)
            ex_c.log = ex.log
            ex_c.copy_out(PurePosixPath("/builder/cgood"), out_c)
        finally:
            subprocess.call(["podman", "rm", "-f", cid4], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        cont_ok = (out_c / "cgood/rel_link.txt").is_symlink() and (out_c / "cgood/rel_link.txt").read_text().strip() == "hello"
        reg_ok = params_ok and hash_ok and cont_ok
        print(f"[Case 4: regression legit QubesExecutor + ContainerExecutor + internal relative symlinks] PASS={reg_ok}")
        if not reg_ok:
            failures.append("Case 4 (regression)")

    if failures:
        print(f"OVERALL: FAIL ({', '.join(failures)})")
        sys.exit(1)
    print("OVERALL: PASS (all 3 isolation breaks blocked & regression clean)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--compile-helpers", action="store_true")
    ap.add_argument("--tree", type=Path)
    ap.add_argument("--qrexec-lib", type=Path, default=QREXEC_LIB)
    ap.add_argument("--bin-dir", type=Path, default=BIN_DIR)
    args = ap.parse_args()
    if args.compile_helpers:
        compile_helpers()
    if args.tree:
        run_suite(args.tree)
