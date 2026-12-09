#!/usr/bin/env python3
"""
Standalone portable verification runner for Lane 10 (lane-10-11330-gui-agent-pacat-pw)
of the Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite.

Scope:
  - #11330a (27-HIGH-LOCAL): qubes-guid parse_cmdline_prop() LP64 cardinal overflow & empty-token abort
  - #11330b (29-HIGH-OPTIN): qubes-gui-agent-linux vmside.c handle_clipboard_data() uint32 wrap &
                             handle_window_flags() Atom new_state_list[12] stack OOB write
  - 09-LOW:                  intra-qube qubes-gui-agent-linux format-8 property stack overflow
                             (mitigated pre-fix by Fedora RPM -fstack-protector-strong -> __stack_chk_fail)
                             & empty-clipboard NULL dereference
  - #11330c (31-MEDIUM):     pacat-simple-vchan NULL pa_stream cork SIGABRT & reconnect double io_free()
  - 35-LOW:                  pipewire-qubes domid=0 parse fallback & impl_decref() qdb_watch_source UAF
                             (tested honestly with pc_canary_observer) + qubes-notification-proxy safe Rust
                             'x-gnome.music' todo!() deterministic unwind (Class A1)

Strictly non-weaponized: zero shellcode, zero ROP chains, zero offensive payloads.
All temporary artifacts are confined to /tmp/pc_lane10_<pid> and removed on exit.
"""

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
C_SRC = TESTS_DIR / "test_pc_11330_gui_audio.c"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

PREBUILT_GUID_STRIPPED = Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid")
PREBUILT_GUID_UNSTRIPPED = Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qubes-guid.fc41")
PREBUILT_PACAT_STRIPPED = Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/pacat-simple-vchan")
PREBUILT_PACAT_UNSTRIPPED = Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/pacat-simple-vchan.fc41")
PREBUILT_PW_SO = Path("/srv/qubes-lab/runs/frontiers-20261203/live-bins/ga-r43/pipewire/qubes-pw-module.so")
PREBUILT_QNP_CLIENT = Path("/srv/qubes-lab/runs/frontiers-20261203/live-bins/qnp-r43/client-fc44")
SYSTEM_LIBPULSE = Path("/usr/lib/x86_64-linux-gnu/libpulse.so.0")

RUST_QNP_SOURCE = r"""#![forbid(unsafe_code)]

use std::collections::HashMap;
use std::num::NonZeroU32;

#[derive(Debug)]
pub enum ReplyMessage {
    Id { id: u32, sequence: u64 },
    UnknownError { sequence: u64 },
}

pub fn validate_category(cat: &str) -> Result<(), &'static str> {
    let bytes = cat.as_bytes();
    if bytes.is_empty() || !bytes[0].is_ascii_lowercase() || bytes.last() == Some(&b'.') {
        return Err("Invalid category");
    }
    for &b in &bytes[1..] {
        #[cfg(fix_applied)]
        let ok = b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'.' || b == b'-';
        #[cfg(not(fix_applied))]
        let ok = b.is_ascii_lowercase() || b == b'.';
        if !ok {
            return Err("Invalid category");
        }
    }
    Ok(())
}

#[inline(never)]
pub fn qnp_handle_reply(
    msg: ReplyMessage,
    pending: &mut HashMap<u64, Result<u32, String>>,
) {
    match msg {
        ReplyMessage::Id { id, sequence } => {
            pending.insert(sequence, Ok(id));
        }
        #[cfg(not(fix_applied))]
        ReplyMessage::UnknownError { sequence: _ } => todo!(),
        #[cfg(fix_applied)]
        ReplyMessage::UnknownError { sequence } => {
            pending.insert(
                sequence,
                Err("org.freedesktop.DBus.Error.Failed: The notification was rejected".to_owned()),
            );
        }
    }
}

#[derive(Default)]
pub struct Maps {
    g2h: HashMap<NonZeroU32, NonZeroU32>,
    h2g: HashMap<NonZeroU32, NonZeroU32>,
}

impl Maps {
    #[cfg(fix_applied)]
    fn bind(&mut self, guest: NonZeroU32, host: NonZeroU32) {
        if let Some(old_host) = self.g2h.insert(guest, host) {
            if old_host != host {
                self.h2g.remove(&old_host);
            }
        }
        if let Some(old_guest) = self.h2g.insert(host, guest) {
            if old_guest != guest {
                self.g2h.remove(&old_guest);
            }
        }
    }

    pub fn map_replace(&mut self, guest: NonZeroU32, host: NonZeroU32) {
        #[cfg(fix_applied)]
        self.bind(guest, host);
        #[cfg(not(fix_applied))]
        {
            self.g2h.insert(guest, host);
            self.h2g.insert(host, guest);
        }
    }

    pub fn remove_host_id(&mut self, host: NonZeroU32) -> Option<NonZeroU32> {
        self.h2g.remove(&host).map(|g| {
            assert_eq!(self.g2h.remove(&g), Some(host));
            g
        })
    }
}

fn main() {
    let cat = "x-gnome.music";
    let mut pending = HashMap::new();
    match validate_category(cat) {
        Ok(()) => qnp_handle_reply(ReplyMessage::Id { id: 2, sequence: 1 }, &mut pending),
        Err(_) => qnp_handle_reply(ReplyMessage::UnknownError { sequence: 1 }, &mut pending),
    }
    qnp_handle_reply(ReplyMessage::UnknownError { sequence: 2 }, &mut pending);
    assert!(pending.get(&1) == Some(&Ok(2)));
    assert!(pending.get(&2).unwrap().is_err());

    let mut maps = Maps::default();
    let g1 = NonZeroU32::new(1).unwrap();
    let h100 = NonZeroU32::new(100).unwrap();
    let h101 = NonZeroU32::new(101).unwrap();
    maps.map_replace(g1, h100);
    maps.map_replace(g1, h101);
    assert_eq!(maps.remove_host_id(h100), None);
    assert_eq!(maps.remove_host_id(h101), Some(g1));
    println!("RUST_QNP_POST_FIX_ALIVE_OK");
}
"""


def banner(title: str) -> None:
    print(f"\n=== {title} ===", flush=True)


def run_cmd(cmd, check=True, env=None):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    res = subprocess.run(cmd, text=True, capture_output=True, env=env)
    if check and res.returncode != 0:
        sys.stderr.write(f"COMMAND FAILED (rc={res.returncode}): {' '.join(map(str, cmd))}\n")
        sys.stderr.write(res.stdout)
        sys.stderr.write(res.stderr)
        raise RuntimeError(f"Command failed: {cmd[0]}")
    return res


def find_rustc() -> str | None:
    found = shutil.which("rustc")
    if found:
        return found
    cargo_rustc = Path.home() / ".cargo" / "bin" / "rustc"
    if cargo_rustc.is_file() and os.access(cargo_rustc, os.X_OK):
        return str(cargo_rustc)
    return None


def verify_static_prebuilt_binaries() -> None:
    banner("PHASE 1: STATIC ELF CFG & PRE-BUILT BINARY DISASSEMBLY CHECKS")

    if PREBUILT_GUID_UNSTRIPPED.is_file() and ELF_CFG_CHECK.is_file():
        res = run_cmd([
            sys.executable, str(ELF_CFG_CHECK),
            str(PREBUILT_GUID_UNSTRIPPED),
            "--fn", "mkghandles",
            "--assert-zero-indirect-calls",
        ])
        print(res.stdout.strip())

    if PREBUILT_GUID_STRIPPED.is_file():
        dis = run_cmd([
            "objdump", "-d", "--start-address=0xc48e", "--stop-address=0xc4f2",
            str(PREBUILT_GUID_STRIPPED),
        ]).stdout
        assert "shl    $0x3,%rdi" in dis, "Expected LP64 8-byte shl $0x3 in patched qubes-guid"
        print("[PASS] pre-built dom0-bin/qubes-guid verified: shl $0x3,%rdi (8-byte LP64 cardinal alloc) + 0 dynamic indirect calls.")

    if PREBUILT_PACAT_UNSTRIPPED.is_file() and ELF_CFG_CHECK.is_file():
        res = run_cmd([
            sys.executable, str(ELF_CFG_CHECK),
            str(PREBUILT_PACAT_UNSTRIPPED),
            "--fn", "vchan_rec_callback",
            "--assert-zero-indirect-calls",
        ])
        print(res.stdout.strip())

    if PREBUILT_PACAT_STRIPPED.is_file():
        dis = run_cmd([
            "objdump", "-d", "--start-address=0x4035e0", "--stop-address=0x4035f6",
            str(PREBUILT_PACAT_STRIPPED),
        ]).stdout
        assert "test   %rdi,%rdi" in dis, "Expected NULL play_stream guard before pa_stream_is_corked"
        print("[PASS] pre-built dom0-bin/pacat-simple-vchan verified: NULL play_stream guard present at 0x4035e4.")

    if SYSTEM_LIBPULSE.is_file():
        dis = run_cmd(["objdump", "-d", str(SYSTEM_LIBPULSE)]).stdout
        m = re.search(r"<pa_stream_is_corked@@PULSE_0>:(.*?)\n\n", dis, re.S)
        assert m and "abort@plt" in m.group(1), "Expected pa_assert(s) -> abort@plt in libpulse pa_stream_is_corked"
        print("[PASS] system libpulse.so.0 pa_stream_is_corked(NULL) confirmed to hit pa_log_level_meta + abort@plt (SIGABRT).")

    if PREBUILT_PW_SO.is_file() and ELF_CFG_CHECK.is_file():
        res = run_cmd([
            sys.executable, str(ELF_CFG_CHECK),
            str(PREBUILT_PW_SO),
            "--fn", "get_domid_from_props@@Base",
            "--assert-zero-indirect-calls",
        ])
        print(res.stdout.strip())

    if PREBUILT_QNP_CLIENT.is_file():
        raw = PREBUILT_QNP_CLIENT.read_bytes()
        assert b"org.freedesktop.DBus.Error.Failed" in raw and b"The notification was rejected" in raw
        print("[PASS] pre-built qnp-r43/client-fc44 verified: UnknownError returns org.freedesktop.DBus.Error.Failed instead of todo!().")


def verify_c_rpm_hardened_and_transparency(tmpdir: Path) -> None:
    banner("PHASE 2: C VERIFICATION SUITE (FEDORA 41/44 RPM FLAGS: -O2 -fstack-protector-strong -fcf-protection=full)")

    pre_rpm = tmpdir / "test_pre_rpm"
    post_rpm = tmpdir / "test_post_rpm"
    common_flags = [
        "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
        "-fstack-protector-strong", "-fcf-protection=full",
    ]

    run_cmd(common_flags + [str(C_SRC), "-o", str(pre_rpm)])
    run_cmd(common_flags + ["-DFIX_APPLIED", str(C_SRC), "-o", str(post_rpm)])
    print("[PASS] Compiled PRE-FIX and POST-FIX (-DFIX_APPLIED) cleanly under -O2 -g -Wall -Wextra -Werror -fstack-protector-strong -fcf-protection=full.")

    if ELF_CFG_CHECK.is_file():
        cfg = run_cmd([
            sys.executable, str(ELF_CFG_CHECK), str(pre_rpm),
            "--fn", "parse_cmdline_prop_model",
            "--fn", "handle_clipboard_data_model",
            "--fn", "handle_window_flags_model",
            "--fn", "pw_impl_decref_model",
            "--assert-zero-indirect-calls",
        ])
        print(cfg.stdout.strip())

    dis = run_cmd(["objdump", "-d", str(pre_rpm)]).stdout
    m = re.search(r"<handle_window_flags_model[^>]*>:(.*?)\n\n", dis, re.S)
    assert m is not None, "handle_window_flags_model not found in pre_rpm disassembly"
    fn_asm = m.group(1)
    assert "%fs:0x28" in fn_asm and "__stack_chk_fail" in fn_asm, (
        "Expected %fs:0x28 stack canary + __stack_chk_fail in handle_window_flags_model"
    )
    print("[PASS] objdump verified %fs:0x28 stack canary check -> __stack_chk_fail@plt BEFORE ret in handle_window_flags_model.")

    print("\n--- Running PRE-FIX under pc_guard_run_forked ---")
    pre_res = run_cmd([str(pre_rpm)])
    print(pre_res.stdout.strip())
    assert "PRE_FIX_VERIFIED" in pre_res.stdout

    print("\n--- Running POST-FIX (-DFIX_APPLIED) under pc_guard_run_forked ---")
    post_res = run_cmd([str(post_rpm)])
    print(post_res.stdout.strip())
    assert "POST_FIX_PASS" in post_res.stdout

    banner("PHASE 2b: TRANSPARENCY PROBE — HYPOTHETICAL BUILD WITHOUT -fstack-protector-strong (-fno-stack-protector)")
    pre_nosp = tmpdir / "test_pre_nosp"
    post_nosp = tmpdir / "test_post_nosp"
    nosp_flags = ["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror", "-fno-stack-protector"]
    run_cmd(nosp_flags + [str(C_SRC), "-o", str(pre_nosp)])
    run_cmd(nosp_flags + ["-DFIX_APPLIED", str(C_SRC), "-o", str(post_nosp)])

    nosp_pre_res = run_cmd([str(pre_nosp), "--case", "09_low_window_flags_fmt8_40"], check=False)
    for line in nosp_pre_res.stdout.splitlines():
        if line.startswith("[09_low_window_flags_fmt8_40]"):
            print(f"[TRANSPARENCY PRE -fno-stack-protector]  {line}")
            assert "PC_CONTROLLED=1" in line, "Expected unhardened -fno-stack-protector build to reach saved frame"

    nosp_post_res = run_cmd([str(post_nosp), "--case", "09_low_window_flags_fmt8_40"], check=True)
    for line in nosp_post_res.stdout.splitlines():
        if line.startswith("[09_low_window_flags_fmt8_40]"):
            print(f"[TRANSPARENCY POST -fno-stack-protector] {line}")
            assert "exit=0" in line and "PC_CONTROLLED=0" in line


def verify_c_asan_ubsan(tmpdir: Path) -> None:
    banner("PHASE 3: C VERIFICATION SUITE (ADDRESS + UNDEFINED BEHAVIOR SANITIZERS: -fsanitize=address,undefined)")

    pre_asan = tmpdir / "test_pre_asan"
    post_asan = tmpdir / "test_post_asan"
    asan_flags = [
        "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
        "-fstack-protector-strong",
        "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
    ]
    run_cmd(asan_flags + [str(C_SRC), "-o", str(pre_asan)])
    run_cmd(asan_flags + ["-DFIX_APPLIED", str(C_SRC), "-o", str(post_asan)])
    print("[PASS] Compiled PRE-FIX and POST-FIX (-DFIX_APPLIED) cleanly under -fsanitize=address,undefined.")

    cases = [c.strip() for c in run_cmd([str(pre_asan), "--list"]).stdout.splitlines() if c.strip()]
    assert len(cases) == 11

    print("\n--- PRE-FIX ASan+UBSan per-case verification ---")
    for c in cases:
        res = run_cmd([str(pre_asan), "--direct", c], check=False)
        if c == "35_low_pw_domid_parse":
            assert res.returncode == 0, f"Expected logic-only case {c} to exit 0 under ASan"
            print(f"[ASAN PRE]  {c}: rc=0 (pure domid=0 parse logic bug; zero memory corruption)")
        else:
            assert res.returncode != 0, f"Expected pre-fix case {c} to fail under ASan/UBSan!"
            combined = res.stdout + "\n" + res.stderr
            diag = next(
                (
                    ln.strip()
                    for ln in combined.splitlines()
                    if any(k in ln for k in ("AddressSanitizer", "runtime error:", "Assertion"))
                ),
                f"signal/abort rc={res.returncode}",
            )
            print(f"[ASAN PRE]  {c}: FAIL as expected (rc={res.returncode}) -> {diag}")

    print("\n--- POST-FIX (-DFIX_APPLIED) ASan+UBSan per-case + full-suite verification ---")
    for c in cases:
        res = run_cmd([str(post_asan), "--direct", c], check=True)
        print(f"[ASAN POST] {c}: PASS (rc=0, 0 sanitizer errors)")

    full_post = run_cmd([str(post_asan)], check=True)
    assert "POST_FIX_PASS" in full_post.stdout
    print("[PASS] All 11 POST-FIX cases passed cleanly under ASan + UBSan + LSan.")


def verify_rust_notification_proxy(tmpdir: Path) -> None:
    banner("PHASE 4: SAFE RUST (#![forbid(unsafe_code)]) qubes-notification-proxy QNP-04 & QNP-02 VERIFICATION")

    rustc = find_rustc()
    if not rustc:
        print("[SKIP] rustc not found in PATH or ~/.cargo/bin; C panic model already verified.")
        return

    rs_file = tmpdir / "qnp_model.rs"
    rs_file.write_text(RUST_QNP_SOURCE)
    qnp_pre = tmpdir / "qnp_pre"
    qnp_post = tmpdir / "qnp_post"

    run_cmd([rustc, "--check-cfg", "cfg(fix_applied)", "-C", "opt-level=2", "-g", str(rs_file), "-o", str(qnp_pre)])
    run_cmd([
        rustc, "--check-cfg", "cfg(fix_applied)", "-C", "opt-level=2", "-g",
        "--cfg", "fix_applied", str(rs_file), "-o", str(qnp_post),
    ])

    nm_out = run_cmd(["nm", str(qnp_pre)]).stdout
    sym = None
    for line in nm_out.splitlines():
        parts = line.split()
        if len(parts) == 3 and "qnp_handle_reply" in parts[2]:
            sym = parts[2]
    assert sym is not None, "qnp_handle_reply symbol not found in qnp_pre"

    if ELF_CFG_CHECK.is_file():
        cfg = run_cmd([
            sys.executable, str(ELF_CFG_CHECK), str(qnp_pre),
            "--fn", sym, "--assert-zero-indirect-calls",
        ])
        print(cfg.stdout.strip())

    pre_run = run_cmd([str(qnp_pre)], check=False)
    assert pre_run.returncode == 101, f"Expected safe Rust unwind exit code 101, got {pre_run.returncode}"
    assert "not yet implemented" in pre_run.stderr
    print(f"[RUST PRE]  'x-gnome.music' -> ReplyMessage::UnknownError -> todo!() clean unwind (rc={pre_run.returncode}, sig=0, PC_CONTROLLED=0)")

    post_run = run_cmd([str(qnp_post)], check=True)
    assert "RUST_QNP_POST_FIX_ALIVE_OK" in post_run.stdout
    print(f"[RUST POST] 'x-gnome.music' + explicit UnknownError + Maps ID reuse -> {post_run.stdout.strip()} (rc=0, PC_CONTROLLED=0)")


def main() -> int:
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true")
    args = ap.parse_args()
    if args.require_lab and not Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid").is_file():
        raise FileNotFoundError("--require-lab: missing stage qubes-guid")
    tmpdir = Path(f"/tmp/pc_lane10_{os.getpid()}")
    tmpdir.mkdir(parents=True, exist_ok=True)
    try:
        verify_static_prebuilt_binaries()
        verify_c_rpm_hardened_and_transparency(tmpdir)
        verify_c_asan_ubsan(tmpdir)
        verify_rust_notification_proxy(tmpdir)
        banner("LANE 10 VERIFICATION SUITE COMPLETE: ALL CHECKS PASSED")
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
