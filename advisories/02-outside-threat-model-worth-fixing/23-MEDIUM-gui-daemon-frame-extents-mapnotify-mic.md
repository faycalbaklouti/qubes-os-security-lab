# <a name="gui-daemon-hardening-stale-_net_frame_extents-panel-overlap-4-byte-mapnotify-stack-leak-and-untrusted-audiovm-qubesdb-mic-state"></a>GUI daemon: a popup can overlap the dom0 panel, tray icons can carry 4 bytes of dom0 stack, and the audio qube decides the mic state

In a test harness, a popup of a qube covered the top panel of dom0. A GUI daemon built from upstream `main` also sent the qube 4 bytes of leftover dom0 stack memory with each tray icon it showed. The shipped 4.3.20 package sent zeros in all 10 tray-icon maps tested. In setups with a separate audio qube, that qube decides the microphone state that dom0 trusts. No setting changes this. The fixes are patches in this repository, and [Am I affected?](#am-i-affected) shows whether the microphone item can apply to you.

These bugs are not shown to be security vulnerabilities under the Qubes threat model. The panel overlap leaves 3 of the 4 colored borders of the window visible, and the window has to be framed and unmapped first. The stack leak does cross from dom0 to a qube, but it is 4 bytes of nondeterministic stack residue with no use shown. The shipped 4.3.20 package sent zeros in all 10 tray-icon maps, over 2 runs. With a separate audio qube, which is already trusted with audio, that qube can make the microphone list of dom0 wrong. If an administrator switches a running qube back to dom0 for audio, dom0 copies the forged microphone state into its own QubesDB. A recording would also need microphone hardware attached to dom0, and the unit test showed only the copied state. The bugs are still worth fixing because the GUI daemon runs in dom0 and draws the colored borders that tell qubes apart.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW to LOW-MEDIUM per item. The file name keeps MEDIUM so that links keep working. |
| Threat model | Outside, as shown. The tray message crosses from dom0 to a qube, but the shipped package sent zeros. The review rated all three below the bar for a bulletin. |
| Shown by | Test harnesses under Xvfb and sanitizers, and a Python unit test. On bare metal, a daemon built from upstream `main` sent the 4 stack bytes. The shipped 4.3.20 package sent zeros. |
| Upstream | Not sent. See [Upstream](#upstream). |
| Fix | Two verified patches in this repository, for `main` and `release4.3` |

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

This check is safe to run in dom0:

```bash
# Check installed qubes-gui-daemon version and whether any qube uses a non-dom0 AudioVM:
rpm -q qubes-gui-daemon xfwm4
qvm-ls -O NAME,AUDIOVM | grep -Ev '^(NAME|dom0)\b.*dom0$'
```

No released version is known to have the fixes, so the first command only shows which version you run. The filter of the second command kept all 28 lines on a Qubes OS 4.3.2 test system, so read the `AUDIOVM` column instead of relying on the filter. Only a qube whose audio qube is something other than `dom0` or `-` can meet the microphone item. This command prints only such qubes:

```bash
qvm-ls --raw-data --fields NAME,AUDIOVM | grep -v -E '[|](dom0|-)$'
```

On a Qubes OS 4.3.2 test system without an audio qube it printed nothing on 15 December 2026.

## Plain-English summary

The GUI daemon in dom0 places the windows of each qube on screen and draws their colored borders. Three bugs in `qubes-gui-daemon` affect that work. One weakens the placement of those windows. One leaves 4 bytes of the message for a tray icon unset, so whatever dom0 stack memory sits there goes to the qube. The third trusts the QubesDB of an audio qube for the microphone state.

## Who is affected

The three code paths are the same in the installed `qubes-gui-daemon-4.3.18-1.fc41` and in tag `v4.3.19`. They are also the same in upstream `main` at the audited commit `9d1dc9648e7f`. The harnesses of [Trace 16][t16] reproduced them. Only the tray-icon test ran on a live desktop, with a separately built daemon, and there the installed 4.3.20 package sent zeros.

The audit read `qubes-gui-daemon` at `9d1dc9648e7f`. For `qubes-gui-common` it read `f8237f662f1b`. The fix of this audit still applies cleanly on upstream `main` at `4d8c2519ec`, the latest commit on 15 December 2026. It also applies on `v4.3.20`.

## What goes wrong

### A popup can overlap the dom0 top panel

A qube maps a normal framed window, unmaps it, and remaps the same window as `override_redirect=1`. `xfwm4` leaves `_NET_FRAME_EXTENTS=[2, 2, 28, 2]` attached to the window. The daemon then subtracts those stale extents, although no frame exists.

That places the window at `(-2, 0)`. It overlaps the dom0 top panel, which spans `y = 0..27`. It also pushes the 2-pixel left colored border off-screen, to `x = -2..-1`. The other 3 colored sides remain visible.

The test ran under Xvfb with ASan/UBSan:

```text
=== 2. H03-02: stale _NET_FRAME_EXTENTS panel overlap (Xvfb + ASan/UBSan) ===
[PRE-FIX ] actual X11 position = (-2, 0) (workarea starts at (0, 28))
[POST-FIX] actual X11 position = (0, 28) (workarea starts at (0, 28))
```

The review rated it LOW-MEDIUM. The frame-extents code is unchanged in upstream `main` at `4d8c2519`, the latest commit on 15 December 2026.

### A tray icon sends 4 bytes of dom0 stack to the qube

When a docked tray icon is mapped, the daemon sends the qube an 8-byte `struct msg_map_info`. Its first 4 bytes, `map_info.transient_for`, were never initialized.

This is reachable on a default installation: the dom0 panel has a system tray. A native `-O2` run in Trace 16 shows the bytes on the wire:

```text
=== 3. H03-03: process_xevent_mapnotify uninitialized transient_for (-O2) ===
[PRE-FIX ] wire transient_for = 0xdeadbeef, override_redirect = 0x00000000
```

Post-fix (`struct msg_map_info map_info = { .transient_for = 0, .override_redirect = attr.override_redirect };`): `0x00000000`, MSan clean.

It was also shown live on bare-metal Qubes OS 4.3.2 on 12 December 2026 ([proof][proofmap]). A daemon built from upstream `main` sent non-zero bytes in 5 of 5 tray-icon `MSG_MAP` messages. The build was commit `4d8c2519`. In those messages the `transient_for` field read `0xbcb79b5a`. The one-line `= { 0 }` fix sent 0.

The installed 4.3.20 package sent 0 in all 10 tray-icon maps, over 2 runs of 5, although its machine code has the same unwritten stack slot. The test binaries were built in a Fedora 41 container and run by hand next to the stock daemon. No rebuilt RPM was installed in dom0.

The review rated it LOW. It leaks only 4 bytes per docked `MapNotify` and gives no memory-corruption primitive to chain with. It was still unfixed in upstream `main` at `4d8c2519`, the build tested on 12 December 2026 and still the latest commit on 15 December.

### <a name="the-audiovm-decides-the-microphone-state-that-dom0-trusts"></a>The audio qube decides the microphone state that dom0 trusts

In opt-in `sys-audio` setups, the microphone code of the daemon reads the microphone state of each qube from the QubesDB of the untrusted audio qube. It does so for `qvm-device mic list`. It also does so when the `audiovm` property of a running qube is switched back to dom0.

In the second case it copies a forged `1` straight into the QubesDB of dom0 itself, which `pacat-simple-vchan` watches. There is no user consent and no `devices_denied` check.

A Python unit test against upstream `mic.py` (Trace 16) shows it:

```text
=== 4. H03-04: MicDeviceExtension untrusted_qdb test ===
[PRE-FIX ] forged device-list-attached:mic count = 1
[PRE-FIX ] dom0 QubesDB /audio-input-config/work after switch = b'1'
[POST-FIX] forged device-list-attached:mic count = 0
[POST-FIX] dom0 QubesDB /audio-input-config/work after unattached switch = b'0'
[POST-FIX] dom0 QubesDB /audio-input-config/work after authorized attach + switch = b'1'
```

The review rated it LOW-MEDIUM. The copy needs a non-default audio qube (`sys-audio`, already trusted with audio) and an explicit admin switch of the `audiovm` of a running qube back to dom0. A recording would also need microphone hardware still attached to dom0. The file `mic.py` is unchanged in upstream at `4d8c2519`, the latest commit of the main branch on 15 December 2026.

## Fix and post-mitigation verification

The permanent fix is [`h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch`][pmain] / [`r43`][pr43]. It is split from the historical combined [`02-qubes-gui-daemon`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch).

The patch keeps the border invariant of the sibling finding. It guards `_NET_FRAME_EXTENTS` on `!vm_window->override_redirect && vm_window->local_frame_winid != 0`. It zero-initializes `struct msg_map_info`. And it tracks authorized mic attachments in trusted `dom0` state inside `MicDeviceExtension`, with `property-reset:audiovm` support.

The `release4.3` port adds the `attached_vms` resync when `sys-audio` restarts. The build and test log covers FC41/FC44 builds, Xvfb, MSan and pytest ([log](../../verification/verified-patches/userspace-c/h03-gui-daemon-invariants-build-and-test.log)).

To verify after patching, run all reproducers in [`reproducers/H03-01-to-04-gui-daemon-invariants/`][repro] under `clang -Wall -Wextra -Werror -fsanitize=address,undefined`. Use MSan for `test_mapnotify_uninit.c`, and run `python3 test_mic_untrusted_qdb.py`. The folder holds `test_frame_extents_invariant.c`, `test_mapnotify_uninit.c` and `test_mic_untrusted_qdb.py`.

### Upstream

None of the three was sent.

The one-line stack-leak fix has not been submitted. The impact is small, and ten pull requests of this audit to `qubes-gui-daemon` are still waiting for review.

The panel overlap was not sent separately, because 3 of 4 border sides stay visible. The frame work for override-redirect windows is in [qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193), which marmarek merged on 17 December 2026 and `qubes-gui-daemon` 4.3.21 ships ([QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt)). A maintainer asked there on 15 December 2026 whether a simpler check would be enough ([review](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920)). Upstream reworked the border drawing in `xside.c` on 5 December.

The microphone item needs its own review before anything is filed, because the fix is a design change: trusted attach state in dom0. The live microphone issue of the same area is open as [qubes-issues#11368](https://github.com/QubesOS/qubes-issues/issues/11368), with the fix [qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198).

The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

The full colored-border bypass of the sibling finding is in [its own advisory](../01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md).

## <a name="technical-details--verification-trace-16"></a>Technical details

The three folds below give the code paths and the extra checks for each item. The traces are under [What goes wrong](#what-goes-wrong).

<a name="1-stale-_net_frame_extents-subtraction-h03-02"></a>
<details>
<summary>Stale <code>_NET_FRAME_EXTENTS</code> subtraction</summary>

The code paths are `qubes-gui-daemon/gui-daemon/xside.c:470` (`override_redirect_padding = 0`) and `2019-2077`, where `moveresize_vm_window()` unconditionally calls `XGetWindowProperty(frame_extents)` whenever `!vm_window->is_docked`. Further paths are `2082-2176` (`force_on_screen()`), `2245-2310` (`process_xevent_configure()`) and `3778-3803` (`handle_map()`).

The live `xfwm4` was checked too. Disassembly of the live dom0 `/usr/bin/xfwm4` (`xfwm4-4.18.0-4.fc41.x86_64`) and upstream `src/client.c` `clientUnframe()` confirm that `xfwm4` deletes only `_NET_WM_STATE`, `_NET_WM_DESKTOP`, and `_NET_WM_ALLOWED_ACTIONS` on unmap. It never deletes `_NET_FRAME_EXTENTS`.

</details>

<a name="2-uninitialized-transient_for-in-process_xevent_mapnotify-h03-03"></a>
<details>
<summary>Uninitialized <code>transient_for</code> in <code>process_xevent_mapnotify()</code></summary>

The code paths are `gui-daemon/xside.c:2747-2753` (`struct msg_map_info map_info; map_info.override_redirect = attr.override_redirect; write_message(g->vchan, hdr, map_info);`), `2856-2860` (`process_xevent_xembed`) and `3830-3834` (`handle_dock`). The struct is `{ uint32_t transient_for; uint32_t override_redirect; }` in `qubes-gui-common/include/qubes-gui-protocol.h:186-189`.

Default reachability was confirmed in the live dom0. `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml` includes `plugin-6='systray'`, and `rpm --eval %{optflags}` is `-O2 -g` with no `-ftrivial-auto-var-init`.

A guest sending `MSG_CREATE` + `MSG_DOCK` triggers `XMapWindow()` via `process_xevent_xembed()` with `is_mapped == 0`. That enters the `else` branch and sends 4 uninitialized stack bytes over vchan.

Clang MemorySanitizer (`-fsanitize=memory -fsanitize-memory-track-origins=2`) deterministically reports `Uninitialized bytes in write at offset 0 inside [..., 8) ... map_info`.

</details>

<a name="3-untrusted-audiovm-qubesdb-in-micdeviceextension-h03-04"></a>
<details>
<summary>Untrusted audio-qube QubesDB in <code>MicDeviceExtension</code></summary>

`mic.py` reads `/audio-input-config/<vm>` from the `untrusted_qdb` of the audio qube. The code paths are `qubes-gui-daemon/qubesguidaemon/mic.py:102-120` (`on_device_list_attached_mic`) and `205-242` (`on_property_set`). The second copies `oldvalue.untrusted_qdb` to `newvalue.untrusted_qdb` and omits `property-reset:audiovm`.

Further paths are `qubes-core-admin/qubes/vm/adminvm.py:335-341`, where `AdminVM.untrusted_qdb` returns `qubesdb.QubesDB('dom0')`, and `pulse/pacat-simple-vchan.c:910-934, 997-1024`.

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether these GUI daemon and window-manager bugs could let a qube take over the instruction pointer (`RIP`) of the daemon. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The bugs change window borders or clipboard state, or end in a clean `exit(1)`, and none of the tested cases corrupted memory. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check inspected the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary with `readelf` and `elf_cfg_check.py`. It also used the mechanism checks `M3`/`M7` ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)) and `M2` ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md)). The binary has PIE, Full RELRO (`BIND_NOW`), NX and Intel CET (`IBT, SHSTK`), and `0` untrusted format strings.

It has `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`. `update_work_area` exits or `goto`s before indexing `scratch[0..3]` when `_NET_WORKAREA` is short.

`42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings.

Across all `84` forked `pc_guard` runs, `canary_hits = 0` and `PC_CONTROLLED = 0`. The runs cover GCC and Clang, before the fix and with `-DFIX_APPLIED` after it.

The proof index files this result as Class A1: no tested case gave `PC` control, before or after the fix (`PC_CONTROLLED = 0`).

The proof is [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 12 December 2026 | The upstream status per patch was added. |
| 12 December 2026 | The three items got separate verdicts. |
| 15 December 2026 | The bare-metal tray-icon run of 12 December was added, and the statements about upstream `main` now name the commit they were checked on. |

An earlier version of this page said that nine pull requests of this audit to `qubes-gui-daemon` were waiting for review. On 14 and 15 December 2026 there were ten.

On 15 December 2026 the page stopped saying that every code path of the installed package is byte-identical to upstream `main`: only the three affected code paths match. The summary no longer says that the tray message always carries stack memory.

## Review records

<details>
<summary>The third-pass findings and their verifier verdict (links)</summary>

The finding IDs in the third-pass ledger are `H03-02` (**LOW-MEDIUM**) for the panel overlap, `H03-03` (**LOW**) for the stack leak and `H03-04` (**LOW-MEDIUM**) for the microphone item. Some earlier audit notes called the stack leak `H03-02`. The fix of this audit is the `h03` patch pair. The sibling `H03-01`, the full 2px colored border bypass, survived as `CONFIRMED_QSB` in folder 01.

The hunter report is [`h03-gui-daemon`](../../verification/adversarial-review/third-pass/h03-gui-daemon-result.json). The verifier from the opposite model family is [`v03-gui-daemon`](../../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json): `DOWNGRADED` on `H03-02`, `H03-03`, `H03-04`.

The records name the pairing of model families for the third pass, not the model of each step.

</details>

[t16]: ../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt
[proofmap]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md
[pmain]: ../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch
[pr43]: ../../patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch
[repro]: ../../reproducers/H03-01-to-04-gui-daemon-invariants/

Models used: finding and verification by Claude Fable 5.2 or Claude Opus 5.5 paired with Gemini 4 Carbon or Gemini 4 Neon, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
