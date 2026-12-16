# Fuzzing the GUI daemon and the GUI agent, 13 December 2026

No memory-safety bug in dom0, no cross-qube window effect and no clipboard leak turned up in 12,947,638 executions over about 4 hours. The GUI daemon `qubes-guid` was fuzzed with the messages a qube sends it, against a real X server with the shipped `shmoverride.so` preloaded, and the GUI agent `qubes-gui` with the messages a GUI daemon sends it. It found three bugs, none with security impact: an abort and a move loop in the daemon on stale frame extents ([proof](../QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop/README.md)), four uninitialized bytes in a message the agent sends ([proof](../QubesOS__qubes-gui-agent-linux__unchecked-xgetwindowattributes/README.md)), and an 88-byte leak in the daemon on a rejected window ([proof](../QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/README.md)). A clean run doesn't prove the absence of bugs. The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) give all seven verdicts.

## What was fuzzed

| Target | Versions | Built from |
|---|---|---|
| `qubes-guid` (`gui-daemon/xside.c` with `trayicon.c`, `png.c`, `txrx-vchan.c`, `double-buffer.c`, `error.c`, `list.c`) | `qubes-gui-daemon` `main` at `4d8c2519ec70` and the 4.3.20 source of the shipped `qubes-gui-daemon-4.3.20-1.fc41` | unmodified sources, compiled into an in-process libFuzzer target |
| `qubes-gui` (`gui-agent/vmside.c` with `clipboard-png.c`, `encoding.c`, `txrx-vchan.c`, `error.c`, `list.c`) | `qubes-gui-agent-linux` `main` at `2ff799ab8542` and `v4.3.21`, each with the tracker's advisory 09 patch applied, so that its known bugs don't hide new ones | the same way |

The builds used Clang 19.1.7 from Fedora 41 with `-O1 -g -fsanitize=address,undefined,float-divide-by-zero -ftrivial-auto-var-init=pattern` in a Fedora 41 container on a KVM host ([`harness/Containerfile`](harness/Containerfile), [`evidence/shipped.txt`](evidence/shipped.txt) for the package list). Each daemon worker ran against its own `Xvfb` (`xorg-x11-server-Xvfb-21.1.23-3.fc41`) with the shipped 4.3.20 `shmoverride.so` preloaded through a small Xen stand-in ([`harness/stubxen.c`](harness/stubxen.c), [`harness/worker-common.sh`](harness/worker-common.sh)), so the real shared-memory lock and mapping checks ran. The shipped `/usr/bin/qubes-guid` (SHA-256 `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04`) was unpacked, not installed. It imports `__assert_fail` and carries the assertion strings, which is why an assertion found in the source build also ends the shipped binary ([`evidence/shipped.txt`](evidence/shipped.txt)).

## Harness

The input is a structured record that interleaves a qube's message stream across several windows with pump cycles, simulated dom0 user input (keys, buttons, motion, copy and paste), system-tray cycles, screensaver windows and, with `U22_WM=1`, a reparenting window-manager model that keeps `_NET_FRAME_EXTENTS` on a window after unmapping it, the way `xfwm4` does. A custom mutator keeps the records well-formed ([`harness/u22_fmt.h`](harness/u22_fmt.h), [`harness/guid_mut.c`](harness/guid_mut.c), [`harness/guid_drv.c`](harness/guid_drv.c), [`harness/agent_drv.c`](harness/agent_drv.c)). Three oracles ran on every execution ([`harness/u22_rt.c`](harness/u22_rt.c)): the daemon must never send clipboard data to the qube without a dom0 paste key, and must never change the dom0 clipboard files without a dom0 copy key. Every outbound message is scanned for the `0xaa` pattern that `-ftrivial-auto-var-init=pattern` writes into uninitialized stack memory; and after each clean input, any allocation or pixmap left behind, any zombie child and any lost X connection is reported.

## Campaign

The workers ran from 01:09 UTC on 13 December, pinned to 6 cores, with restarts at 01:21, 01:27, 01:32 and 01:40 UTC as the window-manager model and the honest-agent mode were added ([`evidence/campaign.txt`](evidence/campaign.txt), with each worker's binary hash). The host's KSM status wasn't recorded. No result depends on timing or memory. Per worker ([`evidence/campaign-stats.txt`](evidence/campaign-stats.txt)):

| Worker | Target and build | Variants cycled | Executions | Peak edges | Peak features | Saved artifacts |
|---|---|---|---|---|---|---|
| main-0 | `qubes-guid` `main` | default | 2,033,774 | 810 | 5,287 | 0 |
| main-1 | `qubes-guid` `main` | default to noovr, before the WM model | 184,153 | 821 | 5,067 | 0 |
| main-2 | `qubes-guid` `main` | verbose, ebuf, hvm, guivm, deny, default | 2,091,855 | 828 | 5,374 | 0 |
| main-5 | `qubes-guid` `main` | default, first slice | 186,794 | 808 | 4,956 | 0 |
| mainwm-1 | `qubes-guid` `main`, WM model | default, utf8fs, tray variants, ebuf, hvm, guivm, deny, noovr | 66,693 | 810 | 5,103 | 1 |
| mainwm2-1 | `qubes-guid` `main`, WM model | all 11 variants | 932,537 | 834 | 5,461 | 10 |
| r43-3 | `qubes-guid` 4.3.20 | default | 3,744,767 | 751 | 4,888 | 0 |
| r43-4 | `qubes-guid` 4.3.20 | 10 non-default variants, before the WM model | 281,290 | 774 | 4,630 | 0 |
| r43wm-4 | `qubes-guid` 4.3.20, WM model | first WM slice | 93,593 | 750 | 4,695 | 0 |
| r43wm2-4 | `qubes-guid` 4.3.20, WM model | all 11 variants | 1,438,402 | 782 | 5,046 | 11 |
| amainfix-6 | `qubes-gui` `main` + advisory 09 | default, verbose, uinput, wipe, nomod, big | 1,257,738 | 459 | 2,993 | 2 |
| ar43fix-7 | `qubes-gui` 4.3.21 + advisory 09 | default, verbose, uinput, wipe, nomod | 636,042 | 396 | 2,472 | 3 |

Totals: 11,053,858 daemon and 1,893,780 agent executions; 74,700 saved corpus inputs (29,181 for the `main` daemon, 26,309 for 4.3.20, 11,917 and 7,293 for the two agents); 27 campaign artifacts and 22 artifacts from the pilot runs. Only the statistics file and campaign log remain.

## Every artifact, replayed

All 49 artifacts were replayed on stock and patched builds of both versions ([`evidence/triage.tsv`](evidence/triage.tsv): artifact, target, build, variant, WM model on or off, exit status, wall time, result).

| Artifacts | Count | What they are |
|---|---|---|
| `r43wm2-*-crash-*`, abort in `do_shm_update()` | 7 | the stale-frame-extents abort: exit 77 on stock `main` and 4.3.20 with the WM model, exit 0 on both builds with the advisory 23 patch, exit 0 without the WM model |
| `mainwm*-timeout-*`, `*-slow-unit-*`, `r43wm2-*-timeout-*` | 15 | the stale-frame-extents move loop: 8.5 s to over 61 s per input on stock, 11 to 42 ms with the advisory 23 patch |
| `amainfix-*-crash-*`, `ar43fix-*-crash-*` (agent) | 5 | one reproduces: a heap-buffer-overflow in `handle_targets_list()`, the format-8 `TARGETS` property read that advisory 09 already covers (exit 1 on the trees without that patch, 0 with it). The other four replay clean on every build; the lane's triage attributed two of them to the same read, hit in the first slice before the patched build was in place, and two to a signed overflow when the GUI daemon sends extreme pointer coordinates, which the agent trusts by design. That attribution rests on the campaign-time reports, which weren't kept |
| pilot artifacts (`r43-default-3-*`, `r43-traybg-4-*`, `main-*-*`) | 22 | harness bugs of the pilot runs, fixed before the campaign; none reproduces on the campaign builds |

The leak tracker recorded one kind of leftover allocation on normal message completion across all daemon runs, the 88-byte window record of a rejected `MSG_CREATE`. Every recorded site is in `handle_create()` ([`evidence/leak-sites.txt`](evidence/leak-sites.txt)). The agent runs left no leak.

## Coverage

Replaying the final corpora on coverage builds gives the function lists in [`evidence/funcs-guid-main.txt`](evidence/funcs-guid-main.txt) (the daemon, on a `main` build that carries the advisory 23 patch) and [`evidence/funcs-agent-main.txt`](evidence/funcs-agent-main.txt) (the agent): every message handler and X event handler of both programs was reached. The daemon functions not in the list are its startup and command-line parsing, which run once before the fuzzer starts, teardown and signal stubs, and the optional qrexec clipboard helpers. The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md#checked-and-found-clean) list what held up: message framing and length checks, the shared-memory window paths and `shmoverride.so`'s checks, clipboard isolation (0 oracle triggers in 11,053,858 executions), window titles, classes, cursors, hints, flags and tray docking on the daemon side. All daemon-to-agent handlers, PNG clipboard conversion, UTF-8 validation and cursor hashing on the agent side.

## Limits

- Everything ran against `Xvfb` in a container, not a live dom0 display. No qube was involved; the harness replaced the vchan.
- The daemon ran as the fuzzing user, not setuid root as shipped.
- Fuzzing used a window-manager model. The stale-frame-extents finding also reproduced on `xfwm4` 4.18.0-4.fc41.
- The Windows GUI agent, the Wayland agent and the daemon's optional qrexec clipboard path weren't fuzzed.

## Files

| Path | What |
|---|---|
| `evidence/campaign.txt`, `evidence/campaign-stats.txt`, `evidence/host.txt` | the campaign log with worker binary hashes, the per-worker statistics, the container boot id and image |
| `evidence/triage.tsv` | every artifact replayed on every build |
| `evidence/leak-sites.txt` | the allocation sites the leak tracker recorded |
| `evidence/funcs-guid-main.txt`, `evidence/funcs-agent-main.txt` | the functions the final corpora reach |
| `evidence/shipped.txt` | the shipped packages and binaries used, with hashes and the assertion check |
| `harness/` | container files, build scripts, the glue and driver sources, the record format and mutator, the runtime oracles, the Xen stand-in, seed generators, worker and triage scripts, the real-`xfwm4` replay scripts |

In the scripts, `kvm-host-2` replaces the host's name, `/srv/audit/gui-fuzz` the internal work path and `gui-fuzz` an internal campaign label. The campaign log already carried a placeholder for the host name. Nothing else was changed. Corpora and the binary artifacts are not included.

Models used: harness, builds and the 4-hour campaign by Claude Fable 5.2 (which also started the replay of the artifacts before its provider declined to continue), inspection of the replay results, the real-`xfwm4` runs and the duplicate checks by Gemini 4 Neon until its provider stopped it, coverage extraction, duplicate checks against the open PRs and advisories, the patch files and the lane's reports by Gemini 4 Carbon, verification of the three findings by Gemini 4 Carbon, text by Claude Fable 5.1.

Written with AI assistance.
