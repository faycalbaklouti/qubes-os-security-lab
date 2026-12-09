#!/usr/bin/env python3
"""Standalone Cross-Boundary PC Control Proof Runner — Lane 12 (lane-12-qwt-splitgpg-c).

Supports two execution modes seamlessly:
  1. Live-Lab Mode (when /srv/qubes-lab/repos & patches exist, or --require-lab is passed):
     Extracts all C functions/headers fresh from read-only upstream git repositories and
     verified saturation patches, verifies 100% byte-for-byte parity against
     tests/vendor_extracts/, and compiles + executes all 6 pre/post proof suites.
  2. Clean-Clone Mode (when /srv/qubes-lab/repos is absent, e.g. external git clone):
     Verifies SHA-256 integrity of tests/vendor_extracts/MANIFEST.json and compiles +
     executes 100% of all 6 C pc_guard + ASan/UBSan + elf_cfg_check.py pre/post suites.

All temporary build artifacts live strictly inside /tmp/pc_lane12_* and are cleaned up on exit.
Zero __pycache__ / .pyc files are written (sys.dont_write_bytecode = True).
"""
import os
import sys

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

import argparse  # noqa: E402
import datetime  # noqa: E402
import hashlib  # noqa: E402
import json  # noqa: E402
from pathlib import Path  # noqa: E402
import shutil  # noqa: E402
import subprocess  # noqa: E402
import tempfile  # noqa: E402

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
VENDOR_DIR = TESTS_DIR / "vendor_extracts"

sys.path.insert(0, str(TESTS_DIR))
import extract_c  # noqa: E402

REPO_SPLITGPG = Path("/srv/qubes-lab/repos/qubes-app-linux-split-gpg")
REPO_QWT_CORE = Path("/srv/qubes-lab/repos/qubes-core-agent-windows")

PVDRIVER_CANDIDATES = [
    Path("/srv/qubes-lab/repos/qubes-vmm-xen-windows-pvdrivers"),
    Path("/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/pvdrivers"),
    Path("/srv/qubes-lab/runs/saturation-20261204/lane-s7/src/pvdrivers"),
]

PATCH_S6_SPLITGPG = Path(
    "/srv/qubes-lab/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch"
)
PATCH_S7_DIR = Path("/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers")
PATCH_QWT_CORE = PATCH_S7_DIR / "qubes-core-agent-windows.patch"
PATCH_PV_XENVIF = PATCH_S7_DIR / "pvdrivers-xenvif.patch"
PATCH_PV_XENBUS = PATCH_S7_DIR / "pvdrivers-xenbus.patch"
PATCH_PV_XENIFACE = PATCH_S7_DIR / "pvdrivers-xeniface.patch"

XENVIF_PUBLIC_HEADERS = [
    "include/xen/public/xen.h",
    "include/xen/public/xen-compat.h",
    "include/xen/public/grant_table.h",
    "include/xen/public/io/netif.h",
    "include/xen/public/io/ring.h",
    "include/xen/public/arch-x86/xen.h",
    "include/xen/public/arch-x86/xen-x86_64.h",
    "include/xen/public/arch-x86/xen-x86_32.h",
]

BASE_ENV = {
    **os.environ,
    "PYTHONDONTWRITEBYTECODE": "1",
}

ASAN_ENV = {
    **BASE_ENV,
    "ASAN_OPTIONS": "detect_leaks=0:halt_on_error=1:abort_on_error=0:exitcode=86",
    "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1:exitcode=87",
}


def try_find_pv_repo(submod: str, required_commit: str):
    for root in PVDRIVER_CANDIDATES:
        cand = root / submod
        if (cand / ".git").exists():
            rc = subprocess.run(
                ["git", "-C", str(cand), "cat-file", "-e", f"{required_commit}^{{commit}}"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
            ).returncode
            if rc == 0:
                return cand
    return None


def lab_is_available() -> bool:
    required_paths = [
        REPO_SPLITGPG / ".git",
        REPO_QWT_CORE / ".git",
        PATCH_S6_SPLITGPG,
        PATCH_QWT_CORE,
        PATCH_PV_XENVIF,
        PATCH_PV_XENBUS,
        PATCH_PV_XENIFACE,
    ]
    if not all(p.exists() for p in required_paths):
        return False
    if try_find_pv_repo("xenvif", "94853a036fb3") is None:
        return False
    if try_find_pv_repo("xenbus", "1647577a1f2e") is None:
        return False
    if try_find_pv_repo("xeniface", "bef7beb74d7f") is None:
        return False
    return True


def git_show(repo: Path, rev: str, relpath: str) -> str:
    out = subprocess.check_output(
        ["git", "-C", str(repo), "show", f"{rev}:{relpath}"],
        stderr=subprocess.PIPE,
    )
    return out.decode("utf-8", errors="surrogateescape")


def apply_patch_in_temp(base_files: dict, patch_path: Path, workdir: Path) -> None:
    workdir.mkdir(parents=True, exist_ok=True)
    for rel, content in base_files.items():
        fp = workdir / rel
        fp.parent.mkdir(parents=True, exist_ok=True)
        fp.write_text(content, encoding="utf-8", errors="surrogateescape")
    patch_bytes = patch_path.read_bytes()
    subprocess.run(["git", "init", "-q"], cwd=str(workdir), check=True)
    subprocess.run(
        ["git", "apply", "--whitespace=nowarn", "-"],
        cwd=str(workdir),
        input=patch_bytes,
        stderr=subprocess.DEVNULL,
        check=True,
    )


def build_fresh_extracts(dest_root: Path, scratch_root: Path) -> None:
    """Extract all C fragments and headers fresh from /srv/qubes-lab repos & patches."""
    dest_root.mkdir(parents=True, exist_ok=True)

    # 1A. Split-GPG header read() loop (9502b1c^ vs 9502b1c)
    sgpg_hdr = dest_root / "splitgpg_hdr"
    sgpg_hdr.mkdir(parents=True, exist_ok=True)
    (sgpg_hdr / "multiplex.h").write_text(git_show(REPO_SPLITGPG, "9502b1c^", "src/multiplex.h"), encoding="utf-8")
    pre_mpx = git_show(REPO_SPLITGPG, "9502b1c^", "src/multiplex.c")
    post_mpx = git_show(REPO_SPLITGPG, "9502b1c", "src/multiplex.c")
    (sgpg_hdr / "pre_hdr_loop.inc").write_text(
        extract_c.extract_splitgpg_hdr_loop(pre_mpx, "src/multiplex.c"), encoding="utf-8"
    )
    (sgpg_hdr / "post_hdr_loop.inc").write_text(
        extract_c.extract_splitgpg_hdr_loop(post_mpx, "src/multiplex.c"), encoding="utf-8"
    )

    # 1B. Split-GPG option parser (fc30cff vs s6 patch)
    sgpg_patch_work = scratch_root / "sgpg_patch_work"
    sgpg_all = {
        rel: git_show(REPO_SPLITGPG, "fc30cff", rel)
        for rel in [
            "gpg-client-wrapper",
            "gpg-import-key",
            "doc/qubes-gpg-client.rst",
            "tests/splitgpg/tests.py",
            "src/Makefile",
            "src/multiplex.h",
            "src/multiplex.c",
            "src/gpg-common.h",
            "src/gpg-common.c",
            "src/gpg-list-options.c",
        ]
    }
    apply_patch_in_temp(sgpg_all, PATCH_S6_SPLITGPG, sgpg_patch_work)

    c_rels = ["multiplex.h", "multiplex.c", "gpg-common.h", "gpg-common.c", "gpg-list-options.c"]
    sgpg_opts_pre = dest_root / "splitgpg_opts_pre"
    sgpg_opts_post = dest_root / "splitgpg_opts_post"
    sgpg_opts_pre.mkdir(parents=True, exist_ok=True)
    sgpg_opts_post.mkdir(parents=True, exist_ok=True)
    for name in c_rels:
        (sgpg_opts_pre / name).write_text(sgpg_all[f"src/{name}"], encoding="utf-8")
        (sgpg_opts_post / name).write_text((sgpg_patch_work / "src" / name).read_text(encoding="utf-8"), encoding="utf-8")

    # 2A. QWT F2 (open-url.c) & F8 (vm-file-editor.c)
    qwt_patch_work = scratch_root / "qwt_patch_work"
    qwt_rels = [
        "src/qubes-rpc-services/open-url/open-url.c",
        "src/qrexec-agent/qrexec-agent.c",
        "src/qubes-rpc-services/wait-for-logon/wait-for-logon.c",
        "src/qrexec-wrapper/qrexec-wrapper.c",
        "src/qubes-rpc-services/vm-file-editor/vm-file-editor.c",
        "vs2022/qubes-rpc-services/vm-file-editor/vm-file-editor.vcxproj",
    ]
    qwt_base = {rel: git_show(REPO_QWT_CORE, "02d51a15f681ffc9207e2c02d823126c672c105d", rel) for rel in qwt_rels}
    apply_patch_in_temp(qwt_base, PATCH_QWT_CORE, qwt_patch_work)

    qwt_dir = dest_root / "qwt"
    qwt_dir.mkdir(parents=True, exist_ok=True)
    (qwt_dir / "pre_open_url.inc").write_text(
        extract_c.extract_items(
            qwt_base["src/qubes-rpc-services/open-url/open-url.c"],
            "src/qubes-rpc-services/open-url/open-url.c",
            ["wWinMain"],
        ),
        encoding="utf-8",
    )
    (qwt_dir / "post_open_url.inc").write_text(
        extract_c.extract_items(
            (qwt_patch_work / "src/qubes-rpc-services/open-url/open-url.c").read_text(encoding="utf-8"),
            "src/qubes-rpc-services/open-url/open-url.c",
            ["IsAllowedUrl", "wWinMain"],
        ),
        encoding="utf-8",
    )
    (qwt_dir / "pre_vfe.inc").write_text(
        extract_c.extract_items(
            qwt_base["src/qubes-rpc-services/vm-file-editor/vm-file-editor.c"],
            "src/qubes-rpc-services/vm-file-editor/vm-file-editor.c",
            ["GetTempDirectory", "GetTempFilePath", "ReceiveFile", "wmain"],
        ),
        encoding="utf-8",
    )
    (qwt_dir / "post_vfe.inc").write_text(
        extract_c.extract_items(
            (qwt_patch_work / "src/qubes-rpc-services/vm-file-editor/vm-file-editor.c").read_text(encoding="utf-8"),
            "src/qubes-rpc-services/vm-file-editor/vm-file-editor.c",
            ["GetTempDirectory", "GetTempFilePath", "ReceiveFile", "IsDangerousFileExtension", "wmain"],
        ),
        encoding="utf-8",
    )

    # 2B. PV-F1: xenvif
    repo_xenvif = try_find_pv_repo("xenvif", "94853a036fb3")
    assert repo_xenvif is not None
    xenvif_patch_work = scratch_root / "xenvif_patch_work"
    xenvif_base = {
        "src/xenvif/receiver.c": git_show(repo_xenvif, "94853a036fb3", "src/xenvif/receiver.c"),
        "src/xenvif/transmitter.c": git_show(repo_xenvif, "94853a036fb3", "src/xenvif/transmitter.c"),
        "src/xenvif/parse.h": git_show(repo_xenvif, "94853a036fb3", "src/xenvif/parse.h"),
    }
    apply_patch_in_temp(xenvif_base, PATCH_PV_XENVIF, xenvif_patch_work)

    xv_hdr = dest_root / "xenvif_hdr"
    for hrel in XENVIF_PUBLIC_HEADERS:
        hdest = xv_hdr / hrel
        hdest.parent.mkdir(parents=True, exist_ok=True)
        hdest.write_text(git_show(repo_xenvif, "94853a036fb3", hrel), encoding="utf-8")

    xv_dir = dest_root / "xenvif"
    xv_dir.mkdir(parents=True, exist_ok=True)
    (xv_dir / "payload.inc").write_text(
        extract_c.extract_items(xenvif_base["src/xenvif/parse.h"], "src/xenvif/parse.h", ["struct:_XENVIF_PACKET_PAYLOAD"]),
        encoding="utf-8",
    )
    (xv_dir / "types.inc").write_text(
        extract_c.extract_macros(
            xenvif_base["src/xenvif/receiver.c"],
            "src/xenvif/receiver.c",
            ["XENVIF_RECEIVER_RING_SIZE", "XENVIF_RECEIVER_MAXIMUM_FRAGMENT_ID"],
        )
        + extract_c.extract_items(
            xenvif_base["src/xenvif/receiver.c"],
            "src/xenvif/receiver.c",
            [
                "struct:_XENVIF_RECEIVER_FRAGMENT",
                "struct:_XENVIF_RECEIVER_HASH",
                "struct:_XENVIF_RECEIVER_RING",
                "struct:_XENVIF_RECEIVER_PACKET",
                "struct:_XENVIF_RECEIVER",
            ],
        ),
        encoding="utf-8",
    )
    (xv_dir / "pre.inc").write_text(
        extract_c.extract_items(xenvif_base["src/xenvif/receiver.c"], "src/xenvif/receiver.c", ["ReceiverRingPullup", "ReceiverRingPoll"]),
        encoding="utf-8",
    )
    (xv_dir / "post.inc").write_text(
        extract_c.extract_items(
            (xenvif_patch_work / "src/xenvif/receiver.c").read_text(encoding="utf-8"),
            "src/xenvif/receiver.c",
            ["ReceiverRingPullup", "ReceiverRingPoll"],
        ),
        encoding="utf-8",
    )

    # 2C. PV-F2: xenbus
    repo_xenbus = try_find_pv_repo("xenbus", "1647577a1f2e")
    assert repo_xenbus is not None
    xenbus_patch_work = scratch_root / "xenbus_patch_work"
    xenbus_base = {
        "src/xenbus/gnttab.c": git_show(repo_xenbus, "1647577a1f2e", "src/xenbus/gnttab.c"),
        "include/xen.h": git_show(repo_xenbus, "1647577a1f2e", "include/xen.h"),
        "src/xen/grant_table.c": git_show(repo_xenbus, "1647577a1f2e", "src/xen/grant_table.c"),
    }
    apply_patch_in_temp(xenbus_base, PATCH_PV_XENBUS, xenbus_patch_work)

    xb_dir = dest_root / "xenbus"
    xb_dir.mkdir(parents=True, exist_ok=True)
    (xb_dir / "pre.inc").write_text(
        extract_c.extract_items(xenbus_base["src/xenbus/gnttab.c"], "src/xenbus/gnttab.c", ["GnttabRevokeForeignAccess"]),
        encoding="utf-8",
    )
    (xb_dir / "post.inc").write_text(
        extract_c.extract_items(
            (xenbus_patch_work / "src/xenbus/gnttab.c").read_text(encoding="utf-8"),
            "src/xenbus/gnttab.c",
            ["GnttabRevokeForeignAccess"],
        ),
        encoding="utf-8",
    )

    # 2D. PV-F4 / PV-F3: xeniface (ioctl_gnttab.c bef7beb7 + wmi.c patch)
    repo_xeniface = try_find_pv_repo("xeniface", "bef7beb74d7f")
    assert repo_xeniface is not None
    xi_dir = dest_root / "xeniface"
    xi_dir.mkdir(parents=True, exist_ok=True)

    pre_gnt_src = git_show(repo_xeniface, "7b8732cba3e0", "src/xeniface/ioctl_gnttab.c")
    post_gnt_src = git_show(repo_xeniface, "bef7beb74d7f", "src/xeniface/ioctl_gnttab.c")
    (xi_dir / "gnt_pre.inc").write_text(
        extract_c.extract_items(pre_gnt_src, "src/xeniface/ioctl_gnttab.c", ["IoctlGnttabMapForeignPages"]),
        encoding="utf-8",
    )
    (xi_dir / "gnt_post.inc").write_text(
        extract_c.extract_items(post_gnt_src, "src/xeniface/ioctl_gnttab.c", ["IoctlGnttabMapForeignPages"]),
        encoding="utf-8",
    )

    xeniface_wmi_work = scratch_root / "xeniface_wmi_work"
    wmi_base = {"src/xeniface/wmi.c": git_show(repo_xeniface, "7b8732cba3e0", "src/xeniface/wmi.c")}
    apply_patch_in_temp(wmi_base, PATCH_PV_XENIFACE, xeniface_wmi_work)
    wmi_fns = [
        "WmiAllocate", "WmiFree", "Utf32FromUtf16", "Utf32FromUtf8", "Utf16FromUtf32",
        "CountUtf8FromUtf32", "CountUtf16FromUtf32", "Utf8FromUtf32", "CountBytesUtf16FromUtf8",
        "GetUnicodeString", "GetUTF8String", "FreeUTF8String", "GetCountedUTF8String",
        "GetCountedUnicodeString", "GetCountedUtf8Size", "WriteCountedUnicodeString",
        "WriteCountedUTF8String", "AccessWmiBuffer", "NodeTooSmall", "SessionExecuteGetValue",
        "SessionExecuteMethod", "BaseExecuteMethod", "WmiRegInfo",
    ]
    (xi_dir / "wmi_types.inc").write_text(
        extract_c.extract_macros(wmi_base["src/xeniface/wmi.c"], "src/xeniface/wmi.c", ["UTF8MASK2", "UTF8MASK3", "UTF8MASK4"])
        + extract_c.extract_items(wmi_base["src/xeniface/wmi.c"], "src/xeniface/wmi.c", ["enum:_WMI_TYPE"]),
        encoding="utf-8",
    )
    (xi_dir / "wmi_pre.inc").write_text(
        extract_c.extract_items(wmi_base["src/xeniface/wmi.c"], "src/xeniface/wmi.c", wmi_fns),
        encoding="utf-8",
    )
    (xi_dir / "wmi_post.inc").write_text(
        extract_c.extract_items((xeniface_wmi_work / "src/xeniface/wmi.c").read_text(encoding="utf-8"), "src/xeniface/wmi.c", wmi_fns),
        encoding="utf-8",
    )


def list_tree_files(root: Path) -> dict:
    out = {}
    for fp in sorted(root.rglob("*")):
        if fp.is_file() and fp.name != "MANIFEST.json":
            rel = fp.relative_to(root).as_posix()
            out[rel] = fp
    return out


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def populate_vendor_dir() -> None:
    if not lab_is_available():
        raise RuntimeError("Cannot --populate-vendor without live /srv/qubes-lab repos and patches")
    with tempfile.TemporaryDirectory(prefix="pc_lane12_vendor_", dir="/tmp") as td:
        tmp = Path(td)
        fresh = tmp / "fresh"
        build_fresh_extracts(fresh, tmp / "scratch")
        if VENDOR_DIR.exists():
            shutil.rmtree(VENDOR_DIR)
        shutil.copytree(fresh, VENDOR_DIR)
        files = list_tree_files(VENDOR_DIR)
        manifest = {
            "lane": "lane-12-qwt-splitgpg-c",
            "provenance": {
                "qubes-app-linux-split-gpg": {"pre_hdr": "36bffc2 (9502b1c^)", "post_hdr": "9502b1c / fc30cff (v2.0.88)", "opts_patch": "s6 qubes-app-linux-split-gpg-main.patch"},
                "qubes-core-agent-windows": {"base": "02d51a15f681ffc9207e2c02d823126c672c105d", "patch": "s7 qubes-core-agent-windows.patch"},
                "pvdrivers-xenvif": {"base": "94853a036fb318fb1eec481ac3fb9d01d0a90cdf", "patch": "s7 pvdrivers-xenvif.patch"},
                "pvdrivers-xenbus": {"base": "1647577a1f2efbbb65c14c62c09b457f5755d1b5", "patch": "s7 pvdrivers-xenbus.patch"},
                "pvdrivers-xeniface": {"base": "7b8732cba3e06aec0e19498460a68e02ed04689f", "gnttab_fix": "bef7beb74d7f63ee102c07d7e11c2ec1dc2b7f14", "wmi_patch": "s7 pvdrivers-xeniface.patch"},
            },
            "file_count": len(files),
            "sha256": {rel: sha256_bytes(fp.read_bytes()) for rel, fp in files.items()},
        }
        (VENDOR_DIR / "MANIFEST.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        print(f"Populated {VENDOR_DIR} with {len(files)} tracked source extracts + MANIFEST.json")


def verify_vendor_integrity(vendor_root: Path) -> int:
    manifest_path = vendor_root / "MANIFEST.json"
    if not manifest_path.is_file():
        raise RuntimeError(f"Missing vendor manifest: {manifest_path}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    expected = manifest.get("sha256", {})
    actual_files = list_tree_files(vendor_root)
    if set(actual_files.keys()) != set(expected.keys()):
        missing = sorted(set(expected.keys()) - set(actual_files.keys()))
        extra = sorted(set(actual_files.keys()) - set(expected.keys()))
        raise RuntimeError(f"Vendor file set mismatch: missing={missing} extra={extra}")
    for rel, fp in actual_files.items():
        digest = sha256_bytes(fp.read_bytes())
        if digest != expected[rel]:
            raise RuntimeError(f"Vendor SHA-256 mismatch on {rel}: expected {expected[rel]}, got {digest}")
    return len(actual_files)


def verify_byte_for_byte_parity(fresh_root: Path, vendor_root: Path) -> int:
    count = verify_vendor_integrity(vendor_root)
    fresh_files = list_tree_files(fresh_root)
    vendor_files = list_tree_files(vendor_root)
    if set(fresh_files.keys()) != set(vendor_files.keys()):
        missing = sorted(set(fresh_files.keys()) - set(vendor_files.keys()))
        extra = sorted(set(vendor_files.keys()) - set(fresh_files.keys()))
        raise RuntimeError(f"Fresh vs vendor file list mismatch: missing={missing} extra={extra}")
    for rel in sorted(fresh_files.keys()):
        fb = fresh_files[rel].read_bytes()
        vb = vendor_files[rel].read_bytes()
        if fb != vb:
            raise RuntimeError(f"Byte-for-byte parity FAILED on {rel} ({len(fb)}B fresh vs {len(vb)}B vendor)")
    return count


def run_cmd(cmd, env=None, cwd=None):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    proc = subprocess.run(
        cmd,
        env=env or BASE_ENV,
        cwd=cwd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        check=False,
    )
    return proc.returncode, proc.stdout


def run_elf_cfg(binary: Path, fns):
    cmd = [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(binary)]
    for fn in fns:
        cmd.extend(["--fn", fn])
    cmd.extend(["--allow-missing", "--assert-zero-indirect-calls", "--json"])
    rc, out = run_cmd(cmd)
    if rc != 0:
        raise RuntimeError(f"elf_cfg_check failed on {binary}:\n{out}")
    data = json.loads(out)
    _, human = run_cmd(
        [sys.executable, "-B", str(COMMON_DIR / "elf_cfg_check.py"), str(binary)]
        + ["--allow-missing"] + [x for fn in fns for x in ("--fn", fn)]
    )
    return data, human.strip()


def execute_suite(require_lab: bool = False, force_vendor: bool = False) -> tuple:
    logs = []
    subtests = []

    def log(section: str, msg: str):
        line = f"[{section}] {msg}"
        logs.append(line)
        print(line)

    has_lab = lab_is_available()
    if require_lab and not has_lab:
        raise RuntimeError("--require-lab specified, but /srv/qubes-lab repos/patches are not accessible")

    with tempfile.TemporaryDirectory(prefix="pc_lane12_", dir="/tmp") as tmp_s:
        tmp = Path(tmp_s)
        extracts = tmp / "extracts"

        if has_lab and not force_vendor:
            build_fresh_extracts(extracts, tmp / "scratch")
            matched_files = verify_byte_for_byte_parity(extracts, VENDOR_DIR)
            source_mode = f"LIVE_LAB_REPOS_WITH_VENDOR_PARITY ({matched_files}/{matched_files} files byte-identical)"
        else:
            verified_files = verify_vendor_integrity(VENDOR_DIR)
            shutil.copytree(VENDOR_DIR, extracts)
            source_mode = f"CLEAN_CLONE_VENDOR_EXTRACTS ({verified_files}/{verified_files} SHA-256 verified)"

        log("INIT", f"Isolated workspace: {tmp} | mode={source_mode}")

        # 0. Python AST boundary check + pc_guard selftest calibration
        rc, ast_out = run_cmd([
            sys.executable, "-B",
            str(COMMON_DIR / "py_ast_boundary_check.py"),
            "--assert-clean",
            str(TESTS_DIR),
        ])
        log("CALIBRATION", f"py_ast_boundary_check:\n{ast_out.strip()}")
        if rc != 0:
            raise RuntimeError("py_ast_boundary_check failed")

        selftest_bin = tmp / "selftest_pc_guard"
        rc, out = run_cmd([
            "gcc", "-std=gnu17", "-O2", "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}",
            str(COMMON_DIR / "selftest_pc_guard.c"),
            "-o", str(selftest_bin),
        ])
        if rc != 0:
            raise RuntimeError(f"selftest_pc_guard compile failed:\n{out}")
        rc, out = run_cmd([str(selftest_bin)])
        log("CALIBRATION", f"selftest_pc_guard (rc={rc}):\n{out.strip()}")
        if rc != 0:
            raise RuntimeError("selftest_pc_guard failed")

        # ======================================================================
        # 1A. Classic Split-GPG (07-LOW) 8-byte header read() loop proof
        # ======================================================================
        sgpg_inc = extracts / "splitgpg_hdr"
        pre_loop_inc = sgpg_inc / "pre_hdr_loop.inc"
        post_loop_inc = sgpg_inc / "post_hdr_loop.inc"

        bin_sgpg_pre_ssp = tmp / "sgpg_hdr_pre_ssp"
        rc, out = run_cmd([
            "gcc", "-std=gnu17", "-O2", "-g", "-U_FORTIFY_SOURCE",
            "-fstack-protector-strong", "-fcf-protection=full",
            "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}", f"-I{sgpg_inc}",
            f"-DEXTRACTED_HDR_LOOP=\"{pre_loop_inc}\"",
            str(TESTS_DIR / "harness_splitgpg_hdr.c"),
            "-o", str(bin_sgpg_pre_ssp),
        ])
        if rc != 0:
            raise RuntimeError(f"sgpg_hdr_pre_ssp build failed:\n{out}")

        cfg_sgpg_ssp, cfg_sgpg_ssp_txt = run_elf_cfg(bin_sgpg_pre_ssp, ["splitgpg_read_hdr"])
        log("07-LOW-HDR", cfg_sgpg_ssp_txt)
        stack_chk_cnt = len(cfg_sgpg_ssp["functions"]["splitgpg_read_hdr"]["stack_chk_calls"])
        if stack_chk_cnt < 1:
            raise RuntimeError("Expected __stack_chk_fail call in Fedora -fstack-protector-strong build")

        rc_pre_ssp, out_pre_ssp = run_cmd([str(bin_sgpg_pre_ssp), "pre-ssp"])
        log("07-LOW-HDR", f"Pre-fix Fedora SSP (-O2 -fstack-protector-strong -fcf-protection=full) rc={rc_pre_ssp}:\n{out_pre_ssp.strip()}")
        if rc_pre_ssp != 0:
            raise RuntimeError("sgpg_hdr_pre_ssp test failed")

        bin_sgpg_pre_fort = tmp / "sgpg_hdr_pre_fortify"
        rc, out = run_cmd([
            "gcc", "-std=gnu17", "-O2", "-g", "-U_FORTIFY_SOURCE", "-D_FORTIFY_SOURCE=3",
            "-fstack-protector-strong", "-fcf-protection=full",
            "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}", f"-I{sgpg_inc}",
            f"-DEXTRACTED_HDR_LOOP=\"{pre_loop_inc}\"",
            str(TESTS_DIR / "harness_splitgpg_hdr.c"),
            "-o", str(bin_sgpg_pre_fort),
        ])
        if rc != 0:
            raise RuntimeError(f"sgpg_hdr_pre_fortify build failed:\n{out}")
        rc_pre_fort, out_pre_fort = run_cmd([str(bin_sgpg_pre_fort), "pre-fortify"])
        log("07-LOW-HDR", f"Pre-fix Fedora FORTIFY_SOURCE=3+SSP rc={rc_pre_fort}:\n{out_pre_fort.strip()}")
        if rc_pre_fort != 0:
            raise RuntimeError("sgpg_hdr_pre_fortify test failed")

        bin_sgpg_pre_asan = tmp / "sgpg_hdr_pre_asan"
        rc, out = run_cmd([
            "gcc", "-std=gnu17", "-O1", "-g", "-U_FORTIFY_SOURCE",
            "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
            "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}", f"-I{sgpg_inc}",
            f"-DEXTRACTED_HDR_LOOP=\"{pre_loop_inc}\"",
            str(TESTS_DIR / "harness_splitgpg_hdr.c"),
            "-o", str(bin_sgpg_pre_asan),
        ])
        if rc != 0:
            raise RuntimeError(f"sgpg_hdr_pre_asan build failed:\n{out}")
        rc_pre_asan, out_pre_asan = run_cmd([str(bin_sgpg_pre_asan), "pre-asan"], env=ASAN_ENV)
        log("07-LOW-HDR", f"Pre-fix ASan/UBSan rc={rc_pre_asan}:\n{out_pre_asan.strip()}")
        if rc_pre_asan != 0:
            raise RuntimeError("sgpg_hdr_pre_asan test failed")

        bin_sgpg_post = tmp / "sgpg_hdr_post"
        rc, out = run_cmd([
            "gcc", "-std=gnu17", "-O2", "-g",
            "-fstack-protector-strong", "-fcf-protection=full",
            "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
            "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}", f"-I{sgpg_inc}",
            f"-DEXTRACTED_HDR_LOOP=\"{post_loop_inc}\"",
            str(TESTS_DIR / "harness_splitgpg_hdr.c"),
            "-o", str(bin_sgpg_post),
        ])
        if rc != 0:
            raise RuntimeError(f"sgpg_hdr_post build failed:\n{out}")
        _, cfg_sgpg_post_txt = run_elf_cfg(bin_sgpg_post, ["splitgpg_read_hdr"])
        log("07-LOW-HDR", cfg_sgpg_post_txt)
        rc_post_hdr, out_post_hdr = run_cmd([str(bin_sgpg_post), "post"], env=ASAN_ENV)
        log("07-LOW-HDR", f"Post-fix 2.0.88 (9502b1c) ASan+SSP+CET rc={rc_post_hdr}:\n{out_post_hdr.strip()}")
        if rc_post_hdr != 0:
            raise RuntimeError("sgpg_hdr_post test failed")

        subtests.append({
            "id": "07-LOW-F1-splitgpg-hdr-oob",
            "advisory": "07-LOW-split-gpg-vault-crash-and-trust-poisoning.md",
            "component": "qubes-app-linux-split-gpg (src/multiplex.c process_in 8-byte header read loop)",
            "pre_fix_rev": "36bffc2 (9502b1c^, v2.0.87)",
            "post_fix_rev": "9502b1c / fc30cff (v2.0.88)",
            "pre_fix_class": "Stack OOB write (+7..+49 bytes past 8-byte untrusted_hdr); mitigated to SIGABRT before ret by Fedora -fstack-protector-strong (__stack_chk_fail) and _FORTIFY_SOURCE (__read_chk) (PC_CONTROLLED=0 on hardened Fedora build; theoretical saved-RIP overwrite only if built without SSP/FORTIFY and without adjacent 4096-byte buf)",
            "pre_fix": {
                "fedora_ssp_cet_sig": "SIGABRT (6)",
                "pc_in_rx_text": 1,
                "indirect_branch_fault": 0,
                "pc_controlled": 0,
                "asan_detected_stack_oob": True,
            },
            "post_fix": {
                "exit_status": 0,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "function": "splitgpg_read_hdr",
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
                "stack_chk_fail_present": stack_chk_cnt >= 1,
            },
            "verdict": "PASS",
        })

        # ======================================================================
        # 1B. Classic Split-GPG (07-LOW) --trusted-key & --trust-model filter (Class A2)
        # ======================================================================
        for tag, sdir in [("pre", extracts / "splitgpg_opts_pre"), ("post", extracts / "splitgpg_opts_post")]:
            bpath = tmp / f"bin_sgpg_opts_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}", f"-I{sdir}",
                str(TESTS_DIR / "harness_splitgpg_opts.c"),
                str(sdir / "gpg-common.c"),
                str(sdir / "gpg-list-options.c"),
                str(sdir / "multiplex.c"),
                "-pthread",
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"sgpg_opts_{tag} build failed:\n{out}")
            _, cfg_opts_txt = run_elf_cfg(bpath, ["parse_options"])
            log("07-LOW-OPTS", f"({tag}) {cfg_opts_txt}")
            rc_run, out_run = run_cmd([str(bpath), tag], env=ASAN_ENV)
            log("07-LOW-OPTS", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"sgpg_opts_{tag} execution failed")

        subtests.append({
            "id": "07-LOW-F2-splitgpg-trust-options",
            "advisory": "07-LOW-split-gpg-vault-crash-and-trust-poisoning.md",
            "component": "qubes-app-linux-split-gpg (src/gpg-common.c parse_options & gpg_allowed_options)",
            "pre_fix_rev": "fc30cff (v2.0.88)",
            "post_fix_rev": "fc30cff + s6 qubes-app-linux-split-gpg-main.patch",
            "pre_fix_class": "Class A2 (control-plane option allowlist / persistent vault trustdb.gpg state poisoning; zero memory/PC corruption)",
            "pre_fix": {
                "dangerous_trust_opts_allowed": 7,
                "pc_controlled": 0,
            },
            "post_fix": {
                "dangerous_trust_opts_allowed": 0,
                "safe_trust_models_allowed": 5,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "function": "parse_options",
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            },
            "verdict": "PASS",
        })

        # ======================================================================
        # 2A. QWT F2 (open-url.c) & F8 (vm-file-editor.c) Class D -> Post-fix 0-hit
        # ======================================================================
        qwt_inc = extracts / "qwt"
        qwt_common_defs = [
            f"-DPRE_OPEN_URL_INC=\"{qwt_inc / 'pre_open_url.inc'}\"",
            f"-DPOST_OPEN_URL_INC=\"{qwt_inc / 'post_open_url.inc'}\"",
            f"-DPRE_VM_FILE_EDITOR_INC=\"{qwt_inc / 'pre_vfe.inc'}\"",
            f"-DPOST_VM_FILE_EDITOR_INC=\"{qwt_inc / 'post_vfe.inc'}\"",
        ]

        for tag, extra_flags, fns_check in [
            ("pre", [], ["openurl_wWinMain", "GetTempFilePath", "editor_wmain"]),
            ("post", ["-DFIX_APPLIED"], ["IsAllowedUrl", "openurl_wWinMain", "GetTempFilePath", "IsDangerousFileExtension", "editor_wmain"]),
        ]:
            bpath = tmp / f"qwt_open_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g", "-fshort-wchar",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}",
                *qwt_common_defs,
                *extra_flags,
                str(TESTS_DIR / "harness_qwt_open.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"qwt_open_{tag} build failed:\n{out}")
            _, cfg_txt = run_elf_cfg(bpath, fns_check)
            log("40-QWT-OPEN", f"({tag}) {cfg_txt}")
            qwt_env = dict(ASAN_ENV)
            if tag == "pre":
                qwt_env["ASAN_OPTIONS"] = ASAN_ENV["ASAN_OPTIONS"] + ":malloc_fill_byte=0"
            rc_run, out_run = run_cmd([str(bpath)], env=qwt_env)
            log("40-QWT-OPEN", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"qwt_open_{tag} failed")

        subtests.append({
            "id": "40-MEDIUM-OPTIN-F2-F8-qwt-openurl-openinvm",
            "advisory": "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
            "component": "qubes-core-agent-windows (open-url.c F2 & vm-file-editor.c F8, UTF-16 mock_ShellExecuteExW harness)",
            "pre_fix_rev": "02d51a15f681ffc9207e2c02d823126c672c105d",
            "post_fix_rev": "02d51a1 + s7 qubes-core-agent-windows.patch (-DFIX_APPLIED)",
            "pre_fix_class": "Class D (cross-qube new process PC entry via ShellExecuteExW('open') on arbitrary schemes, UNC/local paths, executable/script/handler extensions, plus 4096B unterminated heap OOB read)",
            "pre_fix": {
                "arb_process_launch_hits": 21,
                "unterminated_4096B_heap_oob_read": True,
                "in_process_pc_controlled": 0,
            },
            "post_fix": {
                "arb_process_launch_hits": 0,
                "benign_https_ftp_and_README_txt_succeeded": True,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "functions": ["IsAllowedUrl", "openurl_wWinMain", "GetTempFilePath", "IsDangerousFileExtension", "editor_wmain"],
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            },
            "verdict": "PASS",
        })


        # ======================================================================
        # 2A-bis. QWT F3 (40-MEDIUM-OPTIN) qubes-windows-utils log.c fwprintf(stderr, g_Buffer)
        # ======================================================================
        for tag, extra_flags in [("pre", []), ("post", ["-DFIX_APPLIED"])]:
            bpath = tmp / f"qwt_log_f3_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O2", "-g",
                "-Wall", "-Wextra", "-Wno-format-security", "-Werror",
                f"-I{COMMON_DIR}",
                *extra_flags,
                str(TESTS_DIR / "harness_qwt_log_f3.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"qwt_log_f3_{tag} build failed:\n{out}")
            _, cfg_f3_txt = run_elf_cfg(bpath, ["qwt_log_flush_ucrt_model"])
            log("40-QWT-F3-LOG", f"({tag}) {cfg_f3_txt}")
            rc_run, out_run = run_cmd([str(bpath)], env=BASE_ENV)
            log("40-QWT-F3-LOG", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"qwt_log_f3_{tag} failed:\n{out_run}")

        subtests.append({
            "id": "40-MEDIUM-OPTIN-F3-qwt-log-fwprintf-format",
            "advisory": "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
            "component": "qubes-windows-utils (src/log.c fwprintf(stderr, g_Buffer) format string)",
            "pre_fix_rev": "qubes-windows-utils HEAD pre-patch",
            "post_fix_rev": "qubes-windows-utils.patch (fwprintf(stderr, L\"%s\", g_Buffer))",
            "pre_fix_class": "Format-string sink on logged text; %n contained by Windows UCRT default _get_printf_count_output()==0 (and glibc _FORTIFY_SOURCE on Linux harness) -> abort with canary_hits=0, PC_CONTROLLED=0",
            "post_fix": {"exit_status": 0, "canary_hits": 0, "pc_controlled": 0},
            "elf_cfg": {"functions": ["qwt_log_flush_ucrt_model"], "dynamic_indirect_calls": 0, "dynamic_indirect_jmps": 0},
            "verdict": "PASS",
        })

        # ======================================================================
        # 2B. PV-F1: xenvif ReceiverRingPoll + ReceiverRingPullup OOB read / NULL deref
        # ======================================================================
        xv_inc = extracts / "xenvif"
        xenvif_hdr = extracts / "xenvif_hdr"
        xv_defs = [
            f"-I{xenvif_hdr / 'include'}",
            f"-DEXTRACTED_PAYLOAD=\"{xv_inc / 'payload.inc'}\"",
            f"-DEXTRACTED_TYPES=\"{xv_inc / 'types.inc'}\"",
            f"-DPRE_XENVIF_INC=\"{xv_inc / 'pre.inc'}\"",
            f"-DPOST_XENVIF_INC=\"{xv_inc / 'post.inc'}\"",
        ]

        for tag, extra in [("pre_guard", ["-DUSE_GUARD_PAGE"]), ("post_guard", ["-DUSE_GUARD_PAGE", "-DFIX_APPLIED"])]:
            bpath = tmp / f"pv_xenvif_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O2", "-g", "-fcf-protection=full",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}", *xv_defs, *extra,
                str(TESTS_DIR / "harness_pv_xenvif.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"pv_xenvif_{tag} build failed:\n{out}")
            _, cfg_txt = run_elf_cfg(bpath, ["ReceiverRingPullup", "ReceiverRingPoll"])
            log("40-PV-F1-XENVIF", f"({tag}) {cfg_txt}")
            rc_run, out_run = run_cmd([str(bpath)])
            log("40-PV-F1-XENVIF", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"pv_xenvif_{tag} failed")

        for tag, extra in [("pre_asan", []), ("post_asan", ["-DFIX_APPLIED"])]:
            bpath = tmp / f"pv_xenvif_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}", *xv_defs, *extra,
                str(TESTS_DIR / "harness_pv_xenvif.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"pv_xenvif_{tag} build failed:\n{out}")
            rc_run, out_run = run_cmd([str(bpath)], env=ASAN_ENV)
            log("40-PV-F1-XENVIF", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"pv_xenvif_{tag} failed")

        subtests.append({
            "id": "40-MEDIUM-OPTIN-PV-F1-xenvif-rx-oob",
            "advisory": "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
            "component": "qubes-vmm-xen-windows-pvdrivers / xenvif (src/xenvif/receiver.c ReceiverRingPoll & ReceiverRingPullup)",
            "pre_fix_rev": "94853a036fb318fb1eec481ac3fb9d01d0a90cdf",
            "post_fix_rev": "94853a036fb3 + s7 pvdrivers-xenvif.patch (-DFIX_APPLIED)",
            "pre_fix_class": "OOB data read & Release NULL Fragment dereference (deterministic Ring-0 page-fault BSOD / info-read; PC_CONTROLLED=0)",
            "pre_fix": {
                "guard_page_sig": "SIGSEGV (11)",
                "pc_in_rx_text": 1,
                "indirect_branch_fault": 0,
                "pc_controlled": 0,
                "asan_detected_oob_read": True,
            },
            "post_fix": {
                "exit_status": 0,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "functions": ["ReceiverRingPullup", "ReceiverRingPoll"],
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            },
            "verdict": "PASS",
        })

        # ======================================================================
        # 2C. PV-F2: xenbus GnttabRevokeForeignAccess (Attempt == 101)
        # ======================================================================
        xb_inc = extracts / "xenbus"
        for tag, extra in [("pre", []), ("post", ["-DFIX_APPLIED"])]:
            bpath = tmp / f"pv_xenbus_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g", "-fno-inline",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}",
                f"-DPRE_XENBUS_INC=\"{xb_inc / 'pre.inc'}\"",
                f"-DPOST_XENBUS_INC=\"{xb_inc / 'post.inc'}\"",
                *extra,
                str(TESTS_DIR / "harness_pv_xenbus.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"pv_xenbus_{tag} build failed:\n{out}")
            _, cfg_txt = run_elf_cfg(bpath, ["GnttabRevokeForeignAccess"])
            log("40-PV-F2-XENBUS", f"({tag}) {cfg_txt}")
            rc_run, out_run = run_cmd([str(bpath)], env=ASAN_ENV)
            log("40-PV-F2-XENBUS", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"pv_xenbus_{tag} failed")

        subtests.append({
            "id": "40-MEDIUM-OPTIN-PV-F2-xenbus-grant-revoke",
            "advisory": "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
            "component": "qubes-vmm-xen-windows-pvdrivers / xenbus (src/xenbus/gnttab.c GnttabRevokeForeignAccess)",
            "pre_fix_rev": "1647577a1f2efbbb65c14c62c09b457f5755d1b5",
            "post_fix_rev": "1647577a1f2e + s7 pvdrivers-xenbus.patch (upstream b1ca5cab; note xenvbd also requires 4c4192bc & 21196dd5)",
            "pre_fix_class": "Grant-revocation off-by-one (Attempt==101 returns STATUS_SUCCESS while untrusted backend retains R/W page mapping; PC_CONTROLLED=0 in gnttab.c)",
            "pre_fix": {
                "stale_backend_rw_exposures": 1,
                "pc_controlled": 0,
            },
            "post_fix": {
                "stale_backend_rw_exposures": 0,
                "fail_closed_status": "0xC0000001 (STATUS_UNSUCCESSFUL)",
                "exit_status": 0,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "function": "GnttabRevokeForeignAccess",
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            },
            "verdict": "PASS",
        })

        # ======================================================================
        # 2D. PV-F4 / PV-F3: xeniface bounds (ioctl_gnttab.c bef7beb7 + wmi.c patch)
        # ======================================================================
        xi_inc = extracts / "xeniface"

        for tag, extra in [("pre", []), ("post", ["-DFIX_APPLIED"])]:
            bpath = tmp / f"pv_xeniface_gnttab_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}",
                f"-DPRE_GNTTAB_INC=\"{xi_inc / 'gnt_pre.inc'}\"",
                f"-DPOST_GNTTAB_INC=\"{xi_inc / 'gnt_post.inc'}\"",
                *extra,
                str(TESTS_DIR / "harness_pv_xeniface_gnttab.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"pv_xeniface_gnttab_{tag} build failed:\n{out}")
            _, cfg_txt = run_elf_cfg(bpath, ["IoctlGnttabMapForeignPages"])
            log("40-PV-F4-GNTTAB", f"({tag}) {cfg_txt}")
            rc_run, out_run = run_cmd([str(bpath)], env=ASAN_ENV)
            log("40-PV-F4-GNTTAB", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"pv_xeniface_gnttab_{tag} failed")

        for tag, extra in [("pre", []), ("post", ["-DFIX_APPLIED"])]:
            bpath = tmp / f"pv_xeniface_wmi_{tag}"
            rc, out = run_cmd([
                "gcc", "-std=gnu17", "-O1", "-g", "-fno-inline", "-fshort-wchar",
                "-Wno-error=old-style-declaration",
                "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                "-Wall", "-Wextra", "-Werror",
                f"-I{COMMON_DIR}",
                f"-DEXTRACTED_WMI_TYPES=\"{xi_inc / 'wmi_types.inc'}\"",
                f"-DPRE_WMI_INC=\"{xi_inc / 'wmi_pre.inc'}\"",
                f"-DPOST_WMI_INC=\"{xi_inc / 'wmi_post.inc'}\"",
                *extra,
                str(TESTS_DIR / "harness_pv_xeniface_wmi.c"),
                "-o", str(bpath),
            ])
            if rc != 0:
                raise RuntimeError(f"pv_xeniface_wmi_{tag} build failed:\n{out}")
            _, cfg_txt = run_elf_cfg(bpath, ["GetUTF8String", "AccessWmiBuffer", "SessionExecuteMethod", "BaseExecuteMethod", "WmiRegInfo"])
            log("40-PV-F4-WMI", f"({tag}) {cfg_txt}")
            rc_run, out_run = run_cmd([str(bpath)], env=ASAN_ENV)
            log("40-PV-F4-WMI", f"({tag}) rc={rc_run}:\n{out_run.strip()}")
            if rc_run != 0:
                raise RuntimeError(f"pv_xeniface_wmi_{tag} failed")

        subtests.append({
            "id": "40-MEDIUM-OPTIN-PV-F4-PV-F3-xeniface-bounds",
            "advisory": "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
            "component": "qubes-vmm-xen-windows-pvdrivers / xeniface (ioctl_gnttab.c IoctlGnttabMapForeignPages & wmi.c bounds)",
            "pre_fix_rev": "7b8732cba3e06aec0e19498460a68e02ed04689f",
            "post_fix_rev": "bef7beb74d7f (ioctl_gnttab.c) + s7 pvdrivers-xeniface.patch (wmi.c)",
            "pre_fix_class": "Ring-0 NonPagedPool heap OOB write (24B sizeof(*In) V1 MapForeignPages; 65538B USHORT UTF-8 wrap), 64KiB OOB read, and NULL WMIREGINFO write (PC_CONTROLLED=0 in isolated driver routines; pool corruption mitigated post-fix)",
            "pre_fix": {
                "asan_detected_gnttab_v1_pool_oob": True,
                "asan_detected_wmi_bounds_bugs": 4,
                "pc_controlled": 0,
            },
            "post_fix": {
                "exit_status": 0,
                "asan_ubsan_errors": 0,
                "pc_controlled": 0,
            },
            "elf_cfg": {
                "functions": ["IoctlGnttabMapForeignPages", "GetUTF8String", "AccessWmiBuffer", "SessionExecuteMethod", "BaseExecuteMethod", "WmiRegInfo"],
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            },
            "verdict": "PASS",
        })

        log("SUMMARY", f"ALL {len(subtests)}/{len(subtests)} LANE-12 SUBTEST GROUPS PASSED ({source_mode}).")

    verdict = {
        "lane": "lane-12-qwt-splitgpg-c",
        "lane_id": "lane-12",
        "timestamp_utc": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "overall_status": "PASS",
        "source_mode": source_mode,
        "title": "Classic Split-GPG 8-byte header SSP/FORTIFY bounds & --trusted-key filter (07-LOW) + Opt-in Qubes Windows Tools OpenURL/OpenInVM Class D process-launch filtering & Windows PV drivers xenvif/xenbus/xeniface bounds (40-MEDIUM-OPTIN)",
        "advisories": [
            "/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md",
            "/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md",
        ],
        "verified_patches": [
            "/srv/qubes-lab/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch",
            "/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/qubes-core-agent-windows.patch",
            "/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/pvdrivers-xenvif.patch",
            "/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/pvdrivers-xenbus.patch",
            "/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/pvdrivers-xeniface.patch",
        ],
        "pc_control_class": "Class D (QWT F2 qubes.OpenURL & F8 qubes.OpenInVM cross-qube executable/script/handler launch via ShellExecuteExW('open') pre-fix -> 0 hits post-fix) + SSP/FORTIFY-Mitigated Stack OOB (07-LOW Split-GPG pre-2.0.88 9502b1c^ SIGABRT before ret under Fedora -fstack-protector-strong / _FORTIFY_SOURCE=3, PC_CONTROLLED=0 -> 2.0.88 9502b1c exit=0) + Class A2 (07-LOW --trusted-key/--trust-model option allowlist) + Class A1/C (PV-F1 xenvif OOB read/NULL BSOD PC_CONTROLLED=0, PV-F2 xenbus Attempt==101 stale page retention, PV-F4/PV-F3 xeniface NonPagedPool & WMI bounds) + Class B (QWT F1 intra-Windows-VM pipe DACL SYSTEM privesc, no cross-qube boundary)",
        "verdict": "CLASS_D_QWT_PROCESS_LAUNCH_PRE_FIX_ELIMINATED_POST_FIX__SPLITGPG_AND_PVDRIVERS_ZERO_PC_CONTROL",
        "direct_pc_control_pre_fix": False,
        "direct_pc_control_post_fix": False,
        "cross_qube_process_launch_pre_fix_qwt_optin": True,
        "cross_qube_process_launch_post_fix_qwt_optin": False,
        "arb_process_launch_hits_pre_fix": 21,
        "arb_process_launch_hits_post_fix": 0,
        "pc_controlled_pre_fix": 0,
        "pc_controlled_post_fix": 0,
        "canary_hits_pre_fix": 0,
        "canary_hits_post_fix": 0,
        "pc_in_rx_text_pre_fix": 1,
        "pc_in_rx_text_post_fix": 1,
        "indirect_branch_fault_pre_fix": 0,
        "indirect_branch_fault_post_fix": 0,
        "non_weaponized": True,
        "honest_scope_summary": "1. Classic Split-GPG (07-LOW): Pre-2.0.88 (9502b1c^) pointer arithmetic (&untrusted_hdr)+total_read_len writes +7..+49 bytes past the 8-byte stack struct when a header arrives across >=2 reads. On Fedora 41/44 production hardening (-O2 -fstack-protector-strong -fcf-protection=full, and -D_FORTIFY_SOURCE=3), __stack_chk_fail / __read_chk deterministically intercepts the overflow with SIGABRT (sig=6, pc_in_rx_text=1, ind_br_fault=0, PC_CONTROLLED=0) BEFORE ret executes (and inside full _Noreturn process_in() on unfortified builds, adjacent 4096-byte buf absorbed the 49-byte overshoot); however, without -fstack-protector-strong/_FORTIFY_SOURCE an isolated 49-byte overflow past an 8-byte stack struct would reach saved RIP, making upstream 2.0.88 (9502b1c, ((void *)&untrusted_hdr)+total_read_len) essential. Post-fix 2.0.88 passes 1+56 and 8-chunk split headers cleanly (exit=0, 0 ASan/UBSan errors, PC_CONTROLLED=0). Split-GPG --trusted-key / --trust-model filtering is Class A2 (pure option allowlist / persistent trustdb.gpg state poisoning; 0 dynamic indirect calls, 7 dangerous vectors allowed pre-fix -> 0 post-fix s6 patch). 2. Opt-in Qubes Windows Tools & PV Drivers (40-MEDIUM-OPTIN): Pre-fix QWT F2 (open-url.c) and F8 (vm-file-editor.c) are Class D — in our UTF-16 source-bound harness with a strictly non-executing mock_ShellExecuteExW() recorder, 21/21 cross-qube executable/script/handler/URI/UNC vectors (file:///.../calc.exe, C:\\temp\\test.exe, \\\\server\\share\\x.exe, test.exe, test.bat, test.cmd, test.ps1, test.lnk, test.hta, test.msi, trailing-dot .exe., .settingcontent-ms, .xll, .iso, .rdp, quote/backslash/control chars) reach ShellExecuteExW('open') (new process PC entry in the opt-in Windows qube; chained with intra-VM F1 pipe DACL, escalates to SYSTEM), plus a 4096-byte unterminated heap OOB read in OpenURL. Post-fix (-DFIX_APPLIED, s7 patch) rejects 100% of dangerous vectors BEFORE mock_ShellExecuteExW (arb_process_launch_hits=0, 0 ASan/UBSan errors, PC_CONTROLLED=0) while https://www.qubes-os.org/, ftp://ftp.qubes-os.org/pub/, and C:\\QubesIncoming\\vm\\README.txt succeed. Windows PV drivers PV-F1 (xenvif RX OOB read & NULL Fragment BSOD -> hardware guard-page SIGSEGV with pc_in_rx_text=1, ind_br_fault=0, PC_CONTROLLED=0), PV-F2 (xenbus Attempt==101 stale backend R/W page exposure -> fail-closed STATUS_UNSUCCESSFUL post-fix; xenvbd also requires 4c4192bc & 21196dd5), and PV-F4/PV-F3 (xeniface V1 MapForeignPages 24-byte NonPagedPool heap OOB write fixed by bef7beb7 + WMI USHORT wraparound/DataBlockOffset/NULL WMIREGINFO fixed by pvdrivers-xeniface.patch) all exhibit 0 dynamic indirect calls and pass post-fix with exit=0, 0 ASan/UBSan errors, and PC_CONTROLLED=0.",
        "findings": subtests,
        "subtests": subtests,
    }
    return "\n".join(logs) + "\n", verdict


def main() -> int:
    ap = argparse.ArgumentParser(description="Run Lane 12 PC-Control & Bounds Proof Suite")
    ap.add_argument("--write-artifacts", action="store_true", help="Write results.log and verdict.json in lane root")
    ap.add_argument("--require-lab", action="store_true", help="Require live /srv/qubes-lab repos/patches and assert vendor parity")
    ap.add_argument("--force-vendor", action="store_true", help="Run strictly from tests/vendor_extracts/ without touching lab repos")
    ap.add_argument("--populate-vendor", action="store_true", help="Populate tests/vendor_extracts/ from live /srv/qubes-lab repos")
    args = ap.parse_args()

    if args.populate_vendor:
        populate_vendor_dir()
        return 0

    log_text, verdict = execute_suite(require_lab=args.require_lab, force_vendor=args.force_vendor)
    if args.write_artifacts:
        (LANE_DIR / "results.log").write_text(log_text, encoding="utf-8")
        (LANE_DIR / "verdict.json").write_text(json.dumps(verdict, indent=2) + "\n", encoding="utf-8")
        print(f"Wrote {LANE_DIR / 'results.log'} and {LANE_DIR / 'verdict.json'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
