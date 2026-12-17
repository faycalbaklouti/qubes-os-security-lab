# Compromised qube can hide the colored Qubes window border on popup windows

> **Upstream (checked 17 December 2026):** [`#11316`](https://github.com/QubesOS/qubes-issues/issues/11316) (closed); [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) (upstream's own fix in `qubes-gui-daemon` 4.3.20).

> **Verification summary:** Confirmed end-to-end on live Qubes OS 4.3.2 `dom0` X11 (`:0`) driven by a running `fedora-44-xfce` AppVM ([Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)): stock `qubes-guid-4.3.18-1.fc41` painted **`0 / 1264 (0.0%)`** red border pixels on a `200x120` `override_redirect` popup (`1x1` SHM before map + interior update), while the split `xside.c`-only fix ([`11316-qubes-gui-daemon-override-redirect-border-r43.patch`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch)) painted **`1264 / 1264 (100.0%)`** red border pixels.
>
> **Upstream status (5 December 2026):** `QubesOS/qubes-gui-daemon` merged its own fix for this bug (`Merge branch 'border-bypass'`: `051f39e` "xside: do not skip drawing border if window image is small", `9a6c804`, `fba5824`) into `main` (`4d8c2519ec`) and released it on `release4.3` as `v4.3.20` (`0542143e1b`). `qubes-gui-daemon-4.3.20-1.fc41` went to the R4.3 `current-testing` and `security-testing` repositories first and reached the stable `current` repositories on 16 December 2026 ([updates-status#7078](https://github.com/QubesOS/updates-status/issues/7078)). The `11316` patch below is for `<= v4.3.18` trees and does not apply to `v4.3.20`. Upstream's fix was re-checked by this repository in `Xvfb` (`1264/1264` border pixels on zero-image and `1x1` popups, [Round-3 cross-signoff](../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)) and, for the `1x1` popup, on the live lab `dom0` `:0` in [Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) ([screenshots](../../traces/43-shots/)), part A: the installed 4.3.18 painted `0/1264` red border pixels and the `qubes-guid` from the signed `qubes-gui-daemon-4.3.20-1.fc41` package painted `1264/1264`. That run was lab-assisted (a test program replaced the qube's GUI agent; `qubes-guid` was started by hand) and ran the 4.3.20 binary from a temporary directory; 4.3.20 was not installed in the lab `dom0`. The zero-image popup was not run live. **The Qubes Security Team published [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) ("Colored frame bypass on certain windows", dated 5 December 2026) for it;** the bulletin names `qubes-gui-daemon` 4.3.20 as the fix and credits `faycalbaklouti` ("The issue was reported by faycalbaklouti.").

| | |
|---|---|
| **Finding ID** | `H03-01` |
| **Severity** | **HIGH** |
| **Package / Version tested** | `qubes-gui-daemon-4.3.18-1.fc41.x86_64` on live Qubes OS 4.3.2 (`latest + security-testing`); byte-identical in affected functions to `v4.3.19` (`629410a`) and upstream `origin/main` (`9d1dc9648e7f`) before 5 December 2026; upstream `main` `4d8c2519ec` and `v4.3.20` (`0542143e1b`) contain upstream's own `border-bypass` fix |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — directly breaks Qubes GUI trusted window decoration (the same impact class as QSB-072) in a default Qubes OS 4.3.2 installation (`override_redirect='allow'`, `override_redirect_protection=1`). The Qubes Security Team issued [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) for this bug (5 December 2026). |
| **Proof method** | Exact source-code parity with live `dom0` `qubes-gui-daemon-4.3.18` + verbatim-logic Xvfb and ASan/UBSan test harness ([`test_border_invariant.c`](../../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c)): **`0 / 1264` red border pixels pre-fix -> `1264 / 1264` red border pixels post-fix**. Confirmed end-to-end on live `dom0` `:0` with running `qubes-guid` in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt) (`0 / 1264` -> `1264 / 1264` red border pixels; prior review in [`v03-gui-daemon-verdict.json`](../../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json) and [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md)). |
| **Independent reviewers** | Hunter [`h03-gui-daemon`](../../verification/adversarial-review/third-pass/h03-gui-daemon-result.json) -> Opposite-family verifier [`v03-gui-daemon`](../../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json) (`CONFIRMED_QSB`, `HIGH`) |
| **Reproducer** | [`reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c`](../../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) |
| **Trace** | [`16-gui-daemon-override-redirect-border-bypass-and-invariants.txt`](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) ([`.cast`](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.cast)) |
| **Split build+sanitizer-verified fix (`main` & `release4.3`)** | [`11316-qubes-gui-daemon-override-redirect-border-main.patch`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-main.patch) / [`r43`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch) (for `<= v4.3.18` trees — it does not apply to upstream `4d8c2519ec`/`v4.3.20`, which carry upstream's own fix, see the [userspace-c README](../../patches/verified/userspace-c/README.md); built into `qubes-guid` on FC41/FC44 with `-Wall -Wextra -Werror`, covers `screen_window` edge case; [build & Xvfb/ASan log](../../verification/verified-patches/userspace-c/11316-gui-daemon-border-build-and-test.log); historical combined [`02-qubes-gui-daemon`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) & [`verification.log`](../../patches/third-pass/verification.log)) |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

*(Sibling non-QSB `qubes-gui-daemon` findings fixed in the same patch — `H03-02`, `H03-03`, and `H03-04` — are documented separately in [`23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`](../02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md).)*

## How a Qubes OS user is affected

Qubes OS relies on colored window borders painted by `dom0` (or the GUI domain) so you can always tell which qube owns a window. Normal windows get their colored border and titlebar from the window manager (`xfwm4`), while popup/menu windows (`override_redirect=1`) bypass the window manager and rely on `qubes-guid` itself to paint a mandatory 2-pixel colored border around the window.

Because `qubes-guid` returns early before painting that 2-pixel border whenever the attached image buffer is tiny (`1x1`) and skips painting it whenever a pixel update touches only the interior of the window, a compromised qube can display a raised popup window with **no colored Qubes border at all**. As demonstrated on the running `qubes-guid` daemon ([Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)), such a borderless popup can impersonate a trusted `dom0` prompt (such as a qrexec confirmation dialog, screen locker, or password prompt) to trick a user into approving an operation or typing credentials.

## Am I affected?

Run this read-only check in `dom0`:

```bash
rpm -q qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect 2>/dev/null || echo "default (allow)"
for vm in $(qvm-ls --raw-list); do
  v=$(qvm-features "$vm" gui-override-redirect 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: gui-override-redirect=$v"
done
```

You are affected if `qubes-gui-daemon` is `4.3.18-1.fc41` (or `4.3.19` / upstream `9d1dc9648e7f` without this patch) and `gui-default-override-redirect` / per-VM `gui-override-redirect` is not set to `disabled`. Upstream's own fix is in `qubes-gui-daemon` `4.3.20-1.fc41` (R4.3 `current-testing`/`security-testing` since 5 December 2026; not yet in `current`): with `4.3.20` or later installed and the qube restarted, this specific bug should no longer apply — checked by this repository only in `Xvfb` (`1264/1264`), not on a live `dom0`.

## Reproducer & Verification

[`test_border_invariant.c`](../../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) reproduces `do_shm_update()`'s exact clamping, early-return, and `XDrawRectangle` logic against a real X11 server (`xvfb-run`) for a `200x120` `override_redirect` window (`1264` total 2 px perimeter pixels):

1. Attach a `1x1` shared-memory image (`image_width=1, image_height=1`).
2. Map the window (`handle_map` pre-map update + X11 `Expose(0, 0, 200, 120)`).
3. Attach a full `200x120` shared-memory image and send an interior-only update `(x=2, y=2, w=196, h=116)`.
4. Read back all `1264` 2-pixel perimeter pixels with `XGetImage()` and count how many are painted with the mock's red border color (`0xff0000UL`; stock Qubes `red` label uses `0xcc0000`).

### Run the standalone mock harness

```bash
clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c \
  -lX11 -o /tmp/test_border
xvfb-run -a -s "-screen 0 1920x1080x24" /tmp/test_border
rm -f /tmp/test_border
```

### Standalone mock output (see [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt) for the compiled `qubes-guid` live `dom0` `:0` proof)

From [`16-gui-daemon-override-redirect-border-bypass-and-invariants.txt`](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) and [`verification.log`](../../patches/third-pass/verification.log):

```text
=== 1. H03-01: override_redirect 2px colored border bypass (Xvfb + ASan/UBSan) ===
[PRE-FIX ] red_border_pixels = 0 / 1264
[POST-FIX] red_border_pixels = 1264 / 1264
```

`test_border_invariant.c` toggles an internal `fixed` boolean in its standalone C mock (the subsequent compiled `qubes-guid` binary live proof on `dom0` `:0` — `0 / 1264` -> `1264 / 1264` red border pixels — is recorded in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt), and upstream merged its own `v4.3.20` / `4d8c2519ec` fix on 5 December 2026). Historical bundled [`02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) applies to `main` (`9d1dc9648e7f`) only (`mic.py` hunk fails on `v4.3.18`/`v4.3.19`, and `xside.c:2539-2543` still has a `g->screen_window` early return).

## Immediate Workaround

Upstream's fix ships in `qubes-gui-daemon` `4.3.20` (in `current-testing`/`security-testing` since 5 December 2026; `current` pending). Until it is installed, as an interim hardening measure for specific high-risk untrusted qubes (at the cost of breaking popup menus, tooltips, and dropdowns inside those qubes), you can disable `override_redirect` in `dom0` using `qvm-features` (which `qvm-start-daemon` translates into `override_redirect = "disabled";` for `qubes-guid`, written to `/var/run/qubes/guid-conf.<xid>` and passed with `-C`; note that `/etc/qubes/guid.conf` is no longer read directly in Qubes OS 4.3):

```bash
# In dom0, disable override_redirect for a specific untrusted qube (restart the qube afterwards):
qvm-features untrusted gui-override-redirect disabled

# To revert later after patching qubes-gui-daemon:
qvm-features -D untrusted gui-override-redirect
```

Because disabling `override_redirect` breaks normal tooltips and application menus, revert it once `rpm -q qubes-gui-daemon` shows `4.3.20` or later and the qube has been restarted (upstream merged its own `xside.c` fix for `main` and `release4.3` on 5 December 2026). Keep it for untrusted qubes if you also want protection from the separate issue in [`08-MEDIUM`](08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) (a qube covering the `[qube-name]` text and three sides of its window's coloured frame; shown live with the 4.3.20 binary in Traces [42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and [43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt)), which `4.3.20` does not fix.

## Technical Details

### Upstream locations

- `qubes-gui-daemon/gui-daemon/xside.c:358-379` (`mkwindow()`)
- `qubes-gui-daemon/gui-daemon/xside.c:2489-2714` (`do_shm_update()`: clamp at lines `2516-2530`, early returns at lines `2640-2674`, `if (!do_border) return;` at line `2705`, `XDrawRectangle` border loop at lines `2708-2712`)
- `qubes-gui-daemon/gui-daemon/xside.c:3135-3152` (`handle_shmimage()`)
- `qubes-gui-daemon/gui-daemon/xside.c:3744-3803` (`handle_map()`, calling `do_shm_update()` at line `3790` before `XMapWindow()` at line `3794` and `XRaiseWindow()` at line `3800`)
- `qubes-gui-daemon/gui-daemon/xside.c:4108-4137` (`handle_window_dump()`)
- `qubes-gui-daemon/gui-daemon/xside.h:313-340` (`put_shm_image()`)

### Root cause

1. **`mkwindow()` relies solely on `do_shm_update()` to paint borders:** `mkwindow()` (`xside.c:372-379`) creates every local X11 window with X11 `border_width = 0` and a solid background pixel. For `override_redirect=1` windows, `xfwm4` adds no window frame, so the `XDrawRectangle` loop at the end of `do_shm_update()` (`xside.c:2708-2712`) is the **only** code path that paints the mandatory 2-pixel colored Qubes border (`BORDER_WIDTH = 2`).
2. **Clamping to a `1x1` SHM image triggers an early return before border drawing:** `handle_window_dump()` (`xside.c:4108-4137`) has no `is_mapped` check and accepts a `1x1` dump backed by 1 Xen grant page (`4096 >= 4` bytes) without generating an X11 `Expose` event. When the guest then sends `MSG_MAP(override_redirect=1)`, both `handle_map()`'s pre-map `do_shm_update(0, 0, W, H)` (line `3790`, which also runs before `XMapWindow()`) and Xorg's subsequent `Expose(0, 0, W, H)` enter `do_shm_update()`, clamp `w = min(W, 1) = 1` and `h = min(H, 1) = 1` (lines `2523-2530`), see `border_width > x` (`2 > 0`) and `w <= border_width - x` (`1 <= 2`), and immediately `return;` at line `2642` without drawing any border.
3. **Interior-only `MSG_SHMIMAGE` blits full attacker content with `do_border == false`:** The guest next sends `MSG_WINDOW_DUMP(W, H)` (attaching the full image without emitting `Expose`) followed by `MSG_SHMIMAGE(x=2, y=2, w=W-4, h=H-4)`. Because `x == 2`, `y == 2`, `right == W - 2 == right_allowed`, and `bottom == H - 2 == bottom_allowed`, none of the four border-clipping branches set `do_border = 1`. `put_shm_image()` (`xside.h:313-340`) blits the entire `(W-4)x(H-4)` attacker graphic onto the raised window, and line `2705` (`if (!do_border) return;`) exits without calling `XDrawRectangle`.
4. **Suppressing future `Expose` redraws:** By re-sending `MSG_WINDOW_DUMP(1x1)` after `MSG_SHMIMAGE`, the guest ensures that any later `Expose` event also clamps to `1x1` and returns early at line `2642` while leaving the previously blitted interior pixels visible on screen.

### Fix summary

Standalone [`11316-qubes-gui-daemon-override-redirect-border-main.patch`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-main.patch) / [`r43`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch) (split from historical multi-issue [`02-qubes-gui-daemon`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) and verified live in [Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)) fixes `gui-daemon/xside.c` by:
- Initializing `bool do_border = border_width > 0;` in `do_shm_update()`.
- Replacing the five early `return;` statements (`lines 2642, 2651, 2658, 2667, 2674`) with `w = 0` / `h = 0` and gating only the SHM/tray blit block on `if (w > 0 && h > 0)`, so the `XDrawRectangle` border-drawing loop always runs whenever `border_width > 0`.
- Calling the initial `override_redirect` `do_shm_update()` in `handle_map()` **after** `XMapWindow()` rather than before mapping.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

