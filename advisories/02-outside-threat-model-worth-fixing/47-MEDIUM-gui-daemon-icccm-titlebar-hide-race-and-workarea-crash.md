# `qubes-guid` exits when the desktop's work-area list is too short (dom0 only; no security impact demonstrated) — not a Qubes security bulletin

> **The title-bar issue that used to be the first part of this page (`P4-01`) is now [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) in the threat-model folder** (moved on 8 December 2026 after live [Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and placement reviews by `claude-fable-5-2` and `gemini-4-carbon`, both "promote, MEDIUM"). In one sentence: a compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides; only a thin band in the qube's colour stays visible at the top of the window. Read [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) for the evidence, the self-check and the workaround. This page keeps its old address so that existing links work, and now covers only the second, unrelated issue (`P4-02`).

**What breaks, in one sentence:** if a dom0 program sets the desktop's root-window properties so that the current desktop number points past the end of the `_NET_WORKAREA` list, every running `qubes-guid` exits and all qube windows disappear at once; no qube can cause this.

| | |
|---|---|
| **Classification** | Outside the Qubes security-bulletin bar (`02-outside-threat-model-worth-fixing`). dom0 only; no security impact demonstrated. Only a dom0 X client or the window manager can write the root-window properties involved; no qube can create the mismatch. (The file name still says MEDIUM because it was ranked together with `P4-01`; on its own `P4-02` is a reliability bug.) |
| **Who can trigger it** | A program in dom0 (or the window manager) that sets `_NET_CURRENT_DESKTOP` to N while `_NET_WORKAREA` has fewer than N+1 entries. Xfwm4 4.18 and the other window managers tested in the lab do not publish such a state. |
| **How it was proven** | Lab-assisted: real `qubes-guid` on `Xvfb` (desktop 2 with a one-entry `_NET_WORKAREA`): plain upstream `v4.3.20` and `main` exit (`BadValue` in `X_GetProperty`, exit code 1); with the fix they stay alive ([`p4-gui-x11` README](../../patches/verified/post-saturation/p4-gui-x11/README.md), check `S06`). Also on a separate `Xvnc :99` server inside the live lab `dom0`, with the official binaries ([Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part C): the installed `qubes-guid` 4.3.18 and the one from the signed 4.3.20 package both exit (`BadValue` in `X_GetProperty`, exit code 1); `v4.3.18` and `v4.3.20` with the fix stay alive and log `Invalid _NET_WORKAREA property ... Using old values`. A test script in `dom0` set the two properties. ([Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) showed `EXITED -> ALIVE` earlier, with a "before" binary that carried this project's earlier patches.) |
| **Reviews** | Commit 2/2 (this fix) passed every review it had: `claude-fable-5-2` (round 1 PASS, [review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md) section 6), the [`gemini-4-carbon` cross-signoff](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) (Rounds 1–4) and `claude-opus-5-5` QA. All lab-assisted. Both placement reviews of 8 December 2026 keep `P4-02` in this folder ([Fable](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-01-trace-42-placement-review.md), [Gemini](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p4-01-trace-42-placement-review.md)). See the [ledger](../../verification/verified-patches/post-saturation/README.md). |
| **Fix & upstream PR** | Commit 2/2 of each file in [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/README.md) (6 files for the different bases; commit 1/2 is the `08-MEDIUM` fix; filed upstream as [#11356](https://github.com/QubesOS/qubes-issues/issues/11356) and PGP-signed PR [`qubes-gui-daemon#196`](https://github.com/QubesOS/qubes-gui-daemon/pull/196)). |
| **Workaround** | None needed for qubes; do not run dom0 tools that write inconsistent `_NET_WORKAREA` / `_NET_CURRENT_DESKTOP` values. |

## What goes wrong, in plain English

`qubes-guid` reads the work area of the current desktop from the root window to keep qube windows on screen. It asks the X server for the entries of `_NET_WORKAREA` that belong to desktop number N. If the list is shorter than that, the X server answers with a `BadValue` error, and `qubes-guid` treats every X error it does not expect as fatal: it exits, and with it every window of that qube. Every running `qubes-guid` reads the same property, so all qube windows close at once.

The fix (commit 2/2) reads `_NET_WORKAREA` from its start and uses the existing "keep the old values" path when the list is too short. A too-large desktop number is safe (capped at 2^20 before use). Real `qubes-guid` + `Xvfb`: 2 of 6 checks pass before, 6 of 6 after, on both branches.

## Am I affected? (dom0, read-only)

```bash
rpm -q qubes-gui-daemon
xprop -root _NET_CURRENT_DESKTOP _NET_WORKAREA
```

The `_NET_WORKAREA` exit was shown on plain `v4.3.20` and upstream `main` in `Xvfb`, and on the official 4.3.18 and 4.3.20 `qubes-guid` binaries in [Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part C. The code was added upstream in December 2020, so 4.0-era releases do not have it; other releases were not tested. On a normal Xfce desktop `_NET_WORKAREA` has 4 numbers per desktop, and the current desktop number is smaller than the number of desktops, so nothing happens.

## Verify

There is no end-user action. Maintainers can replay check `S06` of the [`p4-gui-x11` README](../../patches/verified/post-saturation/p4-gui-x11/README.md): with the fix, `qubes-guid` logs `Invalid _NET_WORKAREA property ... Using old values` and stays alive.

## What changed on this page on 8 December 2026 (visible corrections)

The `P4-01` text that was here before has been replaced by [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md). These earlier statements about `P4-01` are **withdrawn**, because the live Trace 42 on the stock packages and the `claude-fable-5-2` review (section 9 of the [P4 review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md)) showed them to be wrong or untested:

1. **That the qube-coloured 2-pixel border of `qubes-guid` remains on screen in every case.** On the stock packages the window manager's frame cuts it off on three sides (bottom 0 of 816, left 4 of 642, right 4 of 642 border pixels in Trace 42), and the window manager's own coloured strips on those sides are covered too.
2. **The rule that the title bar is covered only where the top of the work area is less than 24 pixels.** That rule described a build with this project's earlier patches (including `h03`), not the stock package. On the stock packages, with the default 31-pixel top panel, the qube's window starts 7 rows below the top of the title bar and covers the `[qube-name]` text (Trace 42).
3. **The statements about other monitors and about two other window managers.** Not supported: Xfwm4 publishes one work area for the whole X screen, and in the Fable review's lab runs the minimize sequence did not reach the faulty state on one of those window managers and left nothing visible on the other. None of this was tested live.
4. **That the minimize sequence works every time, with no timing involved.** Trace 42: 5 of 5 on each stock build; the Fable review's lab runs: 14 of 15.
5. **The oversized (fullscreen) window as the impact.** In Trace 42 the fullscreen state hides nothing (full title bar and all four border sides visible); the impact is the hidden name and frame sides, which happen at 27.4% of the work area.
6. **Trace 39 as a picture of the stock behaviour.** Its "before" binary was `v4.3.18` plus this project's earlier patches, and its `border_px` value was one 2x2 corner sample of the window, not a count of what was on screen. Trace 39 remains valid for what it measured; for `P4-01` on the stock packages, use Trace 42.

The fix files did not change with this split. Internal tracking IDs used in the review files: `P4-01` (now [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md)), `P4-02` (this page).

Related earlier work: [Advisory 43](43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

