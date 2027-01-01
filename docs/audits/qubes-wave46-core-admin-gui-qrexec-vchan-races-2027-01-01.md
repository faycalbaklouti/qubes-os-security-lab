# Wave 46: qubesd, qubes-firewall, GUI daemon, qrexec, QubesDB and vchan races

This wave audited 9 core Qubes OS repositories for Qubes OS 4.3.2. It published 22 tracker-only commits (15 fixes and 7 test commits) in 7 of them, in two verified proof bundles. We submitted nothing upstream.

One finding needs care. The GUI daemon on current `main` can still send the keys typed into a screen locker to a qube. The adversarial verifier rated it a candidate for a Qubes OS security bulletin. It ran only on a test X server, not on a live Qubes OS, so we hold it in the tracker and claim no confirmed break.

Bundle 1 covers `qubesd` and the firewall in the qube agent. Bundle 2 covers the GUI daemon, qrexec, QubesDB and vchan.

## Scope

Two audit tracks read the code and checked each finding with a test against the unchanged upstream source. A third run tried to refute the GUI findings.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| `qubesd` storage, preloaded disposables, qube startup and the firewall | 3 | 10 | 2 |
| GUI daemon, GUI agent, qrexec, QubesDB, vchan and input proxy | 6 | 9 | 5 |

Two repositories have no commit. `qubes-core-admin-linux` had nothing new after the comparison with earlier waves. In `qubes-app-linux-input-proxy`, earlier waves and an open pull request already cover every lead. A repository without a commit is not proven clean, and a repository with a commit can still have open findings (see the last table).

After the adversarial check, 1 of the 19 findings is a candidate for a security bulletin. The other 18 are reliability or hardening problems. The GUI daemon finding is described in its own section below.

## Bundle 1: qubesd preloads, storage, qube startup and qubes-firewall

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-core-admin` | 11 | A qube that stops while it suspends, pauses or resumes fails the waiting call with `QubesVMNotRunningError`, so `internal.SuspendPre` no longer hangs. A preloaded disposable that was already requested is skipped when outdated preloads are refreshed. A failed requested preload releases the caller at once, which falls back to a new disposable instead of waiting 72 seconds. A second qube started with a `netvm` that is still starting now waits for it. Removing an LVM snapshot volume drops it from the pool cache. Five fixes, 6 test commits. |
| `QubesOS/qubes-core-agent-linux` | 2 | `qubes-firewall` logs a failing `nft` call and keeps running. It used to stop when the drop-all fallback or the connected IP update failed. One fix, 1 test commit. |
| `QubesOS/qubes-core-admin-linux` | 0 | Nothing new. |

Proof bundle: [qubes-defensive-core-admin-preload-storage-firewall-20261231](../../proofs/qubes-defensive-core-admin-preload-storage-firewall-20261231/README.md), also as a [folder at commit 15555ef](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/15555ef3b55eaa587491ddb6a4b7ab21895a4b13/proofs/qubes-defensive-core-admin-preload-storage-firewall-20261231). It holds 13 commits in 2 repositories, and `trees.json` also records the base of the third.

A disposable whose preload failed kept its caller waiting for the full preload timeout. A qube that halted while suspending hung `internal.SuspendPre`, so the host suspend never went ahead. Some fixes change behaviour. A requested preload that is refreshed is now left alone instead of cleaned up while it is handed over. The suspend fix applies to `main` only. The code of the other fixes is also in `release4.3` and the audit reproduced those findings there, but the fix checks ran on `main` only.

## Bundle 2: GUI daemon, GUI agent, qrexec, QubesDB and vchan

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-gui-daemon` | 4 | The keymap fix described below. The size limit and on-screen rule for override-redirect windows run again after the work area shrinks. The audio daemon watches both vchans, so a recording vchan that closes first no longer leaves the qube without audio until it restarts. `icon-receiver` skips the error for a window that was destroyed meanwhile. |
| `QubesOS/qubes-gui-agent-linux` | 1 | `get_net_wmname()` frees the buffer for a `_NET_WM_NAME` that is not `UTF8_STRING`. |
| `QubesOS/qubes-core-qrexec` | 1 | The daemon keeps the slot of a policy child until it has read `MSG_SERVICE_CONNECT`, so a fast child exit no longer drops an allowed call between two qubes. |
| `QubesOS/qubes-core-qubesdb` | 2 | A failed header read drops the connection, so the next command reconnects, and an interrupted read is repeated. The three socket writes use `MSG_NOSIGNAL`, so a closed socket no longer kills a client with the default `SIGPIPE` action. |
| `QubesOS/qubes-core-vchan-xen` | 1 | Only a server counts a `cli_live` of 2 as waiting. A client that reads 2 in `srv_live` no longer skips the `@releaseDomain` watch and the event channel check. |
| `QubesOS/qubes-app-linux-input-proxy` | 0 | Nothing new. |

Proof bundle: [qubes-defensive-gui-qrexec-qubesdb-vchan-races-20261231](../../proofs/qubes-defensive-gui-qrexec-qubesdb-vchan-races-20261231/README.md), also as a [folder at commit def6978](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/def69787d023208d10ba99415c9219d686cc1827/proofs/qubes-defensive-gui-qrexec-qubesdb-vchan-races-20261231). It holds 9 commits in 5 repositories, one problem per commit, and no test files in the repositories. The checks live in the bundle.

## The keymap finding in the GUI daemon

The GUI daemon on `main` is at commit `74767b65a5d2`. That commit includes [qubes-gui-daemon#201](https://github.com/QubesOS/qubes-gui-daemon/pull/201) and [qubes-gui-daemon#211](https://github.com/QubesOS/qubes-gui-daemon/pull/211), both merged on 31 December 2026 and not yet in a released R4.3.2 stable package. It still calls `send_keymap_notify(g, true)` on a focus-in event with mode `NotifyWhileGrabbed`. It does the same for a focus-in event that waited in the queue while the focus moved away. The call sends the full keymap of the physical keyboard to the qube.

A malicious qube that gets the X focus while a screen locker or another client holds the keyboard grab can see the non-modifier keys the user types into that client. The precondition is a default GUI setup and a focus change during the grab. The verifier read in the xfwm4 source that such focus changes happen, and reproduced the event order with a test window manager.

What was run: the real `xside.c` from that commit, built with the address and undefined behavior sanitizers, against a real Xorg (`Xvfb`) with separate X11 clients. The locker clients used core `XGrabKeyboard` and the XI2 `XIGrabDevice` call. The keys leaked in both cases, and also for the unlock dialog model of `xfce4-screensaver`. It was not run on a live Qubes OS dom0. The verifier narrowed one sub-claim, an `EnterNotify` after a keyboard grab that started while no qube held the focus and so involved no focus change. It does not leak when dom0 or another qube has the focus. It leaked on the base only with `PointerRoot`, a keyboard-only grab and an unoccluded qube window, and the `XGetInputFocus()` check closes that case.

`XEMBED_FOCUS_IN` does not change this. No qube can send it to dom0 over vchan, so the fix only makes that handler follow the same rule as the other two. A docked tray icon that does not hold the input focus now gets only the modifiers and the keys sent before.

In the fix commit, `process_xevent()` records the grab state when the focus event arrives, and `send_keymap_notify(Ghandles *g, bool focused)` takes one boolean. Before it reads the keymap, it asks the X server for the current focus and scans the queued focus events without removing them. It sends the full keymap only if a window of the qube has the focus and no grab is recorded. It is the largest commit of the bundle on purpose: it closes the late `FocusIn`, the delayed `FocusOut` and the tray message together, and a fix of one leaves the others open.

We hold this item. New upstream posts are paused for verification, so the commit stays in the tracker until it runs on a live Qubes OS system.

### The work area finding

The hunt rated the override-redirect finding as a second bulletin candidate. The verifier confirmed that a mapped window keeps its size after the work area shrinks, so a 1600x900 window can cover all of a 1280x692 work area. It refuted the claim that all four colored border edges leave the screen. The top and left edges stay visible, and only the right and bottom edges clip off-screen. The qube cannot cause the shrink. The user has to change the resolution or unplug a monitor while such a window is mapped. We rate it low-severity hardening outside the bulletin bar.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones and compares every commit and tree with the recorded hashes. It runs each check on the base tree, where it must fail, and again on the patched tree, where it must pass. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | The real modules of `qubes-core-admin` and `qubes-firewall` run with stand-ins for libvirt, QubesDB, LVM and `nft`. Each new unit test also fails when only its fix is reverted. | 166 unit tests pass before the patches and 171 after. The firewall tests go from 30 to 32. |
| Bundle 2 | The real C source files compile with warnings as errors and the sanitizers, and `icon-receiver` runs as a Python script. The GUI checks run against `Xvfb`, and only the `xside.c` check sends `XTest` key presses. The qrexec and QubesDB checks read real unix sockets, and each forks a child. The audio check links `libpulse` and `glib-2.0` and replaces `libvchan`, QubesDB and the timer callback, so no audio server runs. The Xen libraries are stand-ins. | Each check fails on the base and passes with its patch. |
| Adversarial check | The keymap and work area findings run again on `Xvfb` with four separate X11 clients, and the code of the screen lockers `xfce4-screensaver` and `i3lock` was read, and so were `xfwm4`, GTK 3.24 and `xfce4-panel`. | The keymap finding is confirmed with the narrowing above. The work area finding is confirmed with a lower rating. |

Nothing ran on a Qubes OS system, in a real qube or against a real netvm. The suspend, preload and startup fixes are not shown on a live system. In the `qubes-core-admin` test suite 105 tests fail and 24 error on the build host, before and after the patches, because they need loop devices and parts of a dom0. The own test suites of the Bundle 2 repositories did not run. The qrexec suite needs a socket vchan library and the `gbulb` package, and the host has neither. The Xen stand-ins follow the ring rules of the real library but are not Xen.

## Observations without a patch

| Repository | Left unpatched | Why |
|---|---|---|
| `qubes-core-admin` | Concurrent `unpause()` and `DispVM.from_appvm()` can claim one preloaded disposable twice. With `snapshots_disabled`, `ReflinkVolume` still creates and keeps a revision, and `ThinVolume._remove_revisions()` keeps one. `on_dvmtemplate_remove_from_disk()` still kills a preload that was already requested. `FileVolume` has no lock, so a failed `start()` wedges `export()`. `Emitter` leaves handlers running after a cancel, and a qube that stops during `ask-to-attach` falls through to `attachDevice()`. | Not part of this series. |
| `qubes-core-admin` | `admin.vm.Remove` deletes the qube from `app.domains` before its storage goes, so a same-name recreate can be wiped. On `main`, `DispVM.start()` returns `None` instead of raising when the qube is gone. `attach_network()` starts the netvm without `await`. | Not part of this series. |
| `qubes-core-vchan-xen` | A server cannot tell a client that wrote 2 after connecting from a client that has not connected yet. It also removes its xenstore entry on the first wakeup. | Needs a larger change. |
| `qubes-core-qrexec` | `close_stdio()` shuts a socket down and never closes it. A policy child that exits successfully but never sends `MSG_SERVICE_CONNECT` leaves its slot in use. | The process exits right after, and the second case is not expected. |
| `qubes-gui-agent-linux` | A window title of exactly 127 bytes gets a trailing ellipsis as if it were cut. | Not part of this series. |

## Result

No exploit was run against Qubes OS and no Qubes OS security impact is confirmed. The keymap finding is a bulletin candidate under the verifier's rating. It was shown on a test X server only, and we hold it in the tracker. All other commits are functional or hardening fixes.

Four packages sit on cross-qube interfaces: the GUI daemon, qrexec, QubesDB and vchan. They were tested only in local harnesses.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Track 1 | Gemini 4 Neon |
| Bug finding in Track 2 | Gemini 4 Carbon |
| Adversarial check of the GUI findings | Gemini 4 Neon |
| Patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of Bundle 1 | Gemini 4 Neon |
| Review of Bundle 2, three rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found bugs, Claude Sonnet 5.5 wrote patches, tests and this report, and Gemini 4 Neon did adversarial and patch review, without hand checks.
