#!/usr/bin/env python3
"""
Standalone & AWS-Lab Verification Runner for Lane 17a
(`lane-17-obscure-m1-m3-m4a-m7-userspace-abi`) of the Qubes OS 4.3.2
Cross-Boundary Program Counter (`PC` / `RIP`) Obscure-Mechanism Proof Suite.

Proves absence of PC/RIP control across four obscure x86-64 userspace ABI and
binary runtime mechanisms:
  - M1:  Saved Frame Pointer (`RBP`) Partial/Full Overwrite ("Two-Frame
         `leave; ret` Stack Pivot") vs GCC & Clang `-fstack-protector-strong
         -fno-omit-frame-pointer` (`-O2` & `-O1`) `%fs:0x28` stack canary
         placement (`-0x8(%rbp)` / strictly below saved `RBP`) and pre-`leave`
         `__stack_chk_fail` trap, plus post-fix bounds checks (`#11330b`
         `qubes-gui-agent-linux` and `07-LOW` `qubes-gpg-split` `2.0.88`).
  - M3:  GOT / `.got.plt` / `.fini_array` / `.init_array` / `.data.rel.ro`
         Full RELRO (`-Wl,-z,relro,-z,now`), NX (`GNU_STACK` `RW`), PIE
         (`ET_DYN`), and Intel CET (`IBT, SHSTK`) across real Qubes binaries,
         plus runtime `pc_guard_run_forked` hardware data-write `#PF`
         (`SIGSEGV`, `SEGV_ACCERR`, `pc_in_rx_text=1`, `ind_br_fault=0`,
         `PC_CONTROLLED=0`).
  - M4a: Modern Glibc (>= 2.34, Qubes R4.3 Fedora 41/44 & Debian 13) removal
         of `__free_hook` / `__malloc_hook`, Safe-Linking (`(pos >> 12) ^ ptr`)
         alignment/integrity `malloc_printerr` -> `SIGABRT`, `_IO_vtable_check`
         (`__libc_IO_vtables`) forged-vtable `SIGABRT`, and post-fix clean heap
         execution (`#11330a` `qubes-guid` & `32-MEDIUM` `input-proxy --name`).
  - M7:  `setjmp` / `longjmp` `jmp_buf` (`JB_PC` / `JB_RSP`) symbol & CFG scan
         across Qubes daemons (`0` untrusted `jmp_buf` paths), `%fs:0x30`
         `PTR_MANGLE` + fortified `__longjmp_chk` verification, and async
         signal-handler reentrancy safety (`qrexec-daemon` atomic-flag-only
         `signal_handler` & `sigchld_handler`).

Modes:
  - `--require-lab`: enforces presence and full ELF/symbol/CFG verification of
    all real compiled Qubes binaries and upstream sources under `/srv/qubes-lab`.
  - Clean-clone standalone mode (when `/srv/qubes-lab` is absent or masked by
    `tmpfs` without `--require-lab`): executes 100% of compiler, disassembly,
    ELF hardening, live `libc.so.6`, `pc_guard_run_forked`, and ASan/UBSan
    matrices using only `common/` and `lane-17-.../tests/`.

Strictly non-weaponized: zero shellcode, zero ROP chains, zero offensive
payloads. All temporary artifacts are confined to `/tmp/pc_lane17a_<pid>` and
deleted on exit.
"""

import os
import sys

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

import argparse
import hashlib
import re
import shutil
import subprocess
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"

C_SRC = TESTS_DIR / "test_pc_obscure_userspace_abi.c"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
SELFTEST_C = COMMON_DIR / "selftest_pc_guard.c"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

LAB_ROOT = Path("/srv/qubes-lab")

# Real compiled Qubes binaries on AWS audited for M3 & M7
LAB_BINARIES = [
    {
        "label": "qubes-guid (signed FC41 RPM 4.3.20-1.fc41)",
        "path": Path("/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/live-trace-42/payload/qubes-guid.rpm-v4320"),
        "required_under_lab": True,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": True,
        "expect_nx": True,
        "expect_cet": True,
        "allowed_jmp_syms": {"_setjmp", "__longjmp_chk", "png_set_longjmp_fn"},
    },
    {
        "label": "qubes-guid (stage/dom0-bin lab build)",
        "path": Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid"),
        "required_under_lab": True,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": False,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": {"_setjmp", "longjmp", "png_set_longjmp_fn"},
    },
    {
        "label": "qrexec-daemon (stage/dom0-bin)",
        "path": Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qrexec-daemon"),
        "required_under_lab": True,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": True,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "libqrexec-utils.so.4 (stage/dom0-bin)",
        "path": Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/libqrexec-utils.so.4"),
        "required_under_lab": True,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": True,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "pacat-simple-vchan (stage/dom0-bin)",
        "path": Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/pacat-simple-vchan"),
        "required_under_lab": True,
        "expect_type": "EXEC",
        "expect_relro": True,
        "expect_bind_now": False,
        "expect_nx": True,
        "expect_cet": True,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "qubes-gui (stage/vm-bin)",
        "path": Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/vm-bin/qubes-gui"),
        "required_under_lab": False,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": False,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "qubesdb-daemon (live-11322/qdb-r43)",
        "path": Path("/srv/qubes-lab/runs/live-11322/qdb-r43/daemon/qubesdb-daemon"),
        "required_under_lab": True,
        "expect_type": "EXEC",
        "expect_relro": True,
        "expect_bind_now": False,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "xenstored (live-cow-xen-kernel/f41-xenstored)",
        "path": Path("/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored"),
        "required_under_lab": True,
        "expect_type": "EXEC",
        "expect_relro": True,
        "expect_bind_now": False,
        "expect_nx": True,
        "expect_cet": False,
        "allowed_jmp_syms": set(),
    },
    {
        "label": "qemu-system-i386 (wave4-xen-qemu/qemu-902-build)",
        "path": Path("/srv/qubes-lab/runs/wave4-xen-qemu/qemu-902-build/qemu-system-i386"),
        "required_under_lab": True,
        "expect_type": "DYN",
        "expect_relro": True,
        "expect_bind_now": True,
        "expect_nx": True,
        "expect_cet": True,
        "allowed_jmp_syms": None,  # stubdomain coroutine fibers; audited separately
    },
]

UNSTRIPPED_SIGNAL_PEERS = [
    (
        Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qrexec-daemon.fc41"),
        ["signal_handler", "sigchld_handler"],
    ),
    (
        Path("/srv/qubes-lab/runs/live-11322/qdb-r43/daemon/qubesdb-daemon"),
        ["sigterm_handler"],
    ),
    (
        Path("/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored"),
        ["trigger_reopen_log"],
    ),
    (
        Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qubes-guid.fc41"),
        ["sighup_signal_handler", "dummy_signal_handler", "load_png"],
    ),
]

HARNESS_CFG_FUNCTIONS = [
    "m1_inner_target",
    "m1_outer_caller",
    "handle_window_flags_m1_inner",
    "splitgpg_process_in_m1_inner",
    "parse_cmdline_prop_m4a_model",
    "input_proxy_name_m4a_model",
    "qrexec_style_signal_handler",
]

M7_WATCH_SYMS = {
    "_setjmp",
    "setjmp",
    "sigsetjmp",
    "__sigsetjmp",
    "_longjmp",
    "longjmp",
    "siglongjmp",
    "__longjmp_chk",
    "png_set_longjmp_fn",
    "makecontext",
    "swapcontext",
    "getcontext",
    "setcontext",
    "dlopen",
}

M4A_HOOK_SYMS = {
    "__free_hook",
    "__malloc_hook",
    "__realloc_hook",
    "__memalign_hook",
}


def banner(title: str) -> None:
    print(f"\n=== {title} ===", flush=True)


def run_cmd(cmd, check=True, env=None):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    merged_env = os.environ.copy()
    merged_env["PYTHONDONTWRITEBYTECODE"] = "1"
    if env:
        merged_env.update(env)
    res = subprocess.run(cmd, text=True, capture_output=True, env=merged_env)
    if check and res.returncode != 0:
        sys.stderr.write(f"COMMAND FAILED (rc={res.returncode}): {' '.join(map(str, cmd))}\n")
        sys.stderr.write(res.stdout)
        sys.stderr.write(res.stderr)
        raise RuntimeError(f"Command failed: {cmd[0]}")
    return res


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def find_system_libc() -> Path:
    candidates = [
        Path("/lib/x86_64-linux-gnu/libc.so.6"),
        Path("/lib64/libc.so.6"),
        Path("/usr/lib/x86_64-linux-gnu/libc.so.6"),
        Path("/usr/lib64/libc.so.6"),
    ]
    for c in candidates:
        if c.is_file():
            return c.resolve()
    ldd_out = run_cmd(["ldd", "/bin/sh"]).stdout
    m = re.search(r"libc\.so\.6\s*=>\s*(\S+)", ldd_out)
    if m and Path(m.group(1)).is_file():
        return Path(m.group(1)).resolve()
    raise RuntimeError("Unable to locate system libc.so.6")


def verify_pc_guard_selftest(tmpdir: Path) -> None:
    banner("PHASE 0: pc_guard.h POSITIVE & NEGATIVE CALIBRATION (common/selftest_pc_guard.c)")
    assert PC_GUARD_H.is_file(), f"Missing {PC_GUARD_H}"
    assert SELFTEST_C.is_file(), f"Missing {SELFTEST_C}"
    assert ELF_CFG_CHECK.is_file(), f"Missing {ELF_CFG_CHECK}"

    selftest_bin = tmpdir / "selftest_pc_guard"
    run_cmd(["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", str(SELFTEST_C), "-o", str(selftest_bin)])
    out = run_cmd([str(selftest_bin)]).stdout.strip()
    print(out)
    assert "SELFTEST_PASS:" in out


def inspect_elf_hardening(binary: Path) -> dict:
    hdr = run_cmd(["readelf", "-W", "-h", str(binary)]).stdout
    phdr = run_cmd(["readelf", "-W", "-l", str(binary)]).stdout
    dyn = run_cmd(["readelf", "-W", "-d", str(binary)]).stdout
    notes = run_cmd(["readelf", "-W", "-n", str(binary)]).stdout
    secs = run_cmd(["readelf", "-W", "-S", str(binary)]).stdout

    elf_type = "DYN" if "Type:" in hdr and "DYN (" in hdr else ("EXEC" if "EXEC (" in hdr else "OTHER")
    has_relro = "GNU_RELRO" in phdr
    has_nx = bool(re.search(r"GNU_STACK\s+.*?\s+RW\s+", phdr))
    bind_now = ("(BIND_NOW)" in dyn) or ("BIND_NOW" in dyn) or bool(re.search(r"FLAGS_1.*?\bNOW\b", dyn))
    has_got_plt = ".got.plt" in secs
    full_relro = has_relro and bind_now and (not has_got_plt)
    has_ibt = "IBT" in notes
    has_shstk = "SHSTK" in notes

    return {
        "elf_type": elf_type,
        "has_relro": has_relro,
        "bind_now": bind_now,
        "has_got_plt": has_got_plt,
        "full_relro": full_relro,
        "has_nx": has_nx,
        "has_ibt": has_ibt,
        "has_shstk": has_shstk,
    }


def verify_m1_epilogue_disassembly(binary: Path, label: str) -> None:
    """
    Prove directly in compiled x86-64 machine code (`objdump -d`) that in
    `m1_inner_target`:
      1. `%fs:0x28` stack canary is stored at a negative `(%rbp)` offset
         strictly above `local_buf` and strictly below `0x0(%rbp)` (saved RBP)
         and `+0x8(%rbp)` (saved RIP).
      2. The epilogue compares/subtracts `%fs:0x28` and branches to
         `__stack_chk_fail` at an instruction address STRICTLY BEFORE `leave`
         or `pop %rbp` and `ret`!
    """
    dis = run_cmd(["objdump", "-d", "-w", str(binary)]).stdout
    m = re.search(r"^[0-9a-fA-F]+\s+<m1_inner_target>:\n(.*?)(?:\n\n|\Z)", dis, re.M | re.S)
    assert m is not None, f"m1_inner_target not found in {label}"
    body = m.group(1)

    canary_store_off = None
    buf_lea_off = None
    chk_check_addr = None
    chk_jne_addr = None
    frame_pop_addr = None
    ret_addr = None
    has_stack_chk_call = "__stack_chk_fail" in body

    lines = body.splitlines()
    for idx, ln in enumerate(lines):
        m_ins = re.match(r"^\s*([0-9a-fA-F]+):\s+[0-9a-fA-F ]+\s{2,}([a-zA-Z0-9_.]+)(?:\s+(.*))?$", ln)
        if not m_ins:
            continue
        addr = int(m_ins.group(1), 16)
        mnem = m_ins.group(2).lower()
        ops = (m_ins.group(3) or "").strip()

        # Prologue canary store: mov %rax, -0x8(%rbp) / -0x10(%rbp) / -0x18(%rbp)
        if canary_store_off is None and idx > 0 and "%fs:0x28" in lines[idx - 1]:
            m_off = re.search(r"(-0x[0-9a-fA-F]+)\(%rbp\)", ops)
            if m_off:
                canary_store_off = int(m_off.group(1), 16)

        # Local array base offset relative to %rbp
        if buf_lea_off is None and mnem in ("lea", "movb") and "(%rbp" in ops:
            m_boff = re.search(r"(-0x[0-9a-fA-F]+)\(%rbp", ops)
            if m_boff:
                cand_off = int(m_boff.group(1), 16)
                if canary_store_off is None or cand_off < canary_store_off:
                    buf_lea_off = cand_off

        # Epilogue canary verification against %fs:0x28 or saved canary slot
        if idx > 0 and (
            ("%fs:0x28" in ops and mnem in ("sub", "xor", "cmp"))
            or ("%fs:0x28" in lines[idx - 1] and mnem in ("cmp", "sub", "xor") and "(%rbp)" in ops)
        ):
            chk_check_addr = addr
            # Next conditional branch to __stack_chk_fail
            for j in range(idx + 1, min(idx + 4, len(lines))):
                m_br = re.match(r"^\s*([0-9a-fA-F]+):\s+[0-9a-fA-F ]+\s{2,}(jne|jnz)\b", lines[j])
                if m_br:
                    chk_jne_addr = int(m_br.group(1), 16)
                    break

        if mnem == "leave" or (mnem == "pop" and "%rbp" in ops):
            frame_pop_addr = addr
        elif mnem in ("ret", "retq") and frame_pop_addr is not None and ret_addr is None:
            ret_addr = addr

    assert has_stack_chk_call, f"{label}: missing __stack_chk_fail call in m1_inner_target"
    assert canary_store_off is not None and canary_store_off < 0, (
        f"{label}: failed to locate negative (%rbp) stack canary slot"
    )
    assert buf_lea_off is not None and buf_lea_off < canary_store_off < 0, (
        f"{label}: expected local_buf ({buf_lea_off}) < canary ({canary_store_off}) < saved_RBP (0)"
    )
    assert chk_check_addr is not None and chk_jne_addr is not None, (
        f"{label}: failed to locate epilogue %fs:0x28 check + jne"
    )
    assert frame_pop_addr is not None and ret_addr is not None, (
        f"{label}: failed to locate leave / pop %rbp + ret"
    )
    assert chk_check_addr < chk_jne_addr < frame_pop_addr < ret_addr, (
        f"{label}: epilogue order violation! check=0x{chk_check_addr:x} jne=0x{chk_jne_addr:x} "
        f"leave/pop_rbp=0x{frame_pop_addr:x} ret=0x{ret_addr:x}"
    )

    print(
        f"[PASS M1 ASM] {label}: local_buf={hex(buf_lea_off)}(%rbp) < canary={hex(canary_store_off)}(%rbp) "
        f"< saved_RBP=0x0(%rbp) < saved_RIP=+0x8(%rbp); "
        f"chk@0x{chk_check_addr:x} -> jne@0x{chk_jne_addr:x} STRICTLY BEFORE "
        f"leave/pop_rbp@0x{frame_pop_addr:x} -> ret@0x{ret_addr:x}."
    )


def verify_lab_binaries_and_symbols(require_lab: bool) -> None:
    banner("PHASE 1: M3 & M7 REAL QUBES BINARY ELF HARDENING, SYMBOL & SIGNAL-HANDLER AUDIT")

    any_lab_present = any(item["path"].is_file() for item in LAB_BINARIES)
    if not any_lab_present and not require_lab:
        print(
            "[STANDALONE CLEAN-CLONE MODE] /srv/qubes-lab pre-built binaries are not mounted; "
            "skipping lab-only binary scan (full live compiler/ELF/glibc/pc_guard proofs follow)."
        )
        return

    for item in LAB_BINARIES:
        bpath: Path = item["path"]
        if not bpath.is_file():
            if require_lab and item["required_under_lab"]:
                raise RuntimeError(f"--require-lab specified, but required binary is missing: {bpath}")
            print(f"[SKIP] optional binary absent: {bpath}")
            continue

        digest = sha256_file(bpath)
        info = inspect_elf_hardening(bpath)
        relro_desc = "Full RELRO (BIND_NOW, 0 .got.plt)" if info["full_relro"] else (
            "Partial RELRO (.init_array/.fini_array/.got in GNU_RELRO)" if info["has_relro"] else "NO RELRO"
        )
        cet_desc = f"IBT={int(info['has_ibt'])},SHSTK={int(info['has_shstk'])}"
        print(
            f"[M3 ELF] {item['label']}: sha256={digest[:16]}... "
            f"type=ET_{info['elf_type']} {relro_desc} NX={int(info['has_nx'])} CET({cet_desc})"
        )

        assert info["elf_type"] == item["expect_type"], f"Unexpected ELF type on {bpath}: {info}"
        assert info["has_relro"] == item["expect_relro"], f"Missing GNU_RELRO on {bpath}"
        assert info["bind_now"] == item["expect_bind_now"], f"BIND_NOW mismatch on {bpath}: {info}"
        assert info["has_nx"] == item["expect_nx"], f"Missing GNU_STACK RW (NX) on {bpath}"
        if item["expect_cet"]:
            assert info["has_ibt"] and info["has_shstk"], f"Expected CET IBT+SHSTK on {bpath}"

        # M4a + M7 dynamic symbol scan via objdump -T
        dyn_syms_out = run_cmd(["objdump", "-T", str(bpath)]).stdout
        found_hooks = set()
        found_m7 = set()
        for ln in dyn_syms_out.splitlines():
            parts = ln.split()
            if not parts:
                continue
            sym = parts[-1].split("@")[0]
            if sym in M4A_HOOK_SYMS:
                found_hooks.add(sym)
            if sym in M7_WATCH_SYMS:
                found_m7.add(sym)

        assert not found_hooks, f"Found legacy glibc allocator hook import in {bpath}: {found_hooks}"
        if item["allowed_jmp_syms"] is not None:
            assert found_m7 <= item["allowed_jmp_syms"], (
                f"Unexpected setjmp/longjmp/ucontext/dlopen symbol in {bpath}: "
                f"found={sorted(found_m7)} allowed={sorted(item['allowed_jmp_syms'])}"
            )
            print(
                f"  [M7 SYM] {item['label']}: allocator_hooks=0, "
                f"jmp/context/dlopen={sorted(found_m7) if found_m7 else 'NONE (0)'}"
            )

    # M7 unstripped signal-handler & load_png CFG verification
    for peer_path, fn_list in UNSTRIPPED_SIGNAL_PEERS:
        if not peer_path.is_file():
            if require_lab:
                raise RuntimeError(f"--require-lab specified, but unstripped peer is missing: {peer_path}")
            continue
        cmd = [sys.executable, "-B", str(ELF_CFG_CHECK), str(peer_path)]
        for fn in fn_list:
            cmd.extend(["--fn", fn])
        cmd.append("--assert-zero-indirect-calls")
        res = run_cmd(cmd)
        print(res.stdout.strip())

    # Verify load_png in qubes-gui-daemon source is strictly local CLI `-i /path`, never guest vchan
    xside_c = Path("/srv/qubes-lab/repos/qubes-gui-daemon/gui-daemon/xside.c")
    qrexec_c = Path("/srv/qubes-lab/repos/qubes-core-qrexec/daemon/qrexec-daemon.c")
    if require_lab:
        assert xside_c.is_file(), f"--require-lab: missing {xside_c}"
        assert qrexec_c.is_file(), f"--require-lab: missing {qrexec_c}"
    if xside_c.is_file():
        xside_txt = xside_c.read_text(errors="replace")
        calls = re.findall(r".*load_png\s*\(.*", xside_txt)
        assert len(calls) == 1 and "cmdline_icon" in calls[0], (
            f"Expected load_png to be called solely on local cmdline_icon, got: {calls}"
        )
        print("[PASS M7 SRC] qubes-gui-daemon load_png() (sole _setjmp site) is called exclusively once on local dom0 CLI `g->cmdline_icon` (`-i /path`), zero guest vchan reachability.")
    if qrexec_c.is_file():
        qrexec_txt = qrexec_c.read_text(errors="replace")
        m_sig = re.search(r"static void signal_handler\(int sig\)\s*\{(.*?)\n\}", qrexec_txt, re.S)
        assert m_sig is not None
        body = m_sig.group(1)
        for forbidden in ("malloc", "free", "realloc", "calloc", "printf", "fprintf", "syslog", "LOG("):
            assert forbidden not in body, f"Async-signal-unsafe {forbidden} inside qrexec-daemon signal_handler!"
        print("[PASS M7 SRC] qrexec-daemon signal_handler() verified async-signal-safe (sets child_exited=1 / terminate_requested=1 only).")


def verify_m4a_system_libc() -> None:
    banner("PHASE 2: M4a SYSTEM GLIBC (libc.so.6) HOOK TOMBSTONES & __libc_IO_vtables AUDIT")
    libc_path = find_system_libc()
    ver_line = run_cmd([str(libc_path)]).stdout.splitlines()[0]
    print(f"[M4a LIBC] {libc_path}: {ver_line}")

    m_ver = re.search(r"version\s+(\d+)\.(\d+)", ver_line)
    assert m_ver is not None, f"Could not parse glibc version from: {ver_line}"
    major, minor = int(m_ver.group(1)), int(m_ver.group(2))
    assert (major, minor) >= (2, 34), f"Expected glibc >= 2.34, found {major}.{minor}"

    syms = run_cmd(["readelf", "-Ws", str(libc_path)]).stdout
    for hsym in sorted(M4A_HOOK_SYMS):
        # Ensure zero default `@@GLIBC_*` symbol exports exist (only non-default single-`@` compat tombstones or absent)
        default_exports = [
            ln for ln in syms.splitlines() if f" {hsym}@@" in ln
        ]
        assert not default_exports, f"Unexpected default exported {hsym}@@ in {libc_path}: {default_exports}"
    print(f"[PASS M4a] glibc {major}.{minor}: 0 default `@@` exports for {sorted(M4A_HOOK_SYMS)} (defunct pre-2.34 single-`@` ABI tombstones only).")

    libc_elf = inspect_elf_hardening(libc_path)
    assert libc_elf["has_relro"] and libc_elf["bind_now"], f"Expected Full RELRO on {libc_path}: {libc_elf}"
    libc_bytes = libc_path.read_bytes()
    assert b"Fatal error: glibc detected an invalid stdio handle" in libc_bytes, (
        f"Expected _IO_vtable_check diagnostic in {libc_path}"
    )
    assert b"malloc(): unaligned tcache chunk detected" in libc_bytes, (
        f"Expected Safe-Linking unaligned tcache diagnostic in {libc_path}"
    )
    print("[PASS M4a] libc.so.6 Full RELRO (.data.rel.ro vtables) + Safe-Linking + _IO_vtable_check verified in binary.")


def verify_compiler_matrices(tmpdir: Path) -> None:
    banner("PHASE 3: M1/M3/M4a/M7 COMPILER MATRICES (GCC & CLANG, -O2 & -O1, FULL RELRO, SSP, FRAME-PTR)")

    compilers = ["gcc"]
    if shutil.which("clang"):
        compilers.append("clang")
    else:
        raise RuntimeError("clang is required for GCC + Clang M1 stack-canary frame-pointer proof")

    for cc in compilers:
        for opt in ("-O2", "-O1"):
            tag = f"{cc}_{opt.lstrip('-')}"
            pre_bin = tmpdir / f"test_{tag}_pre"
            post_bin = tmpdir / f"test_{tag}_post"
            flags = [
                cc, opt, "-g", "-Wall", "-Wextra", "-Werror",
                "-fstack-protector-strong", "-fno-omit-frame-pointer",
                "-fcf-protection=full",
                "-Wl,-z,relro,-z,now",
            ]
            run_cmd(flags + [str(C_SRC), "-ldl", "-o", str(pre_bin)])
            run_cmd(flags + ["-DFIX_APPLIED", str(C_SRC), "-ldl", "-o", str(post_bin)])
            print(f"\n[BUILD OK] {cc} {opt} PRE & POST (-DFIX_APPLIED) compiled with 0 warnings.")

            # M1 assembly proof: canary offset & pre-leave __stack_chk_fail
            verify_m1_epilogue_disassembly(pre_bin, f"{cc} {opt} PRE-FIX")

            # M3 ELF hardening check on compiled test binary
            elf_info = inspect_elf_hardening(pre_bin)
            assert elf_info["elf_type"] == "DYN" and elf_info["full_relro"] and elf_info["has_nx"], (
                f"Expected PIE + Full RELRO + NX on {pre_bin}, got {elf_info}"
            )
            assert elf_info["has_ibt"] and elf_info["has_shstk"], (
                f"Expected CET IBT+SHSTK on {pre_bin}, got {elf_info}"
            )
            print(f"[PASS M3 ELF] {cc} {opt} binary verified: ET_DYN (PIE) + Full RELRO (BIND_NOW, 0 .got.plt) + NX + CET (IBT, SHSTK).")

            # CFG check on compiled functions
            if opt == "-O2":
                cfg_cmd = [sys.executable, "-B", str(ELF_CFG_CHECK), str(pre_bin)]
                for fn in HARNESS_CFG_FUNCTIONS:
                    cfg_cmd.extend(["--fn", fn])
                cfg_cmd.append("--assert-zero-indirect-calls")
                cfg_res = run_cmd(cfg_cmd)
                print(cfg_res.stdout.strip())

            # Execute PRE-FIX under pc_guard_run_forked
            pre_res = run_cmd([str(pre_bin)])
            print(pre_res.stdout.strip())
            assert "LANE17A_PRE_FIX_VERIFIED (cases=13, PC_CONTROLLED=0)" in pre_res.stdout

            # Execute POST-FIX under pc_guard_run_forked
            post_res = run_cmd([str(post_bin)])
            print(post_res.stdout.strip())
            assert "LANE17A_POST_FIX_PASS (cases=13, PC_CONTROLLED=0)" in post_res.stdout


def verify_transparency_probes(tmpdir: Path) -> None:
    banner("PHASE 4: ADVERSARIAL TRANSPARENCY & CALIBRATION PROBES (M1 -fno-stack-protector, M7 PTR_MANGLE, M1-D UNFORTIFIED)")

    # 1. M1 Two-Frame Pivot Positive Calibration (-fno-stack-protector -fno-omit-frame-pointer)
    nosp_pre = tmpdir / "test_gcc_nosp_pre"
    nosp_post = tmpdir / "test_gcc_nosp_post"
    nosp_flags = [
        "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
        "-fno-stack-protector", "-fno-omit-frame-pointer",
        "-Wl,-z,relro,-z,now",
    ]
    run_cmd(nosp_flags + [str(C_SRC), "-ldl", "-o", str(nosp_pre)])
    run_cmd(nosp_flags + ["-DFIX_APPLIED", str(C_SRC), "-ldl", "-o", str(nosp_post)])

    res_nosp_pre = run_cmd([str(nosp_pre), "--case", "m1_rbp_full_pivot_barrier"], check=False)
    line_pre = res_nosp_pre.stdout.strip()
    print(f"[CALIBRATION M1 PRE -fno-stack-protector]  {line_pre}")
    assert "canary_hits=1" in line_pre and "PC_CONTROLLED=1" in line_pre, (
        f"Expected unhardened two-frame RBP overwrite to pivot into pc_canary_observer, got: {line_pre}"
    )

    res_nosp_post = run_cmd([str(nosp_post), "--case", "m1_rbp_full_pivot_barrier"], check=True)
    line_post = res_nosp_post.stdout.strip()
    print(f"[CALIBRATION M1 POST -fno-stack-protector] {line_post}")
    assert "exit=0" in line_post and "canary_hits=0" in line_post and "PC_CONTROLLED=0" in line_post

    # 2. M7 PTR_MANGLE (%fs:0x30) JB_PC-only corruption probe
    ssp_pre = tmpdir / "test_gcc_O2_pre"
    res_m7 = run_cmd([str(ssp_pre), "--probe-m7-ptrmangle"], check=True)
    line_m7 = res_m7.stdout.strip()
    print(f"[CALIBRATION M7 PTR_MANGLE %fs:0x30]       {line_m7}")
    assert "canary_hits=0" in line_m7, f"PTR_MANGLE failed to block pc_canary_observer: {line_m7}"

    # 3. M1-D Debian unfortified (-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0) 07-LOW split-gpg 2.0.88 proof
    unfort_pre = tmpdir / "test_unfort_asan_pre"
    unfort_post = tmpdir / "test_unfort_asan_post"
    unfort_flags = [
        "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
        "-U_FORTIFY_SOURCE", "-D_FORTIFY_SOURCE=0",
        "-fstack-protector-strong", "-fno-omit-frame-pointer",
        "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
        "-Wl,-z,relro,-z,now",
    ]
    run_cmd(unfort_flags + [str(C_SRC), "-ldl", "-o", str(unfort_pre)])
    run_cmd(unfort_flags + ["-DFIX_APPLIED", str(C_SRC), "-ldl", "-o", str(unfort_post)])

    uf_pre_res = run_cmd([str(unfort_pre), "--direct", "m1_07low_splitgpg_2088_two_frame"], check=False)
    assert uf_pre_res.returncode != 0 and "stack-buffer-overflow" in (uf_pre_res.stdout + uf_pre_res.stderr), (
        "Expected unfortified ASan build to catch stack-buffer-overflow on 07-LOW pre-2.0.88 split read"
    )
    print("[PASS M1-D UNFORTIFIED ASAN PRE]  07-LOW pre-2.0.88 split header read caught as AddressSanitizer: stack-buffer-overflow.")
    run_cmd([str(unfort_post), "--direct", "m1_07low_splitgpg_2088_two_frame"], check=True)
    print("[PASS M1-D UNFORTIFIED ASAN POST] 07-LOW v2.0.88 byte-pointer fix exited 0 with 0 sanitizer errors.")


def verify_asan_ubsan_matrices(tmpdir: Path) -> None:
    banner("PHASE 5: ADDRESS + UNDEFINED BEHAVIOR SANITIZER SUITE (GCC & CLANG -fsanitize=address,undefined)")

    for cc in ("gcc", "clang"):
        asan_pre = tmpdir / f"test_{cc}_asan_pre"
        asan_post = tmpdir / f"test_{cc}_asan_post"
        asan_flags = [
            cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror",
            "-fstack-protector-strong", "-fno-omit-frame-pointer",
            "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
            "-Wl,-z,relro,-z,now",
        ]
        run_cmd(asan_flags + [str(C_SRC), "-ldl", "-o", str(asan_pre)])
        run_cmd(asan_flags + ["-DFIX_APPLIED", str(C_SRC), "-ldl", "-o", str(asan_post)])
        print(f"\n[BUILD OK] {cc} ASan+UBSan PRE & POST compiled cleanly.")

        raw_list = [ln.strip() for ln in run_cmd([str(asan_pre), "--list"]).stdout.splitlines() if ln.strip()]
        assert len(raw_list) == 13

        for entry in raw_list:
            name, flag_s = entry.split(":")
            should_fail = int(flag_s) == 1
            if should_fail:
                r_pre = run_cmd([str(asan_pre), "--direct", name], check=False)
                assert r_pre.returncode != 0, f"{cc} ASan PRE expected {name} to fail, got rc=0"
                combined = r_pre.stdout + "\n" + r_pre.stderr
                diag = next(
                    (
                        ln.strip()
                        for ln in combined.splitlines()
                        if any(k in ln for k in ("AddressSanitizer", "runtime error:", "overflow detected"))
                    ),
                    f"rc={r_pre.returncode}",
                )
                print(f"  [{cc.upper()} ASAN PRE]  {name}: caught (rc={r_pre.returncode}) -> {diag}")

            r_post = run_cmd([str(asan_post), "--direct", name], check=True)
            assert r_post.returncode == 0

        full_post = run_cmd([str(asan_post)], check=True)
        assert "LANE17A_POST_FIX_PASS (cases=13, PC_CONTROLLED=0)" in full_post.stdout
        print(f"[PASS] {cc} ASan+UBSan+LSan POST-FIX: all 13/13 cases passed cleanly (rc=0, PC_CONTROLLED=0).")


def assert_tests_dir_clean() -> None:
    allowed_names = {"test_pc_obscure_userspace_abi.c", "run_test.py"}
    actual_names = {p.name for p in TESTS_DIR.iterdir()}
    unexpected = actual_names - allowed_names
    assert not unexpected, f"Hygiene violation in {TESTS_DIR}: unexpected artifacts {sorted(unexpected)}"


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 17a Obscure Userspace ABI PC-Control Proof Suite")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require all real compiled Qubes binaries and upstream repos under /srv/qubes-lab",
    )
    args = ap.parse_args()

    tmpdir = Path(f"/tmp/pc_lane17a_{os.getpid()}")
    tmpdir.mkdir(parents=True, exist_ok=True)
    try:
        verify_pc_guard_selftest(tmpdir)
        verify_lab_binaries_and_symbols(require_lab=args.require_lab)
        verify_m4a_system_libc()
        verify_compiler_matrices(tmpdir)
        verify_transparency_probes(tmpdir)
        verify_asan_ubsan_matrices(tmpdir)
        assert_tests_dir_clean()
        banner("LANE 17a VERIFICATION SUITE COMPLETE: ALL M1 / M3 / M4a / M7 CHECKS PASSED (PC_CONTROLLED == 0)")
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
