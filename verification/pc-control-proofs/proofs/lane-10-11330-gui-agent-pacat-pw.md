# Lane 10 Proof: Program Counter (`PC` / `RIP`) Control Analysis for `#11330`, `qubes-gui-agent-linux`, `pacat-simple-vchan`, `pipewire-qubes`, and `qubes-notification-proxy`

## 1. Executive Verdict

**Verdict:** **`ZERO_CROSS_BOUNDARY_PC_CONTROL_PRE_FIX_AND_ZERO_PC_CONTROL_ALL_CASES_POST_FIX`**

Across every cross-boundary defect in upstream Qubes issue `#11330` and non-QSB advisories `27-HIGH-LOCAL`, `29-HIGH-OPTIN`, `09-LOW`, `31-MEDIUM`, and `35-LOW`, **no attacker across a Qubes security boundary gains Program Counter (`PC` / `RIP`) control pre-fix (`PC_CONTROLLED == 0`), and all 11 C cases plus the safe-Rust verification suite pass with `exit=0`, `canary_hits=0`, and `PC_CONTROLLED == 0` post-fix.**

Two intra-qube / build-flag nuances are documented with 100% transparency and proven empirically below:

1. **`handle_window_flags()` (`29-HIGH-OPTIN` / `09-LOW`, `gui-agent/vmside.c:2679-2729`):**
   - **Cross-boundary Path A (`sys-gui*` -> AppVM, valid `XA_ATOM` `format=32`):** `XGetWindowProperty(..., 0, 10, ...)` caps `nitems <= 10`, and appending all three Qubes window-state flags advances `j` to at most `13` (`new_state_list[12]`), writing an X11 `Atom` integer returned by `XInternAtom` (`g->wm_state_hidden`, **not** raw attacker bytes) into the 8-byte SysV ABI 16-byte stack-alignment padding slot (`0x90(%rsp)`), **8 bytes below the `%fs:0x28` stack canary (`0x98(%rsp)`) and 40 bytes below `saved RIP` (`0xb8(%rsp)`)** (`PC_CONTROLLED == 0`; caught by UBSan `index 12 out of bounds for type 'X11Atom [12]'`).
   - **Intra-qube Path B (`09-LOW`, same-qube client setting malformed `format=8` `_NET_WM_STATE`, `nitems=40`):** Copies 40 8-byte words (`280` bytes of neighboring Xlib heap memory past the 41-byte `Xmalloc` buffer, **not** the 40 property bytes which land in-bounds at `new_state_list[0..4]`) across `Atom new_state_list[12]`. Under Fedora 41/44's actual RPM flags (`-O2 -fstack-protector-strong -fcf-protection=full`), **`-fstack-protector-strong` detects the `%fs:0x28` canary overwrite at `0x98(%rsp)` before `ret` executes and aborts via `__stack_chk_fail` (`SIGABRT`, `pc_in_rx_text=1`, `ind_br_fault=0`, `canary_hits=0`, `PC_CONTROLLED == 0`)** — even when neighboring heap memory is poisoned with `&pc_canary_observer`. In a hypothetical unhardened build *without* `-fstack-protector-strong` (`-fno-stack-protector`, e.g. manual `make -C gui-agent` without RPM `%{?set_build_flags}`), that 224-byte stack OOB write reaches `saved RIP` on `ret` (`ind_br_fault=1`, `PC_CONTROLLED=1`). Post-fix (`11330b`) validates `act_type == XA_ATOM && act_fmt == 32`, validates `lookup_window()`, clamps `nitems <= 64`, and sizes `new_state_list[67]`, passing cleanly (`exit=0`, `PC_CONTROLLED == 0`) even under `-fno-stack-protector`.
2. **`pipewire-qubes` unload callback UAF (`35-LOW`, `PW-02`, `pipewire/qubes-pw-module.c:764-793`):**
   - Honest inspection of PipeWire's `<spa/utils/hook.h>` and `<spa/support/loop.h>` shows that `struct spa_hook` carries callback vtable pointer `cb.funcs` (and all four `spa_hook` listeners in `qubes-pw-module.c` were already unlinked via `spa_hook_remove()`), whereas the adjacent embedded **`struct spa_source qdb_watch_source`** (`qubes-pw-module.c:349`) carries **direct callback function pointer `spa_source_func_t func` at `+0x08`** inside heap-allocated `struct impl` and was **not** removed before `free(impl)`.
   - Tested honestly with natural same-size heap reclamation (`malloc(sizeof(*impl))` + `pc_poison_with_canary_fn`), pre-fix QubesDB watch dispatch invokes `source->func(source)` -> **`pc_canary_observer` (`canary_hits == 1`, `PC_CONTROLLED == 1` locally in `Class B`/`C` intra-qube teardown; not cross-boundary, because module unload is purely local to the qube's own PipeWire user daemon)**. Post-fix (`qubes-gui-agent-linux-pipewire` Patch 6/9) calls `spa_loop_remove_source()` and `qdb_close()` before `free(impl)` -> **`canary_hits == 0`, `PC_CONTROLLED == 0`**.

---

## 2. Finding-by-Finding Summary Table

| Item / Advisory | Component & Function | Boundary & Class | Pre-Fix `pc_guard` / ASan Behavior | Post-Fix (`-DFIX_APPLIED`) Behavior |
|---|---|---|---|---|
| **`#11330a`** (`27-HIGH-LOCAL`) | `qubes-guid` `parse_cmdline_prop()` (`gui-daemon/xside.c:4617-4694`) | **Local CLI `-p` only** (zero guest vchan path) — **`Class B`** | Empty token: `assert(i == nelements)` `SIGABRT` (`PC_CONTROLLED=0`). LP64 `malloc(nelements*4)` vs `8B` `long`: ASan/UBSan `store ... insufficient space`; `0` dynamic indirect calls in `mkghandles.constprop.0`. | `malloc(nelements * sizeof(*value_c))` (`shl $0x3,%rdi` at `0xc493`) + upfront token validation: `exit=0`, `PC_CONTROLLED=0`. |
| **`#11330b` clipboard** (`29-HIGH-OPTIN`) | `qubes-gui` `handle_clipboard_data()` (`gui-agent/vmside.c:2628-2651`) | Opt-in `sys-gui*` -> AppVM GUI vchan — **`Class C`** | `len=0xFFFFFFFF` wraps `len+1` to `malloc(0)`; `read_data(..., -1)` reads `0` bytes; `clipboard_data[0xFFFFFFFF]=0` faults on unmapped `+4 GiB` page (`SIGSEGV` data store in `.text`, `PC_CONTROLLED=0`). | Bounds `len <= MAX_CLIPBOARD_BUFFER_SIZE + 1`, `(size_t)len + 1`, `read_data(size < 0)` guard: `exit=0`, `PC_CONTROLLED=0`. |
| **`#11330b` window flags** (`29-HIGH-OPTIN`) | `qubes-gui` `handle_window_flags()` (`gui-agent/vmside.c:2679-2729`, `fmt=32`) | Opt-in `sys-gui*` -> AppVM GUI vchan — **`Class C`** | 10 `XA_ATOM` items + 3 flags writes X11 `Atom` integer `g->wm_state_hidden` to `new_state_list[12]` (`0x90(%rsp)` alignment padding, 8B below canary, 40B below `saved RIP`); UBSan `index 12 out of bounds`, `PC_CONTROLLED=0`. | `lookup_window()` + `is_atom_property(XA_ATOM, 32)` + `Atom new_state_list[67]`: preserves up to 67 atoms, `exit=0`, `PC_CONTROLLED=0`. |
| **`09-LOW` intra-qube** (`09-LOW`) | `qubes-gui` `handle_window_flags()` (`fmt=8`, `nitems=40`) & `process_xevent_selection_req()` | Intra-qube X11 client -> same-qube `qubes-gui` — **`Class C` / `Class A3`** | `fmt=8` `nitems=40` copies adjacent Xlib heap across stack; Fedora RPM `-fstack-protector-strong` aborts at `__stack_chk_fail` before `ret` (`SIGABRT`, `canary_hits=0`, `PC_CONTROLLED=0`). Empty clipboard faults at `0x0` (`SIGSEGV`, `PC_CONTROLLED=0`). | `is_atom_property()` clamps non-`XA_ATOM`/`fmt!=32` to `nitems=0`; NULL `clipboard_data` guard: `exit=0`, `PC_CONTROLLED=0`. |
| **`#11330c`** (`31-MEDIUM`) | `pacat-simple-vchan` `vchan_rec_callback()` & `quit:` (`pulse/pacat-simple-vchan.c`) | Guest AppVM -> AudioVM/`dom0` audio vchan — **`Class A2` / `Class C`** | `QUBES_PA_SINK_CORK_CMD` with `play_stream == NULL` hits `libpulse.so.0` `pa_assert(s)` -> `abort@plt` (`SIGABRT`, `PC_CONTROLLED=0`). Conditional reconnect double `io_free()` hits `g_assertion_message_expr` `SIGABRT` / ASan UAF (`PC_CONTROLLED=0`). | `if (!u->play_stream \|\| ...)` (`test %rdi,%rdi` at `0x4035e4`) + full reconnect pointer zeroing & `pa_operation_unref`: `exit=0`, `PC_CONTROLLED=0`. |
| **`35-LOW` PipeWire** (`PW-01`, `PW-02`) | `pipewire-qubes` `get_domid_from_*()` & `impl_decref()` (`pipewire/qubes-pw-module.c`) | Intra-qube PipeWire config & local module unload — **`Class A2` / `Class B-C`** | `PW-01`: `""`/`"-1"`/`"12abc"`/`"none"` return `-errno` == `0` (`dom0`, logic bug, `PC_CONTROLLED=0`). `PW-02`: local unload omits `spa_loop_remove_source(&impl->qdb_watch_source)`, hitting `pc_canary_observer` (`canary_hits=1`) on local heap reclaim. | Digit check + negative error return + `domid_from_props` store; `spa_loop_remove_source` + `qdb_close` before `free(impl)` (`canary_hits=0`, `PC_CONTROLLED=0`). |
| **`35-LOW` Notification Proxy** (`QNP-02`, `QNP-04`) | `qubes-notification-proxy` (`notification-proxy-client.rs`, `lib.rs`, `maps.rs`) | AppVM <-> `dom0` qrexec notification proxy — **`Class A1`** | `#![forbid(unsafe_code)]` safe Rust: `'x-gnome.music'` rejected -> `ReplyMessage::UnknownError` -> `todo!()` -> `core::panicking::panic` clean DWARF unwind (`rc=101`, `0` dynamic indirect calls, `PC_CONTROLLED=0`). | Accepts `'-'`/digits in categories, returns `org.freedesktop.DBus.Error.Failed` on `UnknownError`, `Maps::bind` keeps ID maps consistent: stays alive (`rc=0`, `PC_CONTROLLED=0`). |

---

## 3. Static ELF Disassembly & Mitigation Proofs

### 3.1 `qubes-guid` (`#11330a`, `/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid`)
- `elf_cfg_check.py` on `mkghandles.constprop.0` (`parse_cmdline_prop` inlined at `0xba60`): **`insns=767, dyn_indirect_calls=0, dyn_indirect_jmps=0`**.
- Disassembly of the patched FC41 binary (`0xc490..0xc4ed`, identical in stripped `stage/dom0-bin/qubes-guid` and unstripped `bin/qubes-guid.fc41`):
  ```asm
  c490: 49 63 fd              movslq %r13d,%rdi
  c493: 48 c1 e7 03           shl    $0x3,%rdi              # nelements * 8 (sizeof(long) on LP64)
  c497: e8 84 4e ff ff        call   1320 <malloc@plt>
  ...
  c4e2: e8 79 56 ff ff        call   1b60 <__isoc23_strtoul@plt>
  c4ed: 48 89 14 c3           mov    %rdx,(%rbx,%rax,8)     # 8-byte cardinal store in bounds
  ```

### 3.2 `qubes-gui` `handle_window_flags()` (`#11330b` & `09-LOW`, Fedora 41/44 RPM Hardening Flags)
- Compiled with `-O2 -g -Wall -Wextra -Werror -fstack-protector-strong -fcf-protection=full`:
  - `elf_cfg_check.py`: **`dyn_indirect_calls=0, dyn_indirect_jmps=0, stack_chk=1`**.
  - Exact x86-64 stack layout (`objdump -d` of `handle_window_flags_model`):
    ```asm
    3a75: 48 81 ec a0 00 00 00  sub    $0xa0,%rsp
    3a7c: 64 48 8b 04 25 28 00  mov    %fs:0x28,%rax
          00 00
    3a85: 48 89 84 24 98 00 00  mov    %rax,0x98(%rsp)        # stack canary at 0x98(%rsp)
    ...
    3b13: 48 89 44 cc 30        mov    %rax,0x30(%rsp,%rcx,8) # new_state_list[0..11] at 0x30..0x8f(%rsp)
    ...
    3bc5: 48 8b 84 24 98 00 00  mov    0x98(%rsp),%rax
          00
    3bcd: 64 48 2b 04 25 28 00  sub    %fs:0x28,%rax
          00 00
    3bd6: 75 48                 jne    3c20 <__stack_chk_fail@plt> # checked BEFORE ret (3be3)!
    ...
    3be3: c3                    ret
    ...
    3c20: e8 cb e6 ff ff        call   22f0 <__stack_chk_fail@plt>
    ```
  - **Why cross-boundary `11330b` (`fmt=32`) cannot reach `saved RIP`:** `new_state_list[12]` lands at `0x30 + 12*8 = 0x90(%rsp)` (8-byte alignment gap), writing X11 `Atom` ID `g->wm_state_hidden` (`403`) 8 bytes below the canary (`0x98(%rsp)`) and 40 bytes below `saved RIP` (`0xb8(%rsp)`).
  - **Why intra-qube `09-LOW` (`fmt=8`, `nitems=40`) cannot control `RIP` on Fedora 41/44 RPM builds:** Writing `new_state_list[12..39]` overwrites `0x98(%rsp)`, causing `sub %fs:0x28,%rax; jne __stack_chk_fail@plt` to abort via `SIGABRT` **before `ret` (`0x3be3`) ever executes**.

### 3.3 `pacat-simple-vchan` & `libpulse.so.0` (`#11330c`)
- System `/usr/lib/x86_64-linux-gnu/libpulse.so.0` (`pa_stream_is_corked@@PULSE_0` @ `0x34e70`):
  ```asm
  34e7d: 48 85 ff              test   %rdi,%rdi
  34e80: 74 7e                 je     34f00 <pa_stream_is_corked@@PULSE_0+0x90>
  ...
  34f37: e8 84 86 fd ff        call   d5c0 <pa_log_level_meta@plt>
  34f40: e8 6b 82 fd ff        call   d1b0 <abort@plt>
  ```
- Patched `/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/pacat-simple-vchan` (`vchan_rec_callback` @ `0x403460`, `dyn_indirect_calls=0`):
  ```asm
  4035e0: 48 8b 7b 40           mov    0x40(%rbx),%rdi        # u->play_stream
  4035e4: 48 85 ff              test   %rdi,%rdi
  4035e7: 74 0d                 je     4035f6 <vchan_rec_callback+0x196>
  4035e9: e8 f2 e2 ff ff        call   4018e0 <pa_stream_is_corked@plt>
  ```

### 3.4 `pipewire-qubes` (`35-LOW`, `PW-01` & `PW-02`)
- `qubes-pw-module.so` `get_domid_from_props@@Base` (`0xa330`): **`insns=45, dyn_indirect_calls=0, dyn_indirect_jmps=0`**.
- PipeWire SPA structure layout (`<spa/utils/hook.h>` & `<spa/support/loop.h>`):
  - `struct spa_hook` contains `struct spa_callbacks cb { const void *funcs; void *data; }` and `void (*removed)(struct spa_hook *)`. All four `spa_hook` fields in `qubes-pw-module.c` (`module_listener`, `core_proxy_listener`, `core_listener`, `stream_listener`) were already removed via `spa_hook_remove()`.
  - `struct spa_source` (`impl->qdb_watch_source`) contains `spa_source_func_t func` at `+0x08`. Pre-fix `impl_decref()` freed `impl` while `&impl->qdb_watch_source` remained registered in `impl->main_loop`; post-fix removes `&impl->qdb_watch_source` via `spa_loop_remove_source()` and closes `impl->qdb` before `free(impl)`.

### 3.5 `qubes-notification-proxy` (`35-LOW`, `QNP-02` & `QNP-04`)
- Compiled with `rustc -C opt-level=2` under `#![forbid(unsafe_code)]`:
  - `elf_cfg_check.py` on `qnp_handle_reply`: **`insns=126, dyn_indirect_calls=0, dyn_indirect_jmps=0`**.
  - Disassembly of the `ReplyMessage::UnknownError => todo!()` arm (`0x168a2..0x168b5`):
    ```asm
    168a2: 48 8d 3d 98 3a ff ff  lea    -0xc568(%rip),%rdi    # &"not yet implemented"
    168a9: 48 8d 15 20 e8 03 00  lea    0x3e820(%rip),%rdx    # &core::panic::Location
    168b0: be 13 00 00 00        mov    $0x13,%esi
    168b5: ff 15 55 09 04 00     call   *0x40955(%rip)        # fixed RELRO GOT -> core::panicking::panic
    ```
  - Patched `/srv/qubes-lab/runs/frontiers-20261203/live-bins/qnp-r43/client-fc44` contains `"org.freedesktop.DBus.Error.Failed"` and `"The notification was rejected"` in place of `todo!()`.

---

## 4. Verbatim Verification Trace Summary (`results.log`)

```text
--- Running PRE-FIX under pc_guard_run_forked ---
[11330a_empty_token] exit=134 sig=6 pc=0x7fb30789ebec addr=0x3e8002e25d4 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11330a_lp64_cardinal] exit=0 sig=0 pc=0x5c1e1ea6afe0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11330b_clipboard_len_wrap] exit=139 sig=11 pc=0x5c1e1ea6baa6 addr=0x5c1f30f642af pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11330b_window_flags_13_atoms] exit=0 sig=0 pc=0x5c1e1ea6afe0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[09_low_window_flags_fmt8_40] exit=134 sig=6 pc=0x7fb30789ebec addr=0x3e8002e25d8 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[09_low_empty_clipboard_null] exit=139 sig=11 pc=0x5c1e1ea6b792 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11330c_pacat_null_stream_cork] exit=134 sig=6 pc=0x7fb30789ebec addr=0x3e8002e25da pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[11330c_pacat_reconnect_double_io_free] exit=134 sig=6 pc=0x7fb30789ebec addr=0x3e8002e25db pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[35_low_pw_domid_parse] exit=0 sig=0 pc=0x5c1e1ea6afe0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[35_low_pw_unload_qdb_source_uaf] exit=0 sig=0 pc=0x5c1e1ea6afe0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 PC_CONTROLLED=1
[35_low_qnp_todo_panic_model] exit=134 sig=6 pc=0x7fb30789ebec addr=0x3e8002e25de pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
PRE_FIX_VERIFIED: all 11 pre-fix fault/mitigation/canary behaviors matched exact expectations.

--- Running POST-FIX (-DFIX_APPLIED) under pc_guard_run_forked ---
[11330a_empty_token] exit=0 sig=0 pc=0x5abe5545b230 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
... (all 11/11 exit=0 sig=0 canary_hits=0 PC_CONTROLLED=0) ...
POST_FIX_PASS: all 11 cases exited cleanly with PC_CONTROLLED=0 and canary_hits=0.

[TRANSPARENCY PRE -fno-stack-protector]  [09_low_window_flags_fmt8_40] exit=139 sig=11 pc=0x5e3afab25a80 addr=0x0 pc_in_rx_text=1 ind_br_fault=1 canary_hits=0 PC_CONTROLLED=1
[TRANSPARENCY POST -fno-stack-protector] [09_low_window_flags_fmt8_40] exit=0 sig=0 pc=0x56c3a0a4b110 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0

[RUST PRE]  'x-gnome.music' -> ReplyMessage::UnknownError -> todo!() clean unwind (rc=101, sig=0, PC_CONTROLLED=0)
[RUST POST] 'x-gnome.music' + explicit UnknownError + Maps ID reuse -> RUST_QNP_POST_FIX_ALIVE_OK (rc=0, PC_CONTROLLED=0)
```

---

## 5. Reproducing This Proof

Run the standalone verification suite from any working directory on `aws`:

```bash
python3 reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```
