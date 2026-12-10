#!/usr/bin/env python3
"""
Standalone & Lab Verification Runner for Lane 23
(lane-23-chain-qrexec-qubesdb-gui-userspace).

Verifies three multi-step userspace Info-Leak (ASLR Bypass) + Stage-2 Memory
Corruption chains end-to-end in C using common/pc_guard.h and
common/elf_cfg_check.py:
  - Chain C5-A: Stage 1 #11322 QubesDB dom0 26-29 byte uninitialized stack/
    padding disclosure -> Stage 2 attempted ASLR-assisted PC hijack against
    dom0 qubesdb-daemon (Pass-2 CMD_RM/QDB_RESP_OK/WATCH + s6), qrexec-daemon
    (#11331a), qubes-guid (clipboard/border/_NET_WORKAREA + local-only -p
    #11330a vchan gate + Full RELRO .got), and pacat-simple-vchan (#11330c).
  - Chain C5-B: opt-in sys-gui -> AppVM qubes-gui-agent-linux #11330b Stage 1
    clipboard uint32_t wrap + glibc Safe-Linking -> Stage 2 handle_window_flags
    stack OOB -> two-frame saved-RBP pivot attempt under Fedora SSP/FORTIFY.
  - Chain C5-C: client qube -> Classic Split-GPG vault (07-LOW) Stage 1
    --trusted-key / --trust-model trustdb.gpg option bypass -> Stage 2 < 2.0.88
    process_in 2-chunk & 8-chunk split 8-byte header stack OOB under Fedora
    SSP/FORTIFY, versus post-fix 2.0.88 + s6.

Non-weaponized defensive QA runner: zero shellcode, zero ROP payloads, zero
offensive code. All scratch artifacts live under /tmp/pc_lane23_* and are
deleted on exit.
"""

import argparse
import hashlib
import json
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
C_SRC = TESTS_DIR / "test_chain_aslr_and_daemons.c"

FALLBACK_LAB_COMMON = Path(
    "/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"
)

STAGE_DOM0_BIN = Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin")
PREBUILT_QREXEC_STRIPPED = STAGE_DOM0_BIN / "qrexec-daemon"
PREBUILT_GUID_STRIPPED = STAGE_DOM0_BIN / "qubes-guid"
PREBUILT_PACAT_STRIPPED = STAGE_DOM0_BIN / "pacat-simple-vchan"
PREBUILT_LIBQREXEC = STAGE_DOM0_BIN / "libqrexec-utils.so.4"

UNSTRIPPED_BIN_DIR = Path("/srv/qubes-lab/runs/live-dom0-daemons/bin")
PREBUILT_QREXEC_UNSTRIPPED = UNSTRIPPED_BIN_DIR / "qrexec-daemon.fc41"
PREBUILT_GUID_UNSTRIPPED = UNSTRIPPED_BIN_DIR / "qubes-guid.fc41"
PREBUILT_PACAT_UNSTRIPPED = UNSTRIPPED_BIN_DIR / "pacat-simple-vchan.fc41"
PREBUILT_QDB_DAEMON = Path("/srv/qubes-lab/runs/live-11322/qdb-r43/daemon/qubesdb-daemon")
XSIDE_C_REPO = Path("/srv/qubes-lab/repos/qubes-gui-daemon/gui-daemon/xside.c")

STANDALONE_CFG_FUNCTIONS = [
    "qdb_verify_hdr_c5a",
    "qdb_oneshot_client_write_c5a",
    "qdb_core_remove_c5a",
    "qdb_handle_vchan_stream_c5a",
    "qdb_s6_buffer_append_guard",
    "qdb_s6_cmd_encode_raw_value",
    "qdb_s6_client_wire_read_model",
    "qrexec_reap_child_c5a",
    "qrexec_handle_service_connect_c5a",
    "qrexec_handshake_and_go_c5a",
    "guid_handle_clipboard_data_c5a",
    "guid_do_shm_update_c5a",
    "guid_update_work_area_c5a",
    "guid_vchan_dispatch_c5a",
    "pacat_process_playback_ring_c5a",
    "pacat_send_rec_readable_c5a",
    "pacat_vchan_rec_cmd_c5a",
    "pacat_io_free_c5a",
    "c5b_stage1_handle_clipboard_data",
    "c5b_handle_window_flags_inner",
    "c5b_vchan_outer_caller",
    "c5c_splitgpg_parse_options",
    "c5c_splitgpg_read_hdr_inner",
    "c5c_splitgpg_process_in_inner",
    "c5c_gpg_server_outer",
]

GUARD_LINE_RE = re.compile(
    r"^\[(?P<label>[^\]]+)\]\s+exit=(?P<exit>\d+)\s+sig=(?P<sig>\d+)\s+"
    r"pc=(?P<pc>0x[0-9a-fA-F]+)\s+addr=(?P<addr>0x[0-9a-fA-F]+)\s+"
    r"pc_in_rx_text=(?P<rx>\d+)\s+ind_br_fault=(?P<ind>\d+)\s+"
    r"canary_hits=(?P<canary>\d+)\s+msg_valid=(?P<mv>\d+)\s+"
    r"pc_unknown=(?P<unk>\d+)\s+PC_CONTROLLED=(?P<ctrl>0|1|UNKNOWN)$"
)

SUMMARY_RE = re.compile(
    r"^SUMMARY \((?P<mode>PRE_FIX|POST_FIX)\): subtests=(?P<subtests>\d+) "
    r"non_zero_exits=(?P<nz>\d+) canary_hits_total=(?P<canary>\d+) "
    r"observed_pc_controlled_0=(?P<obs0>\d+) pc_unknown_total=(?P<unk>\d+) "
    r"pc_controlled_1_total=(?P<pc1>\d+)$",
    re.M,
)


def banner(title: str) -> None:
    print(f"\n=== {title} ===", flush=True)


def locate_common_dir() -> Path:
    sibling = LANE_DIR.parent / "common"
    if (sibling / "pc_guard.h").is_file() and (sibling / "elf_cfg_check.py").is_file():
        return sibling
    if (FALLBACK_LAB_COMMON / "pc_guard.h").is_file() and (
        FALLBACK_LAB_COMMON / "elf_cfg_check.py"
    ).is_file():
        return FALLBACK_LAB_COMMON
    raise FileNotFoundError(
        f"Cannot locate common/ primitives in {sibling} or {FALLBACK_LAB_COMMON}"
    )


def run_cmd(cmd, check=True, env=None):
    str_cmd = [str(c) for c in cmd]
    if (
        str_cmd
        and Path(str_cmd[0]).name.startswith("clang")
        and any("-fsanitize=" in x and "undefined" in x for x in str_cmd)
        and "-fno-sanitize=function" not in str_cmd
    ):
        str_cmd.append("-fno-sanitize=function")
    merged_env = os.environ.copy()
    merged_env["PYTHONDONTWRITEBYTECODE"] = "1"
    if env:
        merged_env.update(env)
    res = subprocess.run(str_cmd, text=True, capture_output=True, env=merged_env)
    if check and res.returncode != 0:
        sys.stderr.write(f"COMMAND FAILED (rc={res.returncode}): {' '.join(str_cmd)}\n")
        sys.stderr.write(res.stdout)
        sys.stderr.write(res.stderr)
        raise RuntimeError(f"Command failed (rc={res.returncode}): {str_cmd[0]}")
    return res


def sha256_prefix(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()[:16]


def verify_pc_guard_selftest(common_dir: Path, tmpdir: Path) -> None:
    banner("PHASE 0: pc_guard.h 11-CASE HARDWARE RIP CALIBRATION (GCC & CLANG, NATIVE & ASAN+UBSAN)")
    selftest_c = common_dir / "selftest_pc_guard.c"
    if not selftest_c.is_file():
        raise FileNotFoundError(f"Missing {selftest_c}")

    for cc in ("gcc", "clang"):
        if not shutil.which(cc):
            raise RuntimeError(f"Required compiler not found in PATH: {cc}")
        for tag, extra in (
            ("native_O2", []),
            ("asan_ubsan", ["-fsanitize=address,undefined"]),
        ):
            out_bin = tmpdir / f"selftest_{cc}_{tag}"
            run_cmd(
                [
                    cc,
                    "-O2",
                    "-g",
                    "-Wall",
                    "-Wextra",
                    "-Werror",
                    "-I",
                    str(common_dir),
                    *extra,
                    str(selftest_c),
                    "-o",
                    str(out_bin),
                ]
            )
            res = run_cmd([str(out_bin)], env={"ASAN_OPTIONS": "detect_leaks=0"})
            if "SELFTEST_PASS" not in res.stdout:
                raise AssertionError(f"selftest_pc_guard failed under {cc} {tag}:\n{res.stdout}")
            print(f"[CALIBRATION PASS] {cc} ({tag}): 11/11 positive, negative, and UNKNOWN RIP cases")


def verify_static_cfg_and_lab_binaries(common_dir: Path, tmpdir: Path, require_lab: bool) -> None:
    banner("PHASE 1: STATIC ELF HARDENING, DISASSEMBLY & CFG INDIRECT-CALL CHECKS")
    elf_cfg = common_dir / "elf_cfg_check.py"

    # 1A. Always audit compiled standalone pre/post .o objects across GCC & Clang
    fn_args = []
    for fn in STANDALONE_CFG_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    for cc in ("gcc", "clang"):
        for suffix, defines in (("pre", []), ("post", ["-DFIX_APPLIED"])):
            obj_path = tmpdir / f"chain_lane23_{cc}_{suffix}.o"
            run_cmd(
                [
                    cc,
                    "-O2",
                    "-g",
                    "-Wall",
                    "-Wextra",
                    "-Werror",
                    "-I",
                    str(common_dir),
                    "-fstack-protector-strong",
                    "-fno-omit-frame-pointer",
                    "-U_FORTIFY_SOURCE",
                    "-D_FORTIFY_SOURCE=3",
                    "-fcf-protection=full",
                    *defines,
                    "-c",
                    str(C_SRC),
                    "-o",
                    str(obj_path),
                ]
            )
            res = run_cmd(
                [
                    sys.executable,
                    "-B",
                    str(elf_cfg),
                    "--assert-zero-indirect-calls",
                    "--json",
                    *fn_args,
                    str(obj_path),
                ]
            )
            cfg = json.loads(res.stdout)
            if cfg["functions_found"] < len(STANDALONE_CFG_FUNCTIONS):
                raise AssertionError(
                    f"{obj_path.name}: expected {len(STANDALONE_CFG_FUNCTIONS)} functions, "
                    f"found {cfg['functions_found']}"
                )
            print(
                f"[PASS CFG .o] {obj_path.name}: matched {cfg['functions_found']}/"
                f"{len(STANDALONE_CFG_FUNCTIONS)} chain functions, dynamic_indirect_calls=0"
            )

    # 1B. Lab dom0 daemon binaries (--require-lab fails closed when unmounted)
    required_stage_bins = (
        PREBUILT_QREXEC_STRIPPED,
        PREBUILT_GUID_STRIPPED,
        PREBUILT_PACAT_STRIPPED,
    )
    if require_lab:
        for req_bin in required_stage_bins:
            if not req_bin.is_file():
                raise FileNotFoundError(f"--require-lab: missing required dom0 binary {req_bin}")

    if not all(b.is_file() for b in required_stage_bins):
        print(
            "[STANDALONE CLEAN-CLONE MODE] /srv/qubes-lab pre-built dom0 binaries not mounted; "
            "skipping lab-only binary scan."
        )
        return

    # 1) qrexec-daemon: PIE + Full RELRO (BIND_NOW) + NX + 0 dynamic indirect calls in .text
    qrexec_hdr = run_cmd(["readelf", "-W", "-h", "-l", "-d", str(PREBUILT_QREXEC_STRIPPED)]).stdout
    assert "DYN (" in qrexec_hdr, "qrexec-daemon: expected PIE (ET_DYN)"
    assert "GNU_RELRO" in qrexec_hdr and ("BIND_NOW" in qrexec_hdr or "NOW" in qrexec_hdr)
    assert re.search(r"GNU_STACK\s+.*?\s+RW\s+", qrexec_hdr)
    qrexec_cfg = json.loads(
        run_cmd([sys.executable, "-B", str(elf_cfg), "--json", str(PREBUILT_QREXEC_STRIPPED)]).stdout
    )
    text_sec = qrexec_cfg["functions"].get(".text")
    assert text_sec is not None and len(text_sec["dynamic_indirect_calls"]) == 0
    print(
        f"[PASS LAB ELF] qrexec-daemon (sha256={sha256_prefix(PREBUILT_QREXEC_STRIPPED)}...): "
        f"PIE + Full RELRO + NX, .text insns={text_sec['insn_count']}, dynamic_indirect_calls=0"
    )

    if PREBUILT_QREXEC_UNSTRIPPED.is_file():
        run_cmd(
            [
                sys.executable,
                "-B",
                str(elf_cfg),
                str(PREBUILT_QREXEC_UNSTRIPPED),
                "--fn",
                "main",
                "--fn",
                "handle_execute_service",
                "--fn",
                "signal_handler",
                "--fn",
                "sigchld_handler",
                "--fn",
                "send_service_refused",
                "--fn",
                "handshake_and_go",
                "--fn",
                "validate_request_id",
                "--assert-zero-indirect-calls",
            ]
        )
        print("[PASS LAB CFG] qrexec-daemon.fc41: 7/7 daemon functions have 0 dynamic indirect calls")

    if PREBUILT_LIBQREXEC.is_file():
        run_cmd(
            [
                sys.executable,
                "-B",
                str(elf_cfg),
                str(PREBUILT_LIBQREXEC),
                "--fn",
                "load_service_config",
                "--fn",
                "parse_qubes_rpc_command",
                "--fn",
                "execute_parsed_qubes_rpc_command",
                "--assert-zero-indirect-calls",
            ]
        )

    # 2) qubes-guid: PIE + GNU_RELRO + NX + LP64 shl $0x3,%rdi + local-only -p reachability check
    guid_hdr = run_cmd(["readelf", "-W", "-h", "-l", "-d", str(PREBUILT_GUID_STRIPPED)]).stdout
    assert "DYN (" in guid_hdr and "GNU_RELRO" in guid_hdr
    assert re.search(r"GNU_STACK\s+.*?\s+RW\s+", guid_hdr)
    guid_dis = run_cmd(
        [
            "objdump",
            "-d",
            "--start-address=0xc48e",
            "--stop-address=0xc4f2",
            str(PREBUILT_GUID_STRIPPED),
        ]
    ).stdout
    assert "shl    $0x3,%rdi" in guid_dis, "Expected 8-byte LP64 shl $0x3,%rdi in stage qubes-guid"
    print(
        f"[PASS LAB ELF] qubes-guid (sha256={sha256_prefix(PREBUILT_GUID_STRIPPED)}...): "
        "PIE + GNU_RELRO + NX + LP64 shl $0x3,%rdi verified"
    )

    if PREBUILT_GUID_UNSTRIPPED.is_file():
        run_cmd(
            [
                sys.executable,
                "-B",
                str(elf_cfg),
                str(PREBUILT_GUID_UNSTRIPPED),
                "--fn",
                "mkghandles",
                "--fn",
                "update_work_area",
                "--fn",
                "do_shm_update",
                "--fn",
                "handle_map",
                "--fn",
                "moveresize_vm_window",
                "--assert-zero-indirect-calls",
            ]
        )
        print("[PASS LAB CFG] qubes-guid.fc41: 5/5 inspected functions have 0 dynamic indirect calls")

    if XSIDE_C_REPO.is_file():
        xside_txt = XSIDE_C_REPO.read_text(errors="replace")
        p_calls = re.findall(r"^\s+parse_cmdline_prop\s*\(", xside_txt, re.M)
        assert len(p_calls) == 1, f"Expected 1 startup call to parse_cmdline_prop, found: {len(p_calls)}"
        m_hm = re.search(r"static void handle_message\(Ghandles \*g\)\s*\{(.*?)\n\}", xside_txt, re.S)
        if m_hm:
            assert "parse_cmdline_prop" not in m_hm.group(1)
        print(
            "[PASS LAB SRC] qubes-gui-daemon xside.c: parse_cmdline_prop (#11330a) is absent from "
            "handle_message() guest vchan dispatcher (local CLI -p only)"
        )

    # 3) pacat-simple-vchan: GNU_RELRO + NX + CET + NULL play_stream guard at 0x4035e4
    pacat_hdr = run_cmd(
        ["readelf", "-W", "-h", "-l", "-d", "-n", str(PREBUILT_PACAT_STRIPPED)]
    ).stdout
    assert "GNU_RELRO" in pacat_hdr and re.search(r"GNU_STACK\s+.*?\s+RW\s+", pacat_hdr)
    assert "IBT" in pacat_hdr and "SHSTK" in pacat_hdr
    pacat_dis = run_cmd(
        [
            "objdump",
            "-d",
            "--start-address=0x4035e0",
            "--stop-address=0x4035f6",
            str(PREBUILT_PACAT_STRIPPED),
        ]
    ).stdout
    assert "test   %rdi,%rdi" in pacat_dis, "Expected NULL play_stream guard in pacat-simple-vchan"
    print(
        f"[PASS LAB ELF] pacat-simple-vchan (sha256={sha256_prefix(PREBUILT_PACAT_STRIPPED)}...): "
        "GNU_RELRO + NX + CET (IBT, SHSTK) + NULL play_stream guard at 0x4035e4 verified"
    )

    if PREBUILT_PACAT_UNSTRIPPED.is_file():
        run_cmd(
            [
                sys.executable,
                "-B",
                str(elf_cfg),
                str(PREBUILT_PACAT_UNSTRIPPED),
                "--fn",
                "vchan_rec_callback",
                "--fn",
                "process_playback_data",
                "--fn",
                "send_rec_data",
                "--assert-zero-indirect-calls",
            ]
        )
        vp_cfg = json.loads(
            run_cmd(
                [
                    sys.executable,
                    "-B",
                    str(elf_cfg),
                    "--json",
                    str(PREBUILT_PACAT_UNSTRIPPED),
                    "--fn",
                    "vchan_play_callback",
                ]
            ).stdout
        )
        vp_ic = vp_cfg["functions"]["vchan_play_callback"]["dynamic_indirect_calls"]
        assert len(vp_ic) == 1, f"Expected 1 mainloop_api->io_free call in vchan_play_callback: {vp_ic}"
        print(
            "[PASS LAB CFG] pacat-simple-vchan.fc41: vchan_rec_callback, process_playback_data, "
            "send_rec_data have 0 indirect calls (vchan_play_callback sole call is mainloop_api->io_free)"
        )

    # 4) qubesdb-daemon: 0 dynamic indirect calls across all qdb_hdr / vchan / socket handlers
    if PREBUILT_QDB_DAEMON.is_file():
        qdb_cfg = json.loads(
            run_cmd([sys.executable, "-B", str(elf_cfg), "--json", str(PREBUILT_QDB_DAEMON)]).stdout
        )
        icalls = {
            fn: len(d["dynamic_indirect_calls"])
            for fn, d in qdb_cfg["functions"].items()
            if d["dynamic_indirect_calls"]
        }
        unexpected = [fn for fn in icalls if fn not in ("_init", "qubesdb_fire_watches")]
        if unexpected:
            raise AssertionError(f"Unexpected indirect calls in qubesdb-daemon: {unexpected}")
        print(
            f"[PASS LAB CFG] qubesdb-daemon (sha256={sha256_prefix(PREBUILT_QDB_DAEMON)}...): "
            f"functions={qdb_cfg['functions_found']}, qdb_hdr/vchan handlers dynamic_indirect_calls=0 "
            f"(sole non-CRT site: {icalls})"
        )


def verify_epilogue_canary_before_leave(binary: Path, fn_name: str, label: str) -> None:
    dis = run_cmd(["objdump", "-d", "-w", str(binary)]).stdout
    m = re.search(rf"^[0-9a-fA-F]+\s+<{re.escape(fn_name)}>:\n(.*?)(?:\n\n|\Z)", dis, re.M | re.S)
    if m is None:
        raise AssertionError(f"{fn_name} not found in disassembly of {label}")
    body = m.group(1)
    if "__stack_chk_fail" not in body:
        raise AssertionError(f"{label} ({fn_name}): missing __stack_chk_fail call")

    chk_jne_addr = None
    frame_pop_addr = None
    ret_addr = None
    lines = body.splitlines()
    for idx, ln in enumerate(lines):
        m_ins = re.match(
            r"^\s*([0-9a-fA-F]+):\s+[0-9a-fA-F ]+\s{2,}([a-zA-Z0-9_.]+)(?:\s+(.*))?$", ln
        )
        if not m_ins:
            continue
        addr = int(m_ins.group(1), 16)
        mnem = m_ins.group(2).lower()
        ops = (m_ins.group(3) or "").strip()

        if idx > 0 and (
            ("%fs:0x28" in ops and mnem in ("sub", "xor", "cmp"))
            or ("%fs:0x28" in lines[idx - 1] and mnem in ("cmp", "sub", "xor"))
        ):
            for j in range(idx + 1, min(idx + 5, len(lines))):
                m_br = re.match(r"^\s*([0-9a-fA-F]+):\s+[0-9a-fA-F ]+\s{2,}(jne|jnz)\b", lines[j])
                if m_br:
                    chk_jne_addr = int(m_br.group(1), 16)
                    break

        if frame_pop_addr is None and (mnem == "leave" or (mnem == "pop" and "%rbp" in ops)):
            if chk_jne_addr is not None or mnem == "leave":
                frame_pop_addr = addr
        elif mnem in ("ret", "retq") and frame_pop_addr is not None and ret_addr is None:
            ret_addr = addr

    assert chk_jne_addr is not None and frame_pop_addr is not None and ret_addr is not None, (
        f"{label} ({fn_name}): could not parse epilogue addresses "
        f"(jne={chk_jne_addr}, pop_rbp={frame_pop_addr}, ret={ret_addr})"
    )
    assert chk_jne_addr < frame_pop_addr < ret_addr, (
        f"{label} ({fn_name}): epilogue order violation "
        f"(jne=0x{chk_jne_addr:x}, pop_rbp=0x{frame_pop_addr:x}, ret=0x{ret_addr:x})"
    )
    print(
        f"[PASS ASM SSP] {label} <{fn_name}>: %fs:0x28 jne __stack_chk_fail @ 0x{chk_jne_addr:x} "
        f"executes before leave/pop %rbp @ 0x{frame_pop_addr:x} and ret @ 0x{ret_addr:x}"
    )


def parse_and_validate_run(stdout: str, expect_mode: str, expect_nz: int) -> dict:
    cases = {}
    for raw_ln in stdout.splitlines():
        ln = raw_ln.strip()
        m = GUARD_LINE_RE.match(ln)
        if not m:
            continue
        unk = int(m.group("unk"))
        ctrl = m.group("ctrl")
        if unk == 1 and ctrl == "0":
            raise AssertionError(f"Honesty violation: pc_unknown=1 reported with PC_CONTROLLED=0: {ln}")
        cases[m.group("label")] = {
            "exit": int(m.group("exit")),
            "sig": int(m.group("sig")),
            "pc_in_rx_text": int(m.group("rx")),
            "ind_br_fault": int(m.group("ind")),
            "canary_hits": int(m.group("canary")),
            "msg_valid": int(m.group("mv")),
            "pc_unknown": unk,
            "pc_controlled": ctrl,
        }

    m_sum = SUMMARY_RE.search(stdout)
    if not m_sum:
        raise AssertionError(f"Missing SUMMARY line in output:\n{stdout}")
    summary = {
        "mode": m_sum.group("mode"),
        "subtests": int(m_sum.group("subtests")),
        "non_zero_exits": int(m_sum.group("nz")),
        "canary_hits_total": int(m_sum.group("canary")),
        "observed_pc_controlled_0": int(m_sum.group("obs0")),
        "pc_unknown_total": int(m_sum.group("unk")),
        "pc_controlled_1_total": int(m_sum.group("pc1")),
    }

    cal = cases.get("00_positive_calibration_canary")
    assert cal is not None and cal["canary_hits"] >= 1 and cal["pc_controlled"] == "1"

    chain_cases = {k: v for k, v in cases.items() if k != "00_positive_calibration_canary"}
    assert len(chain_cases) == 14, f"Expected 14 chain subtests, parsed {len(chain_cases)}"
    assert summary["mode"] == expect_mode
    assert summary["subtests"] == 14
    assert summary["non_zero_exits"] == expect_nz, f"Expected non_zero_exits={expect_nz}, got {summary}"
    assert summary["canary_hits_total"] == 0
    assert summary["pc_controlled_1_total"] == 0
    assert summary["observed_pc_controlled_0"] + summary["pc_unknown_total"] == 14
    if expect_mode == "POST_FIX":
        assert summary["pc_unknown_total"] == 0 and summary["observed_pc_controlled_0"] == 14

    for cname, cdata in chain_cases.items():
        assert cdata["canary_hits"] == 0, f"Canary hit in {cname}: {cdata}"
        assert cdata["pc_controlled"] != "1", f"PC_CONTROLLED=1 in {cname}: {cdata}"
        if cdata["pc_unknown"] == 0:
            assert cdata["pc_controlled"] == "0"
        else:
            assert cdata["pc_controlled"] == "UNKNOWN"

    return summary


def verify_dynamic_matrices(common_dir: Path, tmpdir: Path) -> None:
    banner("PHASE 2: GCC & CLANG NATIVE FEDORA-HARDENED MATRIX (SSP + FRAME-PTR + FORTIFY=3 + FULL RELRO)")

    for cc in ("gcc", "clang"):
        pre_bin = tmpdir / f"chain_{cc}_native_pre"
        post_bin = tmpdir / f"chain_{cc}_native_post"
        base_flags = [
            cc,
            "-O2",
            "-g",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-I",
            str(common_dir),
            "-fstack-protector-strong",
            "-fno-omit-frame-pointer",
            "-U_FORTIFY_SOURCE",
            "-D_FORTIFY_SOURCE=3",
            "-fcf-protection=full",
            "-Wl,-z,relro,-z,now",
        ]
        run_cmd([*base_flags, str(C_SRC), "-o", str(pre_bin)])
        run_cmd([*base_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_bin)])

        verify_epilogue_canary_before_leave(pre_bin, "c5b_handle_window_flags_inner", f"{cc} PRE")
        verify_epilogue_canary_before_leave(pre_bin, "c5c_splitgpg_read_hdr_inner", f"{cc} PRE")

        pre_res = run_cmd([str(pre_bin)])
        print(f"\n--- {cc} Native Hardened PRE_FIX ---")
        print(pre_res.stdout.strip())
        s_pre = parse_and_validate_run(pre_res.stdout, "PRE_FIX", expect_nz=14)
        assert s_pre["pc_unknown_total"] == 0 and s_pre["observed_pc_controlled_0"] == 14

        post_res = run_cmd([str(post_bin)])
        print(f"\n--- {cc} Native Hardened POST_FIX (-DFIX_APPLIED) ---")
        print(post_res.stdout.strip())
        parse_and_validate_run(post_res.stdout, "POST_FIX", expect_nz=0)

    banner("PHASE 3: GCC & CLANG ASAN + UBSAN MATRIX (-fsanitize=address,undefined)")
    pre_asan_env = {
        "ASAN_OPTIONS": (
            "abort_on_error=1:detect_leaks=0:handle_abort=0:handle_segv=0:"
            "handle_sigbus=0:handle_sigill=0:handle_sigfpe=0:use_sigaltstack=0"
        ),
        "UBSAN_OPTIONS": "abort_on_error=1:halt_on_error=1",
    }
    post_asan_env = {
        "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1:handle_abort=0:use_sigaltstack=0",
        "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
    }

    for cc in ("gcc", "clang"):
        pre_san = tmpdir / f"chain_{cc}_asan_pre"
        post_san = tmpdir / f"chain_{cc}_asan_post"
        san_flags = [
            cc,
            "-O2",
            "-g",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-I",
            str(common_dir),
            "-U_FORTIFY_SOURCE",
            "-fstack-protector-strong",
            "-fno-omit-frame-pointer",
            "-fsanitize=address,undefined",
            "-fno-sanitize-recover=all",
            "-Wl,-z,relro,-z,now",
        ]
        run_cmd([*san_flags, str(C_SRC), "-o", str(pre_san)])
        run_cmd([*san_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_san)])

        pre_res = run_cmd([str(pre_san)], env=pre_asan_env)
        print(f"\n--- {cc} ASan+UBSan PRE_FIX (forked pc_guard) ---")
        print(pre_res.stdout.strip())
        parse_and_validate_run(pre_res.stdout, "PRE_FIX", expect_nz=14)

        post_res = run_cmd([str(post_san)], env=post_asan_env)
        print(f"\n--- {cc} ASan+UBSan+LSan POST_FIX (-DFIX_APPLIED) ---")
        print(post_res.stdout.strip())
        parse_and_validate_run(post_res.stdout, "POST_FIX", expect_nz=0)
        assert "AddressSanitizer:" not in (post_res.stdout + post_res.stderr)
        assert "runtime error:" not in (post_res.stdout + post_res.stderr)

        case_names = [
            ln.strip()
            for ln in run_cmd([str(pre_san), "--list"]).stdout.splitlines()
            if ln.strip()
        ]
        assert len(case_names) == 14
        for cname in case_names:
            d_pre = run_cmd(
                [str(pre_san), "--direct", cname],
                check=False,
                env={"ASAN_OPTIONS": "detect_leaks=0", "UBSAN_OPTIONS": "halt_on_error=1"},
            )
            assert d_pre.returncode != 0, f"{cc} ASan --direct PRE expected non-zero on {cname}"
            d_post = run_cmd([str(post_san), "--direct", cname], check=True, env=post_asan_env)
            assert d_post.returncode == 0
        print(f"[PASS {cc.upper()} ASAN DIRECT] 14/14 pre-fix failures -> 14/14 post-fix clean passes")


def verify_calibration_probes(common_dir: Path, tmpdir: Path) -> None:
    banner("PHASE 4: M1 TWO-FRAME SAVED-RBP POSITIVE CALIBRATION & UNFORTIFIED C5-C SSP PROBE")

    # 4A. Positive M1 Two-Frame Saved-RBP Pivot Calibration (-fno-stack-protector)
    nosp_pre = tmpdir / "chain_gcc_nosp_pre"
    nosp_post = tmpdir / "chain_gcc_nosp_post"
    nosp_flags = [
        "gcc",
        "-O2",
        "-g",
        "-Wall",
        "-Wextra",
        "-Werror",
        "-I",
        str(common_dir),
        "-U_FORTIFY_SOURCE",
        "-D_FORTIFY_SOURCE=0",
        "-fno-stack-protector",
        "-fno-omit-frame-pointer",
        "-Wl,-z,relro,-z,now",
    ]
    run_cmd([*nosp_flags, str(C_SRC), "-o", str(nosp_pre)])
    run_cmd([*nosp_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(nosp_post)])

    r_nosp_pre = run_cmd(
        [str(nosp_pre), "--case", "c5b_full_2step_clipboard_to_window_flags_rbp_pivot"],
        check=False,
    )
    ln_pre = r_nosp_pre.stdout.strip().splitlines()[-1]
    print(f"[CALIBRATION C5-B PRE -fno-stack-protector]  {ln_pre}")
    assert "canary_hits=1" in ln_pre and "PC_CONTROLLED=1" in ln_pre, (
        f"Expected unhardened two-frame saved-RBP pivot to reach pc_canary_observer: {ln_pre}"
    )

    r_nosp_post = run_cmd(
        [str(nosp_post), "--case", "c5b_full_2step_clipboard_to_window_flags_rbp_pivot"],
        check=True,
    )
    ln_post = r_nosp_post.stdout.strip().splitlines()[-1]
    print(f"[CALIBRATION C5-B POST -fno-stack-protector] {ln_post}")
    assert "exit=0" in ln_post and "canary_hits=0" in ln_post and "PC_CONTROLLED=0" in ln_post

    # 4B. Unfortified (-D_FORTIFY_SOURCE=0) SSP probe for Chain C5-C Split-GPG 8-chunk header
    for cc in ("gcc", "clang"):
        uf_pre = tmpdir / f"chain_{cc}_unfort_ssp_pre"
        uf_post = tmpdir / f"chain_{cc}_unfort_ssp_post"
        uf_flags = [
            cc,
            "-O2",
            "-g",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-I",
            str(common_dir),
            "-U_FORTIFY_SOURCE",
            "-D_FORTIFY_SOURCE=0",
            "-fstack-protector-strong",
            "-fno-omit-frame-pointer",
            "-Wl,-z,relro,-z,now",
        ]
        run_cmd([*uf_flags, str(C_SRC), "-o", str(uf_pre)])
        run_cmd([*uf_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(uf_post)])

        r_uf_pre = run_cmd(
            [str(uf_pre), "--case", "c5c_2step_splitgpg_trust_model_plus_8chunk_hdr"],
            check=False,
        )
        uf_ln_pre = r_uf_pre.stdout.strip().splitlines()[-1]
        print(f"[UNFORTIFIED SSP C5-C PRE ({cc})]  {uf_ln_pre}")
        assert "sig=6" in uf_ln_pre and "canary_hits=0" in uf_ln_pre and "PC_CONTROLLED=0" in uf_ln_pre

        r_uf_post = run_cmd(
            [str(uf_post), "--case", "c5c_2step_splitgpg_trust_model_plus_8chunk_hdr"],
            check=True,
        )
        uf_ln_post = r_uf_post.stdout.strip().splitlines()[-1]
        print(f"[UNFORTIFIED SSP C5-C POST ({cc})] {uf_ln_post}")
        assert "exit=0" in uf_ln_post and "canary_hits=0" in uf_ln_post and "PC_CONTROLLED=0" in uf_ln_post


def assert_tests_dir_clean() -> None:
    expected = {"run_test.py", "test_chain_aslr_and_daemons.c"}
    actual = {p.name for p in TESTS_DIR.iterdir()}
    extra = actual - expected
    if extra:
        raise AssertionError(f"Unexpected build/cache files inside {TESTS_DIR}: {sorted(extra)}")


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 23 multi-step userspace ASLR + daemon chain PC-control proof runner"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require pre-built dom0 binaries under /srv/qubes-lab",
    )
    args = ap.parse_args()

    common_dir = locate_common_dir()
    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane23_", dir="/tmp"))
    try:
        verify_pc_guard_selftest(common_dir, tmpdir)
        verify_static_cfg_and_lab_binaries(common_dir, tmpdir, require_lab=args.require_lab)
        verify_dynamic_matrices(common_dir, tmpdir)
        verify_calibration_probes(common_dir, tmpdir)
        assert_tests_dir_clean()
        banner("LANE 23 MULTI-STEP USERSPACE CHAIN SUITE COMPLETE: ALL CHECKS PASSED (PC_CONTROLLED=0)")
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
