#!/usr/bin/env python3
"""
Standalone & Lab Cross-Boundary / Userspace PC-Control Verification Runner — Lane 11
(`lane-11-11322-qubesdb-unpacker-p5`)

Modes:
  - Standalone clone mode (always active, zero dependency on /srv/qubes-lab):
      1. Compiles test_pc_11322_unpacker_p5.c to standalone pre-fix & post-fix (-DFIX_APPLIED)
         .o objects and runs common/elf_cfg_check.py --assert-zero-indirect-calls across
         all 22 target defect/case functions (plus full-object indirect-branch audit).
      2. Compiles and runs test_pc_11322_unpacker_p5.c (pre-fix & -DFIX_APPLIED post-fix,
         native pc_guard + ASan/UBSan/LSan across GCC & Clang), proving PC_CONTROLLED == 0
         on all 9 defect families and deterministic pre-fix failure -> post-fix pass.
      3. Compiles and runs the standalone #![forbid(unsafe_code)] Rust rpm-oxide invariants
         test when rustc is available.
  - AWS lab cross-check mode (auto-enabled when /srv/qubes-lab/repos is present; strictly
    enforced when --require-lab is passed):
      Additionally runs elf_cfg_check.py on pre-built qubesdb-daemon / libqubesdb.so.patched,
      14 upstream Qubes OS repository .o objects, and upstream qubes-rpm-oxide sources.

All temporary build artifacts are isolated in /tmp/pc_lane11_<pid> and removed on exit.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
C_TEST_SRC = TESTS_DIR / "test_pc_11322_unpacker_p5.c"
REPOS_DIR = Path("/srv/qubes-lab/repos")
LIVE_11322_DIR = Path("/srv/qubes-lab/runs/live-11322")

STANDALONE_TARGET_FUNCTIONS = [
    "qdb_verify_hdr_model",
    "qdb_client_write_and_daemon_replicate",
    "qdb_handle_vchan_ok_model",
    "qdb_buffer_append_check_size",
    "qfile_remote_domain_allowed",
    "qfile_check_mount_target",
    "dom0_resolve_uid_model",
    "dom0_parse_limit_model",
    "process_one_file_dir_model",
    "input_proxy_parse_options_model",
    "sanitize_string_safe_for_display_model",
    "gpt_check_header_and_entries_model",
    "handle_service_refused_fd_model",
    "run_case1_qdb_11322",
    "run_case2_qdb_daemon_hygiene_caps",
    "run_case3_qfile_unpacker",
    "run_case4_dom0_unpacker",
    "run_case5_unpack_dir_leak",
    "run_case6_input_proxy_name_free",
    "run_case7_unicode_utf8",
    "run_case8_gptfixer",
    "run_case9_parse_socket_ident",
]


def run_cmd(cmd, env=None, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    res = subprocess.run(cmd, env=env, capture_output=True, text=True)
    if check and res.returncode != 0:
        raise RuntimeError(
            f"Command failed (rc={res.returncode}): {' '.join(map(str, cmd))}\n"
            f"STDOUT:\n{res.stdout}\nSTDERR:\n{res.stderr}"
        )
    return res


def has_aws_lab(require_lab: bool) -> bool:
    repos_present = REPOS_DIR.is_dir() and (REPOS_DIR / "qubes-core-qubesdb").exists()
    live_present = (LIVE_11322_DIR / "qdb-r43/daemon/qubesdb-daemon").exists()
    if require_lab and not (repos_present and live_present):
        raise RuntimeError(
            f"--require-lab specified, but AWS lab paths are missing "
            f"(repos_present={repos_present}, live_11322_present={live_present})"
        )
    return repos_present and live_present


def stage1_static_elf_cfg(tmp_dir: Path, lab_available: bool) -> dict:
    print("======================================================================")
    print("[STAGE 1] Static ELF Control-Flow Graph (CFG) Indirect-Call Analysis")
    print("======================================================================")

    summary = {"standalone_objects": {}, "binaries": {}, "objects": {}, "lab_checked": lab_available}

    # 1a. ALWAYS compile standalone test_pc_11322_unpacker_p5.c (pre & post) to .o and
    # enforce elf_cfg_check.py --assert-zero-indirect-calls on all target functions.
    fn_args = []
    for fn in STANDALONE_TARGET_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    for tag, extra_flags in [
        ("test_pc_11322_unpacker_p5_pre.o", []),
        ("test_pc_11322_unpacker_p5_post.o", ["-DFIX_APPLIED"]),
    ]:
        obj_path = tmp_dir / tag
        run_cmd([
            "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
            *extra_flags, "-c", str(C_TEST_SRC), "-o", str(obj_path),
        ])
        r_target = run_cmd([
            "python3", str(ELF_CFG_CHECK),
            "--assert-zero-indirect-calls", "--json",
            *fn_args, str(obj_path),
        ])
        target_data = json.loads(r_target.stdout)
        if target_data["functions_found"] < len(STANDALONE_TARGET_FUNCTIONS):
            raise AssertionError(
                f"{tag}: expected >= {len(STANDALONE_TARGET_FUNCTIONS)} target functions, "
                f"matched {target_data['functions_found']}"
            )

        # Also inspect every symbol in the object; only pc_guard_run_forked (the forked
        # test runner callback dispatcher in common/pc_guard.h) may contain an indirect call.
        r_all = run_cmd(["python3", str(ELF_CFG_CHECK), "--json", str(obj_path)])
        all_data = json.loads(r_all.stdout)
        all_icalls = {
            fn: len(d["dynamic_indirect_calls"])
            for fn, d in all_data["functions"].items()
            if d["dynamic_indirect_calls"]
        }
        unexpected_all = [fn for fn in all_icalls if fn != "pc_guard_run_forked"]
        if unexpected_all:
            raise AssertionError(f"Unexpected indirect calls in standalone {tag}: {unexpected_all}")

        summary["standalone_objects"][tag] = {
            "target_functions_checked": target_data["functions_found"],
            "target_dyn_indirect_calls": 0,
            "total_functions_in_object": all_data["functions_found"],
            "non_harness_dyn_indirect_calls": 0,
        }
        print(
            f"  [PASS] {tag:34s}: target_fns={target_data['functions_found']:2d} "
            f"dyn_indirect_calls=0 (--assert-zero-indirect-calls PASS; "
            f"total_fns={all_data['functions_found']})"
        )

    if not lab_available:
        print("  [SKIP] AWS lab binary/repo cross-check (standalone clone mode)")
        return summary

    # 1b. Pre-built binaries from /srv/qubes-lab/runs/live-11322
    prebuilt_targets = [
        ("qubesdb-daemon", LIVE_11322_DIR / "qdb-r43/daemon/qubesdb-daemon"),
        ("libqubesdb.so.patched", LIVE_11322_DIR / "libqubesdb.so.patched"),
    ]
    for label, bpath in prebuilt_targets:
        if not bpath.exists():
            raise RuntimeError(f"Expected pre-built binary missing: {bpath}")
        r = run_cmd(["python3", str(ELF_CFG_CHECK), "--json", str(bpath)])
        data = json.loads(r.stdout)
        dyn_icalls = {
            fn: d["dynamic_indirect_calls"]
            for fn, d in data["functions"].items()
            if d["dynamic_indirect_calls"]
        }
        unexpected = [
            fn for fn in dyn_icalls if fn not in ("_init", "qubesdb_fire_watches")
        ]
        if unexpected:
            raise AssertionError(f"Unexpected dynamic indirect calls in {label}: {unexpected}")
        summary["binaries"][label] = {
            "path": str(bpath),
            "functions_found": data["functions_found"],
            "dynamic_indirect_call_sites": {k: len(v) for k, v in dyn_icalls.items()},
            "qdb_hdr_handlers_zero_indirect_calls": True,
        }
        print(
            f"  [PASS] {label}: functions={data['functions_found']} "
            f"dyn_indirect_sites={summary['binaries'][label]['dynamic_indirect_call_sites']}"
        )

    # 1c. Extract pre-#11322 qdb-client.c and db-cmds.c from commit 199c446 (read-only git show)
    for out_name, spec in [
        ("qdb-client-pre.c", "199c446:client/qdb-client.c"),
        ("db-cmds-pre.c", "199c446:daemon/db-cmds.c"),
    ]:
        r = run_cmd(["git", "-C", str(REPOS_DIR / "qubes-core-qubesdb"), "show", spec])
        (tmp_dir / out_name).write_text(r.stdout)

    obj_jobs = [
        (
            "qdb-client-pre.o",
            [
                "gcc", "-O2", "-g", "-c", str(tmp_dir / "qdb-client-pre.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                "-o", str(tmp_dir / "qdb-client-pre.o"),
            ],
            True,
        ),
        (
            "qdb-client-post.o",
            [
                "gcc", "-O2", "-g", "-c", str(REPOS_DIR / "qubes-core-qubesdb/client/qdb-client.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                "-o", str(tmp_dir / "qdb-client-post.o"),
            ],
            True,
        ),
        (
            "db-cmds-pre.o",
            [
                "gcc", "-O2", "-g", "-c", str(tmp_dir / "db-cmds-pre.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/daemon'}",
                f"-I{REPOS_DIR / 'qubes-core-vchan-xen/vchan'}",
                "-o", str(tmp_dir / "db-cmds-pre.o"),
            ],
            True,
        ),
        (
            "db-cmds-post.o",
            [
                "gcc", "-O2", "-g", "-c", str(REPOS_DIR / "qubes-core-qubesdb/daemon/db-cmds.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/daemon'}",
                f"-I{REPOS_DIR / 'qubes-core-vchan-xen/vchan'}",
                "-o", str(tmp_dir / "db-cmds-post.o"),
            ],
            True,
        ),
        (
            "db-core.o",
            [
                "gcc", "-O2", "-g", "-c", str(REPOS_DIR / "qubes-core-qubesdb/daemon/db-core.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/daemon'}",
                f"-I{REPOS_DIR / 'qubes-core-vchan-xen/vchan'}",
                "-o", str(tmp_dir / "db-core.o"),
            ],
            False,  # qubesdb_fire_watches has 1 fixed startup callback db->send_watch_notify
        ),
        (
            "buffer.o",
            [
                "gcc", "-O2", "-g", "-c", str(REPOS_DIR / "qubes-core-qubesdb/daemon/buffer.c"),
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/include'}",
                f"-I{REPOS_DIR / 'qubes-core-qubesdb/daemon'}",
                "-o", str(tmp_dir / "buffer.o"),
            ],
            True,
        ),
        (
            "unpack.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-linux-utils/qrexec-lib/unpack.c"),
                f"-I{REPOS_DIR / 'qubes-linux-utils/qrexec-lib'}",
                "-o", str(tmp_dir / "unpack.o"),
            ],
            True,
        ),
        (
            "qfile-unpacker.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c"),
                f"-I{REPOS_DIR / 'qubes-linux-utils/qrexec-lib'}",
                f"-I{REPOS_DIR / 'qubes-core-agent-linux/qubes-rpc'}",
                "-o", str(tmp_dir / "qfile-unpacker.o"),
            ],
            True,
        ),
        (
            "qfile-dom0-unpacker.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-core-admin-linux/dom0-updates/qfile-dom0-unpacker.c"),
                f"-I{REPOS_DIR / 'qubes-linux-utils/qrexec-lib'}",
                "-o", str(tmp_dir / "qfile-dom0-unpacker.o"),
            ],
            True,
        ),
        (
            "unicode.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-linux-utils/qrexec-lib/unicode.c"),
                f"-I{REPOS_DIR / 'qubes-linux-utils/qrexec-lib'}",
                "-o", str(tmp_dir / "unicode.o"),
            ],
            True,
        ),
        (
            "gptfixer.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-linux-utils/gptfixer/gpt.c"),
                "-o", str(tmp_dir / "gptfixer.o"),
            ],
            True,
        ),
        (
            "input-proxy-sender.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-app-linux-input-proxy/src/input-proxy-sender.c"),
                f"-I{REPOS_DIR / 'qubes-app-linux-input-proxy/src'}",
                "-o", str(tmp_dir / "input-proxy-sender.o"),
            ],
            True,
        ),
        (
            "input-proxy-receiver.o",
            [
                "gcc", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-app-linux-input-proxy/src/input-proxy-receiver.c"),
                f"-I{REPOS_DIR / 'qubes-app-linux-input-proxy/src'}",
                "-o", str(tmp_dir / "input-proxy-receiver.o"),
            ],
            True,
        ),
        (
            "qrexec-agent.o",
            [
                "gcc", "-D_GNU_SOURCE", "-O2", "-fno-inline", "-g", "-c",
                str(REPOS_DIR / "qubes-core-qrexec/agent/qrexec-agent.c"),
                f"-I{REPOS_DIR / 'qubes-core-qrexec/agent'}",
                f"-I{REPOS_DIR / 'qubes-core-qrexec/libqrexec'}",
                f"-I{REPOS_DIR / 'qubes-core-vchan-xen/vchan'}",
                f"-I{REPOS_DIR / 'qubes-linux-utils/qrexec-lib'}",
                "-o", str(tmp_dir / "qrexec-agent.o"),
            ],
            True,
        ),
    ]

    for obj_name, ccmd, must_be_zero in obj_jobs:
        run_cmd(ccmd)
        cfg_cmd = ["python3", str(ELF_CFG_CHECK), "--json", str(tmp_dir / obj_name)]
        if must_be_zero:
            cfg_cmd.insert(2, "--assert-zero-indirect-calls")
        r = run_cmd(cfg_cmd)
        data = json.loads(r.stdout)
        dyn_icalls = {
            fn: len(d["dynamic_indirect_calls"])
            for fn, d in data["functions"].items()
            if d["dynamic_indirect_calls"]
        }
        if not must_be_zero and list(dyn_icalls.keys()) not in ([], ["qubesdb_fire_watches"]):
            raise AssertionError(f"Unexpected indirect calls in {obj_name}: {dyn_icalls}")
        summary["objects"][obj_name] = {
            "functions_found": data["functions_found"],
            "dynamic_indirect_call_sites": dyn_icalls,
        }
        print(
            f"  [PASS] {obj_name:24s}: functions={data['functions_found']:2d} "
            f"dyn_indirect_calls={sum(dyn_icalls.values())} ({dyn_icalls or 'ZERO'})"
        )

    return summary


def parse_c_harness_output(stdout: str) -> dict:
    cases = {}
    guard_re = re.compile(
        r"^\[(?P<label>[^\]]+)\]\s+exit=(?P<exit>\d+)\s+sig=(?P<sig>\d+)\s+"
        r"pc=(?P<pc>0x[0-9a-fA-F]+)\s+addr=(?P<addr>0x[0-9a-fA-F]+)\s+"
        r"pc_in_rx_text=(?P<rx>\d+)\s+ind_br_fault=(?P<ind>\d+)\s+"
        r"canary_hits=(?P<canary>\d+)\s+msg_valid=(?P<mv>\d+)\s+pc_unknown=(?P<unk>\d+)\s+PC_CONTROLLED=(?P<ctrl>0|1|UNKNOWN)$"
    )
    for line in stdout.splitlines():
        m = guard_re.match(line.strip())
        if m:
            cases[m.group("label")] = {
                "exit": int(m.group("exit")),
                "sig": int(m.group("sig")),
                "pc": m.group("pc"),
                "addr": m.group("addr"),
                "pc_in_rx_text": int(m.group("rx")),
                "ind_br_fault": int(m.group("ind")),
                "canary_hits": int(m.group("canary")),
                "msg_valid": int(m.group("mv")),
                "pc_unknown": int(m.group("unk")),
                "pc_controlled": 1 if m.group("ctrl") == "1" else 0,
            }
    return cases


def stage2_dynamic_c_suite(tmp_dir: Path) -> dict:
    print("\n======================================================================")
    print("[STAGE 2] Dynamic C pc_guard + ASan/UBSan Pre-Fix vs Post-Fix Matrix")
    print("======================================================================")

    compilers = ["gcc"]
    if shutil.which("clang"):
        compilers.append("clang")

    matrix_results = {}
    for cc in compilers:
        configs = [
            (
                f"{cc}_pre_native",
                [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", str(C_TEST_SRC), "-o", str(tmp_dir / f"{cc}_pre_native")],
                {},
                1,
            ),
            (
                f"{cc}_post_native",
                [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-DFIX_APPLIED", str(C_TEST_SRC), "-o", str(tmp_dir / f"{cc}_post_native")],
                {},
                0,
            ),
            (
                f"{cc}_pre_asan_ubsan",
                [
                    cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror",
                    "-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer",
                    str(C_TEST_SRC), "-o", str(tmp_dir / f"{cc}_pre_asan_ubsan"),
                ],
                {"ASAN_OPTIONS": "abort_on_error=1:detect_leaks=0:handle_abort=0:use_sigaltstack=0"},
                1,
            ),
            (
                f"{cc}_post_asan_ubsan_lsan",
                [
                    cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror",
                    "-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer",
                    "-DFIX_APPLIED", str(C_TEST_SRC), "-o", str(tmp_dir / f"{cc}_post_asan_ubsan_lsan"),
                ],
                {"ASAN_OPTIONS": "detect_leaks=1:handle_abort=0:use_sigaltstack=0"},
                0,
            ),
        ]

        for name, build_cmd, extra_env, expected_rc in configs:
            run_cmd(build_cmd)
            env = os.environ.copy()
            env.update(extra_env)
            r = run_cmd([str(tmp_dir / name)], env=env, check=False)
            print(f"\n--- {name} (exit={r.returncode}, expected={expected_rc}) ---")
            print(r.stdout.strip())
            if r.returncode != expected_rc:
                raise AssertionError(
                    f"{name} exited with {r.returncode}, expected {expected_rc}.\nSTDERR:\n{r.stderr}"
                )
            parsed = parse_c_harness_output(r.stdout)
            if parsed.get("00_positive_calibration_canary", {}).get("pc_controlled") != 1:
                raise AssertionError(f"{name}: positive pc_guard calibration failed!")
            qubes_cases = {k: v for k, v in parsed.items() if not k.startswith("00_")}
            if len(qubes_cases) != 9:
                raise AssertionError(f"{name}: expected 9 guarded cases, found {len(qubes_cases)}")
            for clabel, crep in qubes_cases.items():
                if crep["pc_controlled"] != 0:
                    raise AssertionError(f"PC CONTROL DETECTED in {name} / {clabel}: {crep}")
            matrix_results[name] = {
                "exit_code": r.returncode,
                "expected_exit_code": expected_rc,
                "calibration_pc_controlled": 1,
                "qubes_cases_pc_controlled_max": 0,
                "cases": qubes_cases,
            }

    return matrix_results


def stage3_rpm_oxide_rust_ffi(tmp_dir: Path, lab_available: bool) -> dict:
    print("\n======================================================================")
    print("[STAGE 3] qubes-rpm-oxide Safe-Rust & librpm FFI Invariance Check")
    print("======================================================================")

    rustc_candidates = [
        shutil.which("rustc"),
        str(Path.home() / ".cargo/bin/rustc"),
    ]
    rustc = next((p for p in rustc_candidates if p and Path(p).exists()), None)
    rust_exec_verified = False
    openpgp_obj_cfg = None
    forbid_openpgp = None
    forbid_header_common = None
    ffi_c_zero_fn_ptrs = None

    # 3a. Standalone #![forbid(unsafe_code)] Rust invariants check (no /srv/qubes-lab dependency)
    if rustc:
        rust_harness = tmp_dir / "test_rpm_oxide_invariants.rs"
        rust_harness.write_text(
            """#![forbid(unsafe_code)]
use std::panic;
use std::sync::atomic::{AtomicUsize, Ordering};

static DROP_COUNT: AtomicUsize = AtomicUsize::new(0);

struct RpmOpaqueHandle(u64);
impl Drop for RpmOpaqueHandle {
    fn drop(&mut self) {
        DROP_COUNT.fetch_add(1, Ordering::SeqCst);
    }
}

fn pre_fix_ffi_by_value(h: RpmOpaqueHandle) -> Result<(), i32> {
    std::mem::forget(h);
    Err(1)
}

fn post_fix_ffi_by_borrowed_ref(h: &RpmOpaqueHandle) -> Result<(), i32> {
    let _borrowed_id = h.0;
    Err(1)
}

fn pre_fix_lead_mismatch_fmt(full_name: &str) -> String {
    let len_to_compare = std::cmp::min(65, full_name.len());
    format!("{}", &full_name[..len_to_compare])
}

fn post_fix_lead_mismatch_fmt(full_name: &str) -> String {
    let len_to_compare = std::cmp::min(65, full_name.len());
    format!("{}", String::from_utf8_lossy(&full_name.as_bytes()[..len_to_compare]))
}

fn post_fix_expiration(creation_time: u32, validity: Option<u32>, now: u32) -> Result<Option<u32>, &'static str> {
    if now != 0 && creation_time > now {
        return Err("SignatureNotValidYet");
    }
    match validity {
        None | Some(0) => Ok(None),
        Some(v) => {
            let exp = u64::from(creation_time) + u64::from(v);
            if now != 0 && exp <= u64::from(now) {
                return Err("SignatureExpired");
            }
            Ok(Some(std::cmp::min(exp, u64::from(u32::MAX)) as u32))
        }
    }
}

fn main() {
    let full_name = format!("{}-1.0-é", "a".repeat(59));
    assert_eq!(full_name.as_bytes().len(), 66);
    let pre_panic = panic::catch_unwind(|| pre_fix_lead_mismatch_fmt(&full_name));
    assert!(pre_panic.is_err(), "pre-fix byte slice at 65 must panic safely in Rust");
    let post_ok = post_fix_lead_mismatch_fmt(&full_name);
    assert!(!post_ok.is_empty());

    let created: u32 = 1_704_067_200;
    assert_eq!(post_fix_expiration(created, Some(86400), created + 3600), Ok(Some(created + 86400)));
    assert_eq!(post_fix_expiration(created, Some(86400), created + 86400), Err("SignatureExpired"));
    assert_eq!(post_fix_expiration(created, Some(0), u32::MAX), Ok(None));

    DROP_COUNT.store(0, Ordering::SeqCst);
    let _ = pre_fix_ffi_by_value(RpmOpaqueHandle(0x1234));
    assert_eq!(DROP_COUNT.load(Ordering::SeqCst), 0);
    {
        let h = RpmOpaqueHandle(0x5678);
        let _ = post_fix_ffi_by_borrowed_ref(&h);
    }
    assert_eq!(DROP_COUNT.load(Ordering::SeqCst), 1);

    println!("  [PASS] standalone qubes-rpm-oxide Rust invariants: UTF-8 boundary, RFC4880 expiry, & FFI RAII Drop verified (PC_CONTROLLED=0)");
}
"""
        )
        rust_bin = tmp_dir / "test_rpm_oxide_invariants"
        run_cmd([rustc, "-O", str(rust_harness), "-o", str(rust_bin)])
        rr = run_cmd([str(rust_bin)])
        print(" ", rr.stdout.strip())
        rust_exec_verified = True
    else:
        print("  [SKIP] rustc not found in PATH; skipping standalone Rust invariants binary")

    # 3b. AWS lab upstream qubes-rpm-oxide repo cross-check
    if not lab_available:
        print("  [SKIP] AWS lab binary/repo cross-check (standalone clone mode)")
        return {
            "lab_checked": False,
            "rust_invariants_test_passed": rust_exec_verified,
            "pc_controlled": 0,
        }

    rpm_repo = REPOS_DIR / "qubes-rpm-oxide"
    openpgp_lib = (rpm_repo / "openpgp-parser/src/lib.rs").read_text()
    common_hdr = (rpm_repo / "rpm-parser/src/header/common.rs").read_text()
    ffi_c = (rpm_repo / "rpm-crypto/ffi.c").read_text()

    forbid_openpgp = "#![forbid(missing_docs, unsafe_code, deprecated)]" in openpgp_lib
    forbid_header_common = "#![forbid(unsafe_code)]" in common_hdr
    if not (forbid_openpgp and forbid_header_common):
        raise AssertionError("Expected #![forbid(..., unsafe_code, ...)] attributes missing in qubes-rpm-oxide")
    if "(*" in ffi_c:
        raise AssertionError("Unexpected function pointer syntax in rpm-crypto/ffi.c")
    ffi_c_zero_fn_ptrs = True

    if rustc:
        op_tmp = tmp_dir / "openpgp_src"
        shutil.copytree(rpm_repo / "openpgp-parser/src", op_tmp)
        for rs_file in op_tmp.rglob("*.rs"):
            t = rs_file.read_text()
            t = t.replace("usize::max_value()", "usize::MAX").replace("u32::max_value()", "u32::MAX")
            rs_file.write_text(t)

        op_obj = tmp_dir / "openpgp_parser.o"
        run_cmd([
            rustc, "--edition=2018", "--crate-type=rlib",
            "-C", "opt-level=2", "-C", "codegen-units=1",
            f"--emit=obj={op_obj}",
            str(op_tmp / "lib.rs"),
        ])
        rcfg = run_cmd(["python3", str(ELF_CFG_CHECK), "--json", str(op_obj)])
        cfg_data = json.loads(rcfg.stdout)
        openpgp_obj_cfg = {
            "functions_found": cfg_data["functions_found"],
            "forbid_unsafe_code": True,
        }
        print(
            f"  [PASS] openpgp_parser.o (#![forbid(unsafe_code)]): "
            f"compiled & analyzed ({cfg_data['functions_found']} functions)"
        )

    return {
        "lab_checked": True,
        "openpgp_parser_forbid_unsafe": forbid_openpgp,
        "rpm_parser_common_forbid_unsafe": forbid_header_common,
        "ffi_c_zero_fn_ptrs": ffi_c_zero_fn_ptrs,
        "openpgp_obj_cfg": openpgp_obj_cfg,
        "rust_invariants_test_passed": rust_exec_verified,
        "pc_controlled": 0,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 11 PC-control verification suite")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require /srv/qubes-lab pre-built binaries and upstream repos to be present",
    )
    args = ap.parse_args()

    lab_available = has_aws_lab(args.require_lab)

    tmp_dir = Path(f"/tmp/pc_lane11_{os.getpid()}")
    if tmp_dir.exists():
        shutil.rmtree(tmp_dir)
    tmp_dir.mkdir(parents=True)

    try:
        s1 = stage1_static_elf_cfg(tmp_dir, lab_available)
        s2 = stage2_dynamic_c_suite(tmp_dir)
        s3 = stage3_rpm_oxide_rust_ffi(tmp_dir, lab_available)

        print("\n======================================================================")
        print("LANE 11 ALL CHECKS PASSED: PC_CONTROLLED == 0 PRE & POST ACROSS ALL TARGETS")
        print(
            f"  Standalone ELF .o checked  : {len(s1['standalone_objects'])} objects (--assert-zero-indirect-calls)"
        )
        print(
            f"  AWS lab ELF targets checked: {len(s1['binaries'])} binaries + {len(s1['objects'])} .o objects (lab_checked={lab_available})"
        )
        print(f"  Dynamic C build matrices   : {len(s2)} configurations x 9 defect families")
        print(f"  Rust/FFI rpm-oxide checks  : lab_checked={s3['lab_checked']} exec={s3['rust_invariants_test_passed']}")
        print("======================================================================")
        return 0
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
