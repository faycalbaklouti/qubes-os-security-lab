# Opt-in `sys-gui` → `vault`/`work` clipboard integer overflow and window-flags stack buffer overflow in `qubes-gui-agent-linux`

> **Verification summary:** Replaced [withdrawn patch 24](../../patches/WITHDRAWN.md) with [`11330b-qubes-gui-agent-linux-clipboard-flags-{main,r43}.patch`](../../patches/verified/userspace-c/README.md), verified under FC44/FC41 ASan/LSan and live inside a `fedora-44-xfce` AppVM preserving 51 `_NET_WM_STATE` atoms ([Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt); opt-in `sys-gui*` boundary only).

In opt-in GUI-domain (`sys-gui*`) deployments, a compromised GUI domain can trigger a 32-bit integer overflow leading to a 4 GiB heap OOB write / 2–4 GiB uninitialized heap disclosure in `handle_clipboard_data()`, and a deterministic stack buffer overflow in `handle_window_flags()`, inside higher-trust guest qubes (`vault`, `work`) running `qubes-gui-agent-linux`.

| | |
|---|---|
| **Finding IDs** | `W2-5-01` (clipboard integer overflow / heap OOB write & leak) + `W2-5-02` (`handle_window_flags()` stack buffer overflow) |
| **Severity** | **HIGH** in opt-in `sys-gui*` deployments (non-QSB on default dom0-GUI Qubes OS 4.3.2) |
| **Why outside the default QSB folder** | In default Qubes OS 4.3.2, `dom0` is the GUI domain (already more privileged than guest qubes). These bugs cross a real security boundary specifically in opt-in `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` deployments where `sys-gui` is less trusted than `vault`/`work`. |
| **Packages / Versions tested** | Upstream `qubes-gui-agent-linux` (`4.4.2`, `gui-agent/vmside.c` & `gui-agent/txrx-vchan.c`) |
| **Proof method** | Source verification (`w2-5-dom0-c-binaries`) + FC44/FC41 `qubes-gui` `-Wall -Wextra -Werror -fsanitize=address,undefined` real `libX11`/Xvfb ASan/LSan verification (`4/5 FAIL -> 5/5 PASS`, [log](../../verification/verified-patches/userspace-c/11330b-gui-agent-build-and-test.log)) + live `fedora-44-xfce` AppVM check preserving 51 `_NET_WM_STATE` atoms ([Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt); opt-in `sys-gui*` boundary only) |
| **Verified replacement fix (`main` & `release4.3`)** | [`11330b-qubes-gui-agent-linux-clipboard-flags-main.patch`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-main.patch) / [`r43`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch) (FC44/FC41 `qubes-gui` `-Wall -Wextra -Werror -fsanitize=address,undefined` + real `libX11`/Xvfb LSan `4/5 FAIL -> 5/5 PASS`: [log](../../verification/verified-patches/userspace-c/11330b-gui-agent-build-and-test.log); replaces [withdrawn patch 24](../../patches/fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch), [WITHDRAWN.md](../../patches/WITHDRAWN.md)). |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

## Technical Details

### 1. `W2-5-01` — 32-bit integer overflow → 0-byte `malloc()` → 4 GiB OOB write & 2–4 GiB heap leak (`gui-agent/vmside.c:2628-2651`, `2766-2768`; `gui-agent/txrx-vchan.c:71-83`)
- `handle_clipboard_data()` receives `hdr.untrusted_len` (`uint32_t`) as `unsigned int len` with no upper bound check.
- At `len == 0xFFFFFFFF`, `malloc(len + 1)` wraps in 32-bit arithmetic to `malloc(0)`. `read_data()` takes signed `int size` (`-1`), so `while (written < size)` reads `0` bytes, and `g->clipboard_data[len] = 0` writes a NUL byte at `ptr + 0xFFFFFFFF`.
- For `len` in `[0x80000000, 0xFFFFFFFE]`, `malloc(len + 1)` allocates 2–4 GiB while `read_data()` reads `0` bytes (`size < 0`), placing uninitialized guest heap memory directly onto the qube's X11 clipboard.

### 2. `W2-5-02` — Stack buffer overflow in `handle_window_flags()` (`gui-agent/vmside.c:2679-2729`, `1014-1027`)
- `Atom new_state_list[12]` holds 12 entries while `XGetWindowProperty(..., 0, 10, ...)` reads up to 10 existing atoms; appending all 3 flags (`FULLSCREEN`, `DEMANDS_ATTENTION`, `MINIMIZE`) advances `j` to `13`, writing 8 bytes past `new_state_list[12]` on the stack.
- Neither `handle_window_flags()` nor `send_window_state()` checks `act_type == XA_ATOM && act_fmt == 32`. An 8-bit formatted property (up to 40 bytes) yields `nitems == 40`, causing a 280-byte heap OOB read of `state_list` and a 224-byte stack buffer overflow. `winid` is also not validated with `lookup_window()`.

## Immediate Workaround & Fix

- **Workaround (opt-in `sys-gui*` users):** Keep high-trust offline qubes (`vault`) assigned to `guivm = dom0` (`qvm-prefs vault guivm dom0`) until patched.
- **Verified replacement fix (replaces withdrawn Patch 24):** [Old patch 24 remains WITHDRAWN — DO NOT APPLY](../../patches/fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) (it omitted property type/format and item-count validation). Use the standalone verified [`11330b-qubes-gui-agent-linux-clipboard-flags-main.patch`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-main.patch) / [`r43`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch), which adds clipboard length bounds, validates `act_type == XA_ATOM && act_fmt == 32`, handles arbitrary atom counts safely, passes FC44/FC41 ASan/LSan (`4/5 FAIL -> 5/5 PASS`), and was verified live in a `fedora-44-xfce` AppVM in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / B / C (`0` cross-boundary `PC` control pre-fix under Fedora `-fstack-protector-strong -fcf-protection=full`; `PC_CONTROLLED = 0` across all cases post-fix)
- **What the proof shows:** In plain English: none of these GUI-agent, audio, or notification bugs gives cross-qube `PC` control on Qubes OS 4.3.2, and all memory defects are closed post-fix. Specifically: `#11330a` (`qubes-guid -p`) is a local CLI flag only (`Class B`, `0` guest reachability); `#11330b` cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`), and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`), while intra-qube `09-LOW` (`act_fmt == 8`) is intercepted before `leave`/`ret` (including two-frame `RBP`-pivot attempts, [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`) by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`); `#11330c` (`pacat-simple-vchan`) hits deterministic `pa_assert` `SIGABRT`; `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind; and `pipewire-qubes` `qdb_watch_source` unload UAF is local intra-qube teardown only (`Class B`). Post-fix (`-DFIX_APPLIED`), all subtests exit `0` (even under `-fno-stack-protector`) with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md) (JSON verdict: [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
  ```

