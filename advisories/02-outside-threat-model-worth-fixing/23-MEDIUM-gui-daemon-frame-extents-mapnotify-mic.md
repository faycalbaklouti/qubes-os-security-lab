# GUI daemon hardening: stale `_NET_FRAME_EXTENTS` panel overlap, 4-byte `MapNotify` stack leak, and untrusted AudioVM QubesDB mic state

| | |
|---|---|
| **Finding IDs** | `H03-02` (**LOW-MEDIUM**), `H03-03` (**LOW**), `H03-04` (**LOW-MEDIUM**) *(sibling `H03-01` — full 2px colored border bypass — survived as `CONFIRMED_QSB` in folder 01)* |
| **Severity** | **MEDIUM** combined hardening page (`H03-02` `LOW-MEDIUM`, `H03-03` `LOW`, `H03-04` `LOW-MEDIUM`) |
| **Why these are outside the QSB folder** | All three mechanisms were confirmed in live `qubes-gui-daemon-4.3.18-1.fc41` (byte-identical to `v4.3.19` and upstream `origin/main` `9d1dc9648e7f`) and reproduced in [Trace 16](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt), but opposite-family verifier `v03-gui-daemon` downgraded all three below the strict QSB bar: **1)** `H03-02` leaves 3 of the 4 colored frame borders visible on screen and needs a prior decorated map/unmap cycle; **2)** `H03-03` leaks only 4 bytes of nondeterministic `qubes-guid` stack residue per docked `MapNotify` with no memory-corruption primitive to chain with; **3)** `H03-04` requires a non-default AudioVM (`sys-audio`, already trusted with audio), an explicit admin switch of a running qube's `audiovm` back to `dom0`, and microphone hardware still attached to `dom0`. |
| **How it was proven** | Live `dom0` package parity & `/usr/bin/xfwm4` (`4.18.0-4.fc41`) disassembly + `rpm --eval %{optflags}` (`-O2 -g`) + XFCE panel config check + deterministic Xvfb / ASan / UBSan / MSan / Python unit tests ([Trace 16](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt), `reproducers/H03-01-to-04-gui-daemon-invariants/`). |
| **Affected packages** | `qubes-gui-daemon` (`origin/HEAD` `9d1dc9648e7f`, live `qubes-gui-daemon-4.3.18-1.fc41`; the `h03` fix still applies cleanly on upstream `4d8c2519ec` and `v4.3.20`, so upstream has not merged an equivalent change), `qubes-gui-common` (`f8237f662f1b`) |
| **Adversarial review** | Hunter [`h03-gui-daemon`](../../verification/adversarial-review/third-pass/h03-gui-daemon-result.json) -> Opposite-family verifier [`v03-gui-daemon`](../../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json) (`DOWNGRADED` on `H03-02`, `H03-03`, `H03-04`) |
| **Reproducers & trace** | [`reproducers/H03-01-to-04-gui-daemon-invariants/`](../../reproducers/H03-01-to-04-gui-daemon-invariants/) (`test_frame_extents_invariant.c`, `test_mapnotify_uninit.c`, `test_mic_untrusted_qdb.py`), [Trace 16](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) |
| **Split build+sanitizer-verified fix (`main` & `release4.3`)** | [`h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch`](../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch) / [`r43`](../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch) (ported to `release4.3` with `sys-audio` restart `attached_vms` resync; [FC41/FC44 build, Xvfb, MSan & pytest log](../../verification/verified-patches/userspace-c/h03-gui-daemon-invariants-build-and-test.log); historical combined [`02-qubes-gui-daemon`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch)) |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

> **Corrected 12 Dec (per finding).** The three findings on this page now have separate verdicts. Some lane notes
> called the MapNotify leak `H03-02`; on this page it is `H03-03`, and `H03-02` is the `_NET_FRAME_EXTENTS` item.
>
> - **MapNotify leak (`H03-03`):** shown live on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md)). A `qubes-guid`
>   built from upstream `main` (`4d8c2519`) sent `transient_for` = `0xbcb79b5a` in 5 of 5 tray-icon `MSG_MAP`
>   messages; the one-line `= { 0 }` fix sent 0. The installed 4.3.20 package sent 0 in 10 of 10 runs, although its
>   machine code has the same unwritten stack slot. The test binaries were built in a Fedora 41 container and run by
>   hand next to the stock daemon; no rebuilt RPM was installed in dom0. Still unfixed on upstream `main`. The PR is
>   ready but **not opened yet** (low impact, and nine of our `qubes-gui-daemon` PRs are still waiting for review).
> - **Stale `_NET_FRAME_EXTENTS` (`H03-02`):** still present on `main`. **Not sent:** low impact (3 of 4 border sides
>   stay visible), and upstream reworked this code on 5 December.
> - **AudioVM microphone state (`H03-04`):** still present on `main` (`mic.py`). It needs its own review before
>   anything is filed; the fix is a design change (trusted attach state in dom0).

## Plain-English summary

Three non-QSB bugs in `qubes-gui-daemon` weaken `dom0` window-placement enforcement, leak 4 bytes of `dom0` stack memory per tray map event, and misplace trust in an AudioVM's QubesDB:

1. **Stale `_NET_FRAME_EXTENTS` shifts `override_redirect` popups over the `dom0` panel and pushes the left border off-screen (`H03-02`):** If a qube maps a normal framed window, unmaps it, and remaps the same window as `override_redirect=1`, `xfwm4` leaves `_NET_FRAME_EXTENTS=[2, 2, 28, 2]` attached to the window. `moveresize_vm_window()` blindly subtracts those stale extents even though no frame exists, placing the window at `(-2, 0)` — overlapping the `dom0` top panel (`y = 0..27`) and pushing its 2-pixel left colored border off-screen (`x = -2..-1`), while the other 3 colored sides remain visible.
2. **Uninitialized `map_info.transient_for` leaks 4 bytes of `qubes-guid` stack memory to guests (`H03-03`):** When a docked tray icon receives `MapNotify`, `process_xevent_mapnotify()` sends an 8-byte `struct msg_map_info` whose first 4 bytes (`transient_for`) were never initialized.
3. **`MicDeviceExtension` treats untrusted AudioVM QubesDB as microphone authorization state (`H03-04`):** In opt-in `sys-audio` setups, `mic.py` reads `/audio-input-config/<vm>` from the untrusted AudioVM's `untrusted_qdb` both for `qvm-device mic list` and when migrating a running qube's `audiovm` property back to `dom0` — copying a forged `1` straight into `dom0`'s own QubesDB (watched by `pacat-simple-vchan`) without user consent or `devices_denied` checks.

## Technical details & verification ([Trace 16](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt))

### 1. Stale `_NET_FRAME_EXTENTS` subtraction (`H03-02`)

- **Code paths:** `qubes-gui-daemon/gui-daemon/xside.c:470` (`override_redirect_padding = 0`), `2019-2077` (`moveresize_vm_window()` unconditionally calls `XGetWindowProperty(frame_extents)` whenever `!vm_window->is_docked`), `2082-2176` (`force_on_screen()`), `2245-2310` (`process_xevent_configure()`), `3778-3803` (`handle_map()`).
- **Live `xfwm4` check:** Disassembly of live `dom0` `/usr/bin/xfwm4` (`xfwm4-4.18.0-4.fc41.x86_64`) and upstream `src/client.c` `clientUnframe()` confirms `xfwm4` deletes only `_NET_WM_STATE`, `_NET_WM_DESKTOP`, and `_NET_WM_ALLOWED_ACTIONS` on unmap — never `_NET_FRAME_EXTENTS`.
- **Verification (Xvfb + ASan/UBSan):**
  ```text
  === 2. H03-02: stale _NET_FRAME_EXTENTS panel overlap (Xvfb + ASan/UBSan) ===
  [PRE-FIX ] actual X11 position = (-2, 0) (workarea starts at (0, 28))
  [POST-FIX] actual X11 position = (0, 28) (workarea starts at (0, 28))
  ```

### 2. Uninitialized `transient_for` in `process_xevent_mapnotify()` (`H03-03`)

- **Code paths:** `gui-daemon/xside.c:2747-2753` (`struct msg_map_info map_info; map_info.override_redirect = attr.override_redirect; write_message(g->vchan, hdr, map_info);`), `2856-2860` (`process_xevent_xembed`), `3830-3834` (`handle_dock`), `qubes-gui-common/include/qubes-gui-protocol.h:186-189` (`{ uint32_t transient_for; uint32_t override_redirect; }`).
- **Default reachability:** Confirmed in live `dom0`: `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml` includes `plugin-6='systray'`, and `rpm --eval %{optflags}` is `-O2 -g` with no `-ftrivial-auto-var-init`. A guest sending `MSG_CREATE` + `MSG_DOCK` triggers `XMapWindow()` via `process_xevent_xembed()` with `is_mapped == 0`, entering the `else` branch and sending 4 uninitialized stack bytes over vchan.
- **Verification (MSan + `-O2`):** Clang MemorySanitizer (`-fsanitize=memory -fsanitize-memory-track-origins=2`) deterministically reports `Uninitialized bytes in write at offset 0 inside [..., 8) ... map_info`; native `-O2` run in Trace 16:
  ```text
  === 3. H03-03: process_xevent_mapnotify uninitialized transient_for (-O2) ===
  [PRE-FIX ] wire transient_for = 0xdeadbeef, override_redirect = 0x00000000
  ```
  Post-fix (`struct msg_map_info map_info = { .transient_for = 0, .override_redirect = attr.override_redirect };`): `0x00000000`, MSan clean.

### 3. Untrusted AudioVM QubesDB in `MicDeviceExtension` (`H03-04`)

- **Code paths:** `qubes-gui-daemon/qubesguidaemon/mic.py:102-120` (`on_device_list_attached_mic`), `205-242` (`on_property_set` — copies `oldvalue.untrusted_qdb` to `newvalue.untrusted_qdb`; omits `property-reset:audiovm`), `qubes-core-admin/qubes/vm/adminvm.py:335-341` (`AdminVM.untrusted_qdb` returns `qubesdb.QubesDB('dom0')`), `pulse/pacat-simple-vchan.c:910-934, 997-1024`.
- **Verification (Python unit test against upstream `mic.py`, Trace 16):**
  ```text
  === 4. H03-04: MicDeviceExtension untrusted_qdb test ===
  [PRE-FIX ] forged device-list-attached:mic count = 1
  [PRE-FIX ] dom0 QubesDB /audio-input-config/work after switch = b'1'
  [POST-FIX] forged device-list-attached:mic count = 0
  [POST-FIX] dom0 QubesDB /audio-input-config/work after unattached switch = b'0'
  [POST-FIX] dom0 QubesDB /audio-input-config/work after authorized attach + switch = b'1'
  ```

## Am I affected? (Safe `dom0` self-check)

```bash
# Check installed qubes-gui-daemon version and whether any qube uses a non-dom0 AudioVM:
rpm -q qubes-gui-daemon xfwm4
qvm-ls -O NAME,AUDIOVM | grep -Ev '^(NAME|dom0)\b.*dom0$'
```

## Fix and post-mitigation verification

- **Permanent fix:** [`h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch`](../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch) / [`r43`](../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch) (split from [`02-qubes-gui-daemon`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch)) fixes `H03-02`–`H03-04` (`H03-01` border invariant, guarding `_NET_FRAME_EXTENTS` on `!vm_window->override_redirect && vm_window->local_frame_winid != 0`, zero-initializing `struct msg_map_info`, and tracking authorized mic attachments in trusted `dom0` state inside `MicDeviceExtension` with `property-reset:audiovm` support).
- **Verify after patching:** Run all reproducers in `reproducers/H03-01-to-04-gui-daemon-invariants/` under `clang -Wall -Wextra -Werror -fsanitize=address,undefined` (and MSan for `test_mapnotify_uninit.c`) and `python3 test_mic_untrusted_qdb.py`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

