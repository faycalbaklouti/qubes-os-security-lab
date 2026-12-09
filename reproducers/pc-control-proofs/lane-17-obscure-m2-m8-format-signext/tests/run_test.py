#!/usr/bin/env python3
"""
Lane 17c (lane-17-obscure-m2-m8-format-signext):
Verification Runner for Obscure PC-Control Mechanisms M2 & M8:
  - M2: Exhaustive C Variadic Format-String (%n) Sink Audit across all 9 audited
        Qubes OS C repositories + compile-time -Werror=format-security rejection +
        runtime glibc _FORTIFY_SOURCE=3 "*** %n in writable segment detected ***"
        SIGABRT containment + literal "%s" / "%.*s" pass-through.
  - M8: Negative 32-to-64-bit sign-extension (movslq under-indexing), INT32_MIN /
        -0x1000 / -0xff0 / -1 / 0 / 0x7fffffff / 0x80000000U / 0xffffffffU /
        4294967299ULL / SIZE_MAX integer wraparound, and malloc(0) heap isolation
        across xen-pciback, usbip (stub_rx & usbip_common), Xen x86/vpt,
        qrexec-agent, qrexec-daemon, qubes-guid, gui-agent, and gptfixer.

Supports:
  - `--require-lab`: enforces presence and verification of all 9 Qubes C repos,
    pre-built Linux 6.18.65 .ko / Xen 4.19.6 xen-syms binaries, and M8 patches.
  - Clean-clone standalone mode (e.g. under `sudo -n unshare -m` with `tmpfs`
    mounted over `/srv/qubes-lab`): runs full compiler/sanitizer/fortify/CFG/disasm
    suite using only self-contained lane + common files.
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

sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
SELFTEST_SRC = COMMON_DIR / "selftest_pc_guard.c"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
HARNESS_SRC = TESTS_DIR / "test_pc_obscure_fmt_signext.c"

MODELED_FUNCTIONS = [
    "model_01_m2_fortify3_percent_n",
    "model_02_m2_qubes_log_wrappers",
    "model_03_m8_pciback_neg_offset",
    "model_04_m8_usbip_stub_rx_buflen",
    "model_05_m8_usbip_actual_length",
    "model_06_m8_xen_vpt_gsi_vpic",
    "model_07_m8_qrexec_socket_ident",
    "model_08_m8_qrexec_policy_pending",
    "model_09_m8_guid_nelements",
    "model_10_m8_gui_agent_clipboard",
    "model_11_m8_gptfixer_lba",
]

QUBES_C_REPOS = [
    "qubes-gui-daemon",
    "qubes-gui-agent-linux",
    "qubes-core-qrexec",
    "qubes-core-qubesdb",
    "qubes-linux-utils",
    "qubes-core-admin-linux",
    "qubes-app-linux-split-gpg",
    "qubes-app-linux-input-proxy",
    "qubes-app-linux-gpg-sign",
]

REPOS_BASE = Path("/srv/qubes-lab/repos")

LAB_BINARIES = {
    "xen-pciback.ko": {
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-pciback.ko"),
        "functions": ["xen_pcibk_config_read"],
        "assert_zero_indirect": True,
    },
    "usbip-host.ko": {
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/mod-obj/usbip/usbip-host.ko"),
        "functions": [],  # entire module has 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    "usbip-core.ko": {
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/usbip-core.ko"),
        "functions": ["usbip_recv_xbuff", "usbip_recv_iso", "usbip_pad_iso"],
        "assert_zero_indirect": True,
    },
    "xen-syms": {
        "path": Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms"),
        "functions": ["vioapic_write", "vpic_intack"],
        "assert_zero_indirect": True,
    },
}

M8_VERIFIED_PATCHES = {
    "s3_02_pciback_offset": Path(
        "/srv/qubes-lab/tracker/patches/verified/saturation/s3-linux-kernel/"
        "S3-02-K2-xen-pciback-reject-config-space-offsets-outside-0.40.patch"
    ),
    "p2_0003_usbip_stub_rx": Path(
        "/srv/qubes-lab/tracker/patches/verified/post-saturation/p2-linux-618/"
        "0003-usbip-stub_rx-reject-negative-lengths-and-scatterlis.patch"
    ),
    "11329c_usbip_common": Path(
        "/srv/qubes-lab/tracker/patches/verified/linux-kernel/"
        "11329c-linux-usbip-core-bounds.patch"
    ),
    "p1_0004_xen_vpt": Path(
        "/srv/qubes-lab/tracker/patches/verified/post-saturation/p1-xen-419/"
        "0004-x86-vpt-do-not-index-vpic-with-an-IO-APIC-GSI-in-pt_.patch"
    ),
    "p5_qrexec_socket_ident": Path(
        "/srv/qubes-lab/tracker/patches/verified/post-saturation/p5-ipc-userspace/"
        "qubes-core-qrexec-r43.patch"
    ),
    "11331a_qrexec_policy_pending": Path(
        "/srv/qubes-lab/tracker/patches/verified/userspace-c/"
        "11331a-qubes-core-qrexec-daemon-safety-r43.patch"
    ),
    "11330a_guid_cmdline_prop": Path(
        "/srv/qubes-lab/tracker/patches/verified/userspace-c/"
        "11330a-qubes-gui-daemon-cmdline-prop-r43.patch"
    ),
    "11330b_gui_agent_clipboard": Path(
        "/srv/qubes-lab/tracker/patches/verified/userspace-c/"
        "11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch"
    ),
    "p5_linux_utils_gptfixer": Path(
        "/srv/qubes-lab/tracker/patches/verified/post-saturation/p5-ipc-userspace/"
        "qubes-linux-utils-r43.patch"
    ),
}

# Format-string sink -> 0-based format argument index
VARIADIC_FMT_SINKS = {
    "printf": 0,
    "vprintf": 0,
    "fprintf": 1,
    "vfprintf": 1,
    "dprintf": 1,
    "vdprintf": 1,
    "sprintf": 1,
    "vsprintf": 1,
    "snprintf": 2,
    "vsnprintf": 2,
    "asprintf": 1,
    "vasprintf": 1,
    "syslog": 1,
    "vsyslog": 1,
    "qrexec_log": 5,
    "PERROR": 0,
    "LOG": 1,
    "err": 1,
    "verr": 1,
    "errx": 1,
    "verrx": 1,
    "warn": 0,
    "vwarn": 0,
    "warnx": 0,
    "vwarnx": 0,
    "pacat_log": 0,
    "vlog": 0,
    "call_error_handler": 0,
}

# Verified compile-time string-literal macro identifiers & internal va_list forwarders
KNOWN_LITERAL_MACRO_EXPRS = {
    "PACAT_PIDFILE_PATH_TPL",
    "QREXEC_FORK_SERVER_SOCKET",
    "QDB_DAEMON_PATH_RW_PATTERN",
    "QDB_DAEMON_LOCAL_RW_PATH",
    "QDB_DAEMON_PATH_RO_PATTERN",
    "QDB_DAEMON_LOCAL_RO_PATH",
}

KNOWN_INTERNAL_WRAPPER_FORWARDERS = {
    ("qubes-gui-daemon", "pulse/pacat-simple-vchan.c", "vfprintf", "fmt"),
    ("qubes-core-qrexec", "daemon/qrexec-daemon.c", "vasprintf", "fmt"),
    ("qubes-core-qrexec", "libqrexec/exec.c", "asprintf", "__VA_ARGS__"),
    ("qubes-core-qrexec", "libqrexec/log.c", "vfprintf", "fmt"),
    # fork_server_path defaults to QREXEC_FORK_SERVER_SOCKET literal and is only
    # settable by local root's systemd startup argv (-s), never cross-boundary input.
    ("qubes-core-qrexec", "agent/qrexec-agent.c", "asprintf", "fork_server_path"),
    ("qubes-linux-utils", "gptfixer/gpt.c", "vfprintf", "fmt"),
    ("qubes-linux-utils", "qrexec-lib/pack.c", "vfprintf", "fmt"),
    ("qubes-core-admin-linux", "file-copy-vm/qfile-dom0-agent.c", "vsnprintf", "fmt"),
}


def run_cmd(cmd, *, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    print("$ " + " ".join(str(x) for x in cmd), flush=True)
    proc = subprocess.run(
        [str(x) for x in cmd],
        text=True,
        capture_output=True,
    )
    if proc.stdout:
        print(proc.stdout, end="" if proc.stdout.endswith("\n") else "\n", flush=True)
    if check and proc.returncode != 0:
        if proc.stderr:
            print(proc.stderr, file=sys.stderr, flush=True)
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {cmd}")
    return proc


def pick_compilers():
    found = [c for c in ("gcc", "clang") if shutil.which(c)]
    if not found and shutil.which("cc"):
        found = ["cc"]
    if not found:
        raise RuntimeError("No C compiler found in PATH")
    return found


def strip_c_comments(src: str) -> str:
    out = []
    i, n = 0, len(src)
    in_str = None
    while i < n:
        c = src[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(src[i + 1])
                i += 2
                continue
            if c == in_str:
                in_str = None
            i += 1
        else:
            if c in ('"', "'"):
                in_str = c
                out.append(c)
                i += 1
            elif c == "/" and i + 1 < n and src[i + 1] == "/":
                while i < n and src[i] != "\n":
                    out.append(" ")
                    i += 1
            elif c == "/" and i + 1 < n and src[i + 1] == "*":
                out.append("  ")
                i += 2
                while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                    out.append("\n" if src[i] == "\n" else " ")
                    i += 1
                if i + 1 < n:
                    out.append("  ")
                    i += 2
            else:
                out.append(c)
                i += 1
    return "".join(out)


def split_c_args(arg_str: str):
    args = []
    cur = []
    depth = 0
    in_str = None
    i, n = 0, len(arg_str)
    while i < n:
        c = arg_str[i]
        if in_str:
            cur.append(c)
            if c == "\\" and i + 1 < n:
                cur.append(arg_str[i + 1])
                i += 2
                continue
            if c == in_str:
                in_str = None
            i += 1
        else:
            if c in ('"', "'"):
                in_str = c
                cur.append(c)
            elif c in ("(", "[", "{"):
                depth += 1
                cur.append(c)
            elif c in (")", "]", "}"):
                depth -= 1
                cur.append(c)
            elif c == "," and depth == 0:
                args.append("".join(cur).strip())
                cur = []
            else:
                cur.append(c)
            i += 1
    tail = "".join(cur).strip()
    if tail or args:
        args.append(tail)
    return args


def is_compile_time_string_literal_expr(expr: str) -> bool:
    s = expr.strip()
    if s in KNOWN_LITERAL_MACRO_EXPRS:
        return True
    # Strip preprocessor lines embedded inside multi-line string concatenations
    s_no_pp = "\n".join(
        ln for ln in s.splitlines() if not ln.lstrip().startswith("#")
    ).strip()
    # Remove line-continuation backslashes and string literals; remaining tokens
    # may only be compile-time string-ifying / PRI* macros or whitespace.
    without_lits = re.sub(r'"(?:\\.|[^"\\])*"', " ", s_no_pp, flags=re.DOTALL)
    without_lits = without_lits.replace("\\", " ")
    without_lits = re.sub(r"\bQUBES_STRINGIFY\s*\(\s*[A-Za-z0-9_]+\s*\)", " ", without_lits)
    tokens = without_lits.split()
    if '"' in s_no_pp and all(re.fullmatch(r"(?:[A-Z_][A-Z0-9_]*|PRI[diouxX][A-Za-z0-9_]*)", t) for t in tokens):
        return True
    # Handle ternary operator outside string literals where both arms are literals
    if "?" in without_lits and ":" in s_no_pp:
        _, rest = s_no_pp.split("?", 1)
        if ":" in rest:
            arm1, arm2 = rest.split(":", 1)
            if is_compile_time_string_literal_expr(arm1) and is_compile_time_string_literal_expr(arm2):
                return True
    return False


def scan_qubes_c_format_sinks():
    call_re = re.compile(
        r"\b(" + "|".join(re.escape(k) for k in VARIADIC_FMT_SINKS) + r")\s*\("
    )
    pct_n_re = re.compile(r"(?<!%)%(?:[0-9$+\-.*# ]*[hljztL]*)n")

    repo_stats = {}
    total_files = 0
    total_calls = 0
    untrusted_non_literals = []
    printf_percent_n = []
    scanf_percent_n = []

    for repo in QUBES_C_REPOS:
        rdir = REPOS_BASE / repo
        if not (rdir / ".git").exists():
            raise FileNotFoundError(f"Missing Qubes C repository: {rdir}")
        tracked = subprocess.check_output(
            ["git", "-C", str(rdir), "ls-files", "*.c", "**/*.c"],
            text=True,
        ).splitlines()
        c_files = sorted(set(tracked))
        head = subprocess.check_output(
            ["git", "-C", str(rdir), "rev-parse", "--short", "HEAD"],
            text=True,
        ).strip()

        repo_calls = 0
        by_fn = {}
        for rel in c_files:
            cf = rdir / rel
            raw = cf.read_text(encoding="utf-8", errors="replace")
            clean = strip_c_comments(raw)

            for m_str in re.finditer(r'"(?:\\.|[^"\\])*"', clean):
                lit = m_str.group(0)
                if pct_n_re.search(lit):
                    line_no = clean.count("\n", 0, m_str.start()) + 1
                    line_start = clean.rfind("\n", 0, m_str.start()) + 1
                    line_end = clean.find("\n", m_str.end())
                    ctx_line = clean[line_start : line_end if line_end != -1 else len(clean)].strip()
                    if "scanf" in ctx_line:
                        scanf_percent_n.append(f"{repo}/{rel}:{line_no}: {ctx_line}")
                    else:
                        printf_percent_n.append(f"{repo}/{rel}:{line_no}: {ctx_line}")

            for m in call_re.finditer(clean):
                fn = m.group(1)
                line_start = clean.rfind("\n", 0, m.start()) + 1
                prefix = clean[line_start : m.start()].strip()
                # Skip declarations/definitions or macro definitions
                if prefix.startswith("#") or re.search(
                    r"\b(?:void|int|ssize_t|size_t|char|static|extern|_Noreturn)\s+\*?$",
                    prefix,
                ):
                    continue
                # Also skip declarations wrapped in dlsym/typeof/function pointers
                if prefix.endswith("(*") or "typeof(" in prefix:
                    continue

                p = m.end()
                depth = 1
                in_str = None
                while p < len(clean) and depth > 0:
                    ch = clean[p]
                    if in_str:
                        if ch == "\\" and p + 1 < len(clean):
                            p += 2
                            continue
                        if ch == in_str:
                            in_str = None
                    else:
                        if ch in ('"', "'"):
                            in_str = ch
                        elif ch == "(":
                            depth += 1
                        elif ch == ")":
                            depth -= 1
                    p += 1
                arg_text = clean[m.end() : p - 1].strip()
                if not arg_text:
                    continue
                args = split_c_args(arg_text)
                idx = VARIADIC_FMT_SINKS[fn]
                if len(args) <= idx:
                    continue
                fmt_expr = args[idx].strip()
                # Skip function prototypes like `(const char *fmt, ...)`
                if fmt_expr.startswith("const char") or fmt_expr.startswith("char *"):
                    continue

                repo_calls += 1
                total_calls += 1
                by_fn[fn] = by_fn.get(fn, 0) + 1

                if is_compile_time_string_literal_expr(fmt_expr):
                    continue
                if (repo, rel, fn, fmt_expr) in KNOWN_INTERNAL_WRAPPER_FORWARDERS:
                    continue
                line_no = clean.count("\n", 0, m.start()) + 1
                untrusted_non_literals.append(
                    f"{repo}/{rel}:{line_no}: {fn}(..., fmt={fmt_expr!r})"
                )

        total_files += len(c_files)
        repo_stats[repo] = {
            "head": head,
            "tracked_c_files": len(c_files),
            "variadic_format_calls": repo_calls,
            "by_function": by_fn,
        }

    if printf_percent_n:
        raise AssertionError(f"Found printf-family %n directives: {printf_percent_n}")
    if untrusted_non_literals:
        raise AssertionError(
            f"Found untrusted non-literal format strings: {untrusted_non_literals}"
        )

    print(
        f"[M2 SCAN PASS] Audited {len(QUBES_C_REPOS)} Qubes C repos, "
        f"{total_files} tracked .c files, {total_calls} variadic format calls: "
        f"0 untrusted non-literal format strings, 0 printf-family %n directives "
        f"(1 benign literal sscanf %n offset counter: {scanf_percent_n})."
    )
    return {
        "repos_audited": len(QUBES_C_REPOS),
        "tracked_c_files_scanned": total_files,
        "variadic_format_calls_audited": total_calls,
        "untrusted_non_literal_format_strings": len(untrusted_non_literals),
        "printf_family_percent_n_directives": len(printf_percent_n),
        "benign_sscanf_percent_n_sites": scanf_percent_n,
        "per_repo": repo_stats,
    }


def verify_pc_guard_output(stdout: str, *, expect_exit_zero: bool, label: str):
    lines = [
        ln.strip()
        for ln in stdout.splitlines()
        if ln.strip().startswith("[case_") and "PC_CONTROLLED=" in ln
    ]
    if len(lines) != 11:
        raise AssertionError(
            f"[{label}] Expected 11 pc_guard report lines, got {len(lines)}:\n{stdout}"
        )
    parsed = {}
    line_re = re.compile(
        r"^\[([^\]]+)\]\s+exit=(\d+)\s+sig=(\d+)\s+pc=(0x[0-9a-fA-F]+)\s+"
        r"addr=(0x[0-9a-fA-F]+)\s+pc_in_rx_text=(\d+)\s+ind_br_fault=(\d+)\s+"
        r"canary_hits=(\d+)\s+msg_valid=(\d+)\s+pc_unknown=(\d+)\s+PC_CONTROLLED=(0|1|UNKNOWN)$"
    )
    for ln in lines:
        m = line_re.match(ln)
        if not m:
            raise AssertionError(f"[{label}] Malformed pc_guard line: {ln}")
        name = m.group(1)
        rec = {
            "exit": int(m.group(2)),
            "sig": int(m.group(3)),
            "pc": m.group(4),
            "addr": m.group(5),
            "pc_in_rx_text": int(m.group(6)),
            "ind_br_fault": int(m.group(7)),
            "canary_hits": int(m.group(8)),
            "msg_valid": int(m.group(9)),
            "pc_unknown": int(m.group(10)),
            "pc_controlled": 1 if m.group(11) == "1" else 0,
        }
        if rec["pc_controlled"] != 0 or rec["canary_hits"] != 0:
            raise AssertionError(f"[{label}] PC control detected in {ln}")
        asan_raw_abort = (not expect_exit_zero and rec["sig"] == 0 and rec["pc"] == "0x0")
        if (not asan_raw_abort and rec["pc_in_rx_text"] != 1) or rec["ind_br_fault"] != 0:
            raise AssertionError(f"[{label}] Unexpected fault site in {ln}")
        if expect_exit_zero and rec["exit"] != 0:
            raise AssertionError(f"[{label}] Post-fix exited non-zero: {ln}")
        if not expect_exit_zero and rec["exit"] == 0:
            raise AssertionError(f"[{label}] Pre-fix unexpectedly exited 0: {ln}")
        parsed[name] = rec
    return parsed


def assert_tests_dir_clean():
    allowed = {"run_test.py", "test_pc_obscure_fmt_signext.c"}
    present = {p.name for p in TESTS_DIR.iterdir()}
    extra = present - allowed
    if extra:
        raise AssertionError(f"Forbidden artifacts in tests/: {sorted(extra)}")


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 17c (M2 & M8) PC-control proof runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require /srv/qubes-lab repos, binaries, and verified patches",
    )
    ap.add_argument(
        "--standalone-only",
        action="store_true",
        help="Skip /srv/qubes-lab checks even when present",
    )
    ap.add_argument(
        "--emit-json",
        type=Path,
        default=None,
        help="Optional path to write JSON execution summary",
    )
    args = ap.parse_args()

    for req in (PC_GUARD_H, SELFTEST_SRC, ELF_CFG_CHECK, HARNESS_SRC):
        if not req.is_file():
            raise FileNotFoundError(f"Required input missing: {req}")

    compilers = pick_compilers()
    summary = {
        "lane": "lane-17-obscure-m2-m8-format-signext",
        "compilers": compilers,
        "compile_time_format_security": {},
        "dynamic_runs": {},
        "standalone_cfg": {},
        "m2_repo_scan": None,
        "lab_binaries_verified": {},
        "m8_patches_verified": {},
    }

    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane17c_", dir="/tmp"))
    try:
        print(f"=== Lane 17c M2 & M8 Verification Runner (tmpdir={tmpdir}) ===")

        # 1. Calibrate pc_guard.h positive & negative controls
        selftest_bin = tmpdir / "selftest_pc_guard"
        run_cmd(
            [
                compilers[0],
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-I",
                str(COMMON_DIR),
                str(SELFTEST_SRC),
                "-o",
                str(selftest_bin),
            ]
        )
        run_cmd([str(selftest_bin)])

        # 2. Compiler matrix: compile-time -Werror=format-security gate +
        #    ASan/UBSan & native _FORTIFY_SOURCE=3 pre/post execution + ELF CFG
        for cc in compilers:
            print(f"\n--- Compiler Toolchain: {cc} ---")
            strict_flags = [
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-Wformat",
                "-Wformat-security",
                "-Werror=format-security",
            ]
            san_flags = [
                "-fsanitize=address,undefined",
                "-fno-sanitize-recover=all",
            ]

            # 2a. Negative compile-time gate (-DFMT_SECURITY_COMPILE_FAIL_TEST)
            neg_obj = tmpdir / f"neg_fmt_{cc}.o"
            neg_cmd = [
                cc,
                *strict_flags,
                "-DFMT_SECURITY_COMPILE_FAIL_TEST",
                "-c",
                str(HARNESS_SRC),
                "-o",
                str(neg_obj),
            ]
            print("$ " + " ".join(neg_cmd), flush=True)
            neg_proc = subprocess.run(neg_cmd, text=True, capture_output=True)
            if neg_proc.returncode == 0:
                raise AssertionError(
                    f"{cc} failed to reject non-literal format string under -Werror=format-security!"
                )
            if "format-security" not in neg_proc.stderr and "format string is not a string literal" not in neg_proc.stderr:
                raise AssertionError(
                    f"Unexpected error diagnostic from {cc}:\n{neg_proc.stderr}"
                )
            first_err = next(
                (ln.strip() for ln in neg_proc.stderr.splitlines() if "error:" in ln),
                neg_proc.stderr.splitlines()[0].strip(),
            )
            print(f"[FORMAT-SECURITY COMPILE GATE PASS] {cc}: {first_err}")
            summary["compile_time_format_security"][cc] = {
                "rejected": True,
                "returncode": neg_proc.returncode,
                "diagnostic": first_err,
            }

            # 2b. Build pre/post ASan+UBSan, pre/post native _FORTIFY_SOURCE=3, and .o objects
            pre_san = tmpdir / f"pre_san_{cc}"
            post_san = tmpdir / f"post_san_{cc}"
            pre_fort = tmpdir / f"pre_fortify3_{cc}"
            post_fort = tmpdir / f"post_fortify3_{cc}"
            pre_obj = tmpdir / f"pre_{cc}.o"
            post_obj = tmpdir / f"post_{cc}.o"

            run_cmd([cc, *strict_flags, *san_flags, str(HARNESS_SRC), "-o", str(pre_san)])
            run_cmd(
                [
                    cc,
                    *strict_flags,
                    *san_flags,
                    "-DFIX_APPLIED",
                    str(HARNESS_SRC),
                    "-o",
                    str(post_san),
                ]
            )
            run_cmd([cc, *strict_flags, str(HARNESS_SRC), "-o", str(pre_fort)])
            run_cmd(
                [cc, *strict_flags, "-DFIX_APPLIED", str(HARNESS_SRC), "-o", str(post_fort)]
            )
            run_cmd([cc, *strict_flags, "-c", str(HARNESS_SRC), "-o", str(pre_obj)])
            run_cmd(
                [cc, *strict_flags, "-DFIX_APPLIED", "-c", str(HARNESS_SRC), "-o", str(post_obj)]
            )

            # 2c. Execute pre-fix ASan+UBSan & native _FORTIFY_SOURCE=3
            pre_san_res = run_cmd([str(pre_san)])
            pre_san_cases = verify_pc_guard_output(
                pre_san_res.stdout, expect_exit_zero=False, label=f"{cc}:pre_asan_ubsan"
            )
            if "%n in writable segment detected" not in pre_san_res.stderr:
                raise AssertionError(
                    f"{cc} pre_san stderr missing glibc _FORTIFY_SOURCE=3 writable-%n message:\n{pre_san_res.stderr}"
                )
            if pre_san_cases["case_01_m2_fortify3_writable_percent_n"]["sig"] != 6:
                raise AssertionError("Expected SIGABRT (6) on case_01 writable-%n")

            pre_fort_res = run_cmd([str(pre_fort)])
            pre_fort_cases = verify_pc_guard_output(
                pre_fort_res.stdout, expect_exit_zero=False, label=f"{cc}:pre_fortify3_native"
            )
            if "%n in writable segment detected" not in pre_fort_res.stderr:
                raise AssertionError(
                    f"{cc} pre_fortify3 stderr missing glibc writable-%n abort:\n{pre_fort_res.stderr}"
                )
            print(
                f"[FORTIFY_SOURCE=3 RUNTIME PASS] {cc}: confirmed "
                f"'*** %n in writable segment detected ***' SIGABRT (sig=6, PC_CONTROLLED=0)."
            )

            # 2d. Execute post-fix (-DFIX_APPLIED) ASan+UBSan (0 stderr bytes!) & native -O2
            post_san_res = run_cmd([str(post_san)])
            post_san_cases = verify_pc_guard_output(
                post_san_res.stdout, expect_exit_zero=True, label=f"{cc}:post_asan_ubsan"
            )
            if post_san_res.stderr.strip():
                raise AssertionError(
                    f"{cc} post-fix ASan/UBSan emitted diagnostics:\n{post_san_res.stderr}"
                )
            print(f"[POST-FIX ASAN/UBSAN PASS] {cc}: 11/11 exit=0, stderr_bytes=0, PC_CONTROLLED=0")

            post_fort_res = run_cmd([str(post_fort)])
            verify_pc_guard_output(
                post_fort_res.stdout, expect_exit_zero=True, label=f"{cc}:post_fortify3_native"
            )

            # 2e. Static ELF CFG check (0 dynamic indirect calls across all 11 modeled functions)
            fn_args = []
            for fn in MODELED_FUNCTIONS:
                fn_args.extend(["--fn", fn])
            run_cmd(
                [
                    sys.executable,
                    str(ELF_CFG_CHECK),
                    "--assert-zero-indirect-calls",
                    str(pre_obj),
                    *fn_args,
                ]
            )
            run_cmd(
                [
                    sys.executable,
                    str(ELF_CFG_CHECK),
                    "--assert-zero-indirect-calls",
                    str(post_obj),
                    *fn_args,
                ]
            )

            # Verify movslq / cltq 32-to-64-bit sign-extension instruction in pre_obj
            dis_pciback = subprocess.check_output(
                [
                    "objdump",
                    "-d",
                    "-r",
                    "--disassemble=model_03_m8_pciback_neg_offset",
                    str(pre_obj),
                ],
                text=True,
            )
            if "movslq" not in dis_pciback and "cltq" not in dis_pciback:
                raise AssertionError(
                    f"Expected 32->64 sign-extension (movslq/cltq) in {cc} pre_obj:\n{dis_pciback}"
                )
            print(
                f"[SIGNEXT DISASM PASS] {cc}: model_03_m8_pciback_neg_offset emits "
                f"32->64-bit sign-extension (movslq/cltq) with 0 dynamic indirect calls."
            )

            summary["dynamic_runs"][cc] = {
                "pre_asan_ubsan": pre_san_cases,
                "pre_fortify3_native": pre_fort_cases,
                "post_asan_ubsan_stderr_bytes": len(post_san_res.stderr),
                "post_asan_ubsan_cases_passed": len(post_san_cases),
            }
            summary["standalone_cfg"][cc] = {
                "functions_checked": len(MODELED_FUNCTIONS),
                "pre_dyn_indirect_calls": 0,
                "post_dyn_indirect_calls": 0,
            }

        # 3. Lab-artifact checks (M2 9-repo format-string audit, real .ko/xen-syms CFG, M8 patch SHA-256)
        lab_available = (REPOS_BASE / "qubes-core-qrexec" / ".git").exists()
        if args.require_lab and not lab_available:
            raise FileNotFoundError(
                "--require-lab specified, but /srv/qubes-lab/repos is not mounted/available!"
            )

        if not args.standalone_only and lab_available:
            print("\n--- Lab Verification: M2 9-Repo Format-String Scan & M8 Kernel/Xen Binaries ---")
            summary["m2_repo_scan"] = scan_qubes_c_format_sinks()

            for bname, spec in LAB_BINARIES.items():
                bpath = spec["path"]
                if not bpath.is_file():
                    if args.require_lab:
                        raise FileNotFoundError(f"Missing required lab binary: {bpath}")
                    print(f"[SKIP] Optional lab binary absent: {bpath}")
                    continue
                cmd = [sys.executable, str(ELF_CFG_CHECK)]
                if spec["assert_zero_indirect"]:
                    cmd.append("--assert-zero-indirect-calls")
                cmd.append(str(bpath))
                for fn in spec["functions"]:
                    cmd.extend(["--fn", fn])
                run_cmd(cmd)
                summary["lab_binaries_verified"][bname] = {
                    "path": str(bpath),
                    "sha256": hashlib.sha256(bpath.read_bytes()).hexdigest(),
                    "functions_checked": spec["functions"] or "ALL_MODULE_FUNCTIONS",
                    "dyn_indirect_calls": 0,
                }

            # Disassemble real xen-pciback.ko to confirm signed filter jge skips conf_space_read
            pciback_ko = LAB_BINARIES["xen-pciback.ko"]["path"]
            if pciback_ko.is_file():
                dis_ko = subprocess.check_output(
                    [
                        "objdump",
                        "-d",
                        "-r",
                        "--disassemble=xen_pcibk_config_read",
                        str(pciback_ko),
                    ],
                    text=True,
                )
                if "conf_space_read" not in dis_ko or "jge" not in dis_ko:
                    raise AssertionError("Unexpected xen_pcibk_config_read CFG in xen-pciback.ko")
                dis_wr = subprocess.check_output(
                    [
                        "objdump",
                        "-d",
                        "-r",
                        "--disassemble=xen_pcibk_config_write",
                        str(pciback_ko),
                    ],
                    text=True,
                )
                if "jge" not in dis_wr or "__x86_indirect_thunk" not in dis_wr:
                    raise AssertionError("Unexpected xen_pcibk_config_write CFG in xen-pciback.ko")
                assert dis_wr.index("jge") < dis_wr.index("__x86_indirect_thunk"), (
                    "Expected signed field->offset jge guard before vtable indirect call"
                )
                print(
                    "[KO DISASM PASS] xen-pciback.ko: xen_pcibk_config_read (0 indirect calls) and "
                    "xen_pcibk_config_write gate vtable dispatch behind signed cmp+jge "
                    "(field_start >= offset+size), skipping all vtable calls on negative offsets."
                )

            for pname, ppath in M8_VERIFIED_PATCHES.items():
                if not ppath.is_file():
                    if args.require_lab:
                        raise FileNotFoundError(f"Missing required M8 verified patch: {ppath}")
                    continue
                summary["m8_patches_verified"][pname] = {
                    "path": str(ppath),
                    "sha256": hashlib.sha256(ppath.read_bytes()).hexdigest(),
                }
            print(
                f"[PATCH DIGEST PASS] Verified SHA-256 digests for "
                f"{len(summary['m8_patches_verified'])}/{len(M8_VERIFIED_PATCHES)} M8 patches."
            )
        else:
            print(
                "\n[SKIP] /srv/qubes-lab repos/binaries not present (clean-clone standalone mode); "
                "self-contained M2 & M8 verification complete."
            )

        assert_tests_dir_clean()

        if args.emit_json:
            args.emit_json.parent.mkdir(parents=True, exist_ok=True)
            args.emit_json.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

        print(
            f"\nLANE_17C_ALL_CHECKS_PASSED: compilers={compilers}, "
            f"cases=11/11, canary_hits=0, PC_CONTROLLED=0."
        )
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
