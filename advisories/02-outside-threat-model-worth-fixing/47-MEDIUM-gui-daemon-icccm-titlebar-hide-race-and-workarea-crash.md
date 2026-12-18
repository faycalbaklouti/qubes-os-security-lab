# All qube windows close when a dom0 program makes the desktop's work-area list too short (`qubes-guid`, no security impact)

Every qube window disappears at once when a program in dom0 sets the current desktop number past the end of the desktop's work-area list. Each running `qubes-guid` exits on the X error that follows. No qube can cause this, and the window managers tested don't produce that state, so there is nothing to do.

This is not a security vulnerability under the Qubes OS threat model. Only a dom0 program or the window manager can write the root-window properties involved, and no qube can create the mismatch. It is still worth fixing as a reliability bug: one inconsistent property closes every qube window, and the fix is small.

> The title-bar issue formerly on this page moved to [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) in the threat-model folder on 8 December 2026. There, a compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides; only a thin band in the qube's colour stays visible at the top. That page has the evidence, the self-check and the workaround. Qubes OS fixed it with [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt) on 17 December 2026, in `qubes-gui-daemon` 4.3.21. This page keeps its address so that existing links still work.

| Status | 18 December 2026 |
|---|---|
| Rating | Reliability bug, no security impact demonstrated. The file name keeps MEDIUM from the title-bar issue it was ranked with. |
| Threat model | Outside. Only dom0 programs can write the properties involved. |
| Who can trigger it | A dom0 program or the window manager that sets `_NET_CURRENT_DESKTOP` to N while `_NET_WORKAREA` has fewer than N+1 entries |
| Shown by | The real `qubes-guid` on test X servers, including the official binaries inside a live dom0. It exits before the fix and stays alive after it. |
| Fix | Commit 2/2 of each file in [`p4-gui-x11`][p4] |
| Upstream | [#11356][i11356], labelled `P: minor`, and pull request [`qubes-gui-daemon#196`][pr196]. Both open, with no maintainer comment, on 17 December 2026. |
| Workaround | None needed. Don't run dom0 tools that write inconsistent `_NET_WORKAREA` and `_NET_CURRENT_DESKTOP` values. |

## What goes wrong

`qubes-guid` reads the work area of the current desktop from the root window to keep qube windows on screen. It asks the X server for the entries of `_NET_WORKAREA` that belong to desktop number N. If the list is shorter than that, the X server answers with a `BadValue` error. `qubes-guid` treats every X error it doesn't expect as fatal, so it exits, and every window of that qube goes with it. Every running `qubes-guid` reads the same property, so all qube windows close at once.

The fix reads `_NET_WORKAREA` from its start and uses the existing "keep the old values" path when the list is too short. A desktop number that is too large is safe, because it is capped at 2^20 before use. With the real `qubes-guid` on `Xvfb`, 2 of 6 checks pass before the fix and 6 of 6 after it, on both branches.

## Am I affected?

Run this in dom0. It only reads:

```bash
rpm -q qubes-gui-daemon
xprop -root _NET_CURRENT_DESKTOP _NET_WORKAREA
```

On a normal Xfce desktop `_NET_WORKAREA` has 4 numbers per desktop, and the current desktop number is smaller than the number of desktops, so nothing happens. The exit was shown on plain `v4.3.20` and upstream `main` in `Xvfb`, and with the official 4.3.18 and 4.3.20 `qubes-guid` binaries in [Trace 43][t43], part C. The code was added upstream in December 2020, so 4.0-era releases don't have it. Other releases weren't tested.

## How it was shown

These runs are lab-assisted: a test script set the two properties, because no tested window manager publishes such a state. Xfwm4 4.18 and the other window managers tried in the lab didn't.

The real `qubes-guid` ran on `Xvfb` with desktop 2 and a one-entry `_NET_WORKAREA`. Plain upstream `v4.3.20` and `main` exit with `BadValue` in `X_GetProperty` and exit code 1. With the fix they stay alive (check `S06` in the [`p4-gui-x11` README][p4]).

The same test ran on a separate `Xvnc :99` server inside a live dom0, with the official binaries ([Trace 43][t43], part C). The installed `qubes-guid` 4.3.18 and the one from the signed 4.3.20 package both exit, with `BadValue` in `X_GetProperty` and exit code 1. `v4.3.18` and `v4.3.20` with the fix stay alive and log `Invalid _NET_WORKAREA property ... Using old values`.

[Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) showed `EXITED -> ALIVE` earlier, with a "before" binary that already carried earlier patches of this audit.

To verify a fix, maintainers can replay check `S06` of the [`p4-gui-x11` README][p4]. With the fix, `qubes-guid` logs `Invalid _NET_WORKAREA property ... Using old values` and stays alive. End users have nothing to check.

## Fix and upstream

The fix is commit 2/2 of each file in [`patches/verified/post-saturation/p4-gui-x11/`][p4]. There are 6 files, for the different bases, and commit 1/2 is the `08-MEDIUM` fix. It was filed as [#11356](https://github.com/QubesOS/qubes-issues/issues/11356) with the PGP-signed pull request [`qubes-gui-daemon#196`](https://github.com/QubesOS/qubes-gui-daemon/pull/196). Every review of the fix passed it, all of them lab-assisted. Both placement reviews of 8 December 2026 kept this bug in this folder.

[Advisory 43](43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md) covers earlier, related window-manager work.

## Corrections

When the title-bar issue moved to [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) on 8 December 2026, these earlier claims of the page were withdrawn. The live [Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) on the stock packages and section 9 of the final review (linked under Review records) showed them to be wrong or untested:

1. That the 2-pixel border of `qubes-guid` in the qube's colour stays on screen in every case. On the stock packages the window manager's frame cuts it off on three sides. In Trace 42, 0 of 816 border pixels were left at the bottom, 4 of 642 on the left and 4 of 642 on the right. The coloured strips of the window manager on those sides are covered too.
2. That the title bar is covered only where the top of the work area is less than 24 pixels. That rule described a build with earlier patches of this audit (including `h03`), not the stock package. On the stock packages, with the default 31-pixel top panel, the qube's window starts 7 rows below the top of the title bar and covers the `[qube-name]` text (Trace 42).
3. The statements about other monitors and about two other window managers. Xfwm4 publishes one work area for the whole X screen. In the lab runs of the final review, the minimize sequence didn't reach the faulty state on one of those window managers and left nothing visible on the other. None of this was tested live.
4. That the minimize sequence works every time, with no timing involved. It worked 5 of 5 times on each stock build in Trace 42, and 14 of 15 times in the lab runs of the final review.
5. That the impact is an oversized, fullscreen window. In Trace 42 the fullscreen state hides nothing: the full title bar and all four sides of the border are visible. The impact is the hidden name and frame sides, which happen at 27.4% of the work area.
6. Trace 39 as a picture of the stock behaviour. Its "before" binary was `v4.3.18` plus earlier patches of this audit, and its `border_px` value was one 2x2 corner sample of the window, not a count of what was on screen. Trace 39 stays valid for what it measured. For the title-bar issue on the stock packages, use Trace 42.

The fix files didn't change with this split.

## Code execution

A separate check asked whether this bug, or the window-border and clipboard bugs reviewed with it, lets anything control the instruction pointer (`PC` or `RIP`). None of them does, before or after the fix: they affect window borders or clipboard state, or cause a clean `exit(1)`, and none corrupts memory.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

The check inspected the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary with `readelf` and `elf_cfg_check.py`, plus [proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) (`M3`, `M7`) and [proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) (`M2`). It confirmed PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`. `update_work_area` exits or jumps away before it indexes `scratch[0..3]` when `_NET_WORKAREA` is short. `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC and Clang, before the fix and after it with `-DFIX_APPLIED`), `canary_hits = 0` and `PC_CONTROLLED = 0`. The verdict class is A1: control of `PC` is structurally absent.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

The fix, commit 2/2, passed every review it had: `claude-fable-5-2` (round 1 PASS, section 6 of the [final review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md), whose section 9 holds the corrections above), the [`gemini-4-carbon` cross-signoff](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) in rounds 1 to 4, and QA by `claude-opus-5-5`. The ledger notes that the first file named as a `gemini-4-carbon` review of this lane was written by `gemini-4-neon`.

The placement of the title-bar issue was reviewed on 8 December 2026 by `claude-fable-5-2` and `gemini-4-carbon` after the live Trace 42; both said "promote, MEDIUM". Both reviews keep the work-area bug in this folder: [Fable](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-01-trace-42-placement-review.md), [Gemini](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p4-01-trace-42-placement-review.md). The [ledger](../../verification/verified-patches/post-saturation/README.md) lists every step.

The review files use internal IDs: `P4-01` for the title-bar issue, now [`08-MEDIUM`](../01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), and `P4-02` for the work-area bug on this page.

</details>

[p4]: ../../patches/verified/post-saturation/p4-gui-x11/README.md
[t43]: ../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[i11356]: https://github.com/QubesOS/qubes-issues/issues/11356
[pr196]: https://github.com/QubesOS/qubes-gui-daemon/pull/196
[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json

Models used: finding and fix not recorded, patch review by Claude Fable 5.2, Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, placement review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5.
