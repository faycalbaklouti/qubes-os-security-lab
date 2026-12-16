# Audit notes: fuzzing the stubdomain QEMU devices, the qrexec, qubesdb and libvchan parsers, and the GUI daemon and agent (13 December 2026)

Three campaigns fed about 880 million inputs to code that handles data from other qubes. They produced seven findings, none with security impact: five new bugs (F2 is two related bugs in one file), two new effects of a bug already in this tracker (F5), and a defect in an upstream test harness (F4). Each campaign reproduced its findings and tested the fixes. All other reports were known tracker bugs, harness artifacts or slow inputs. All seven stay in this tracker: since 14 December this audit sends upstream only verified security issues, and nobody has reported any of these bugs. The three campaign proofs ([QEMU][p-qemu], [qrexec, qubesdb and vchan][p-qrexec], [GUI][p-gui]) hold the logs. The seven finding proofs hold the reproducers, patches and before-and-after runs.

Nobody independently reproduced the seven findings. Each verdict rests on the campaign's own harness runs. Only the qrexec client hang was also tested live. Every number was checked against the raw logs, with two exceptions: the per-worker counts of the GUI campaign come from its statistics file, because its worker logs weren't kept, and the qube-side times of F3 come from transcribed logs. [Claims that didn't hold up](#claims-that-didnt-hold-up) lists corrections to the campaign reports.

## Findings

| ID | What breaks | Verdict and where it went | Evidence |
|---|---|---|---|
| F1 | QEMU EHCI: a guest kernel queues one transfer descriptor with a SETUP or reserved PID on a non-zero endpoint, and the stubdomain QEMU of that HVM aborts on an assertion. Every HVM qube has the device. | `bug:low`, confirmed on 4 builds including upstream master; fix tested. Tracker only: [proof][f1]. | harness: sanitizer builds driven by qtest, stock and fixed, 8 builds; device presence recorded live on bare metal |
| F2 | QEMU DMA helpers: an IDE DMA whose descriptor table maps only in part never completes, a guest reset during it hangs QEMU for good, and a bus-master stop aborts it. Needs emulated IDE disks: standalone HVMs without PV drivers, and any HVM before its kernel unplugs them. | `bug:low`, confirmed on 4 builds including upstream master; two-patch fix tested, one related abort left open. Tracker only: [proof][f2]. | harness: sanitizer builds driven by qtest, stock, each patch alone and both; gdb on 3 hung fuzzer workers |
| F3 | qrexec: a client (`qrexec-client` in dom0, so `qvm-run --pass-io`, or `qrexec-client-vm` in a qube) never exits after the remote qube dies, if the program reading its output went away first while output was buffered. | `bug:low`, reliability; 2-line fix tested. Tracker only: [proof][f3]. | live: stock signed packages against packages built from `v4.3.15` plus the fix, in dom0 and in a qube of a Qubes OS 4.3.2 test system (nested, KSM on at the host); harness before and after; upstream's 125 socket tests pass both ways |
| F4 | qubesdb: the upstream OSS-Fuzz harness for the dom0 daemon returns before it reads any input, so the parser for a qube's messages gets no fuzzing from it. | `bug:low`, test infrastructure; 6-line fix tested. Tracker only: [proof][f4]. | harness: the upstream fuzzer itself, 60 s stock (11 edges, 1 corpus input) and 60 s fixed (151 edges, 243 inputs) |
| F5 | GUI daemon: a qube maps a window, unmaps it and remaps it as a popup; `xfwm4` leaves `_NET_FRAME_EXTENTS` behind, the daemon subtracts the stale extents, and one configure message then aborts that qube's `qubes-guid` on an assertion the shipped binary carries, or makes it loop through 116 to 125 window moves. | `bug:low`, denial of service of one qube's own GUI daemon. Two more effects of the bug of [advisory 23][adv23], whose patch fixes them too. Tracker only: [proof][f5]. | harness: sanitizer builds against the real `xfwm4` 4.18.0 on `Xvfb` with the shipped `shmoverride.so`; 22 campaign artifacts replayed stock and with the advisory 23 patch; the campaign's own patch run on three hand-made cases and the seed suite |
| F6 | GUI agent: a program in the qube destroys a window right after mapping it, and the agent sends 4 uninitialized stack bytes as the `override_redirect` field of `MSG_MAP` and logs stack garbage on a configure message. | `bug:low`, stays inside one qube; 9-line fix tested. Tracker only: [proof][f6]. | harness: pattern-initialized sanitizer build on `Xvfb`, the `0xaa` bytes seen in the message, gone with the fix |
| F7 | GUI daemon: a window-creation message with a negative width or height, when the dom0 user answers the verification dialog with "Ignore", leaks the 88-byte window record. | `bug:low`, error-path leak; 4-line fix tested. Tracker only: [proof][f7]. | harness: allocation tracker on a sanitizer build, 5 leaks of 88 bytes stock, 0 with the fix |

"Harness" means the real program or device model compiled with AddressSanitizer and UBSan and driven by a test harness: qtest for QEMU, an in-process libFuzzer target against `Xvfb` for the GUI programs, libFuzzer with mocked vchan for qrexec and qubesdb. "Live" means the shipped packages on a Qubes OS 4.3.2 system.

## Why none of them is a security issue

| Finding | Reason |
|---|---|
| F1, F2 | The attacker is kernel code in an HVM, and the victim is that HVM's own device model, which serves no other qube. A qube that runs kernel code can always crash itself. QEMU's own security policy says an assert or abort that needs guest kernel privileges is "a self inflicted denial of service" and at most a hardening bug. |
| F3 | A remote qube that wants to keep a client waiting can already do that by never closing the connection. Only the calling process hangs, without using the CPU, and the dead qube's memory is released. |
| F4 | A bug in a test harness. The parser it was meant to fuzz was fuzzed by this audit's own harness without a crash. |
| F5 | Only the sending qube's own `qubes-guid` aborts or loops; no dom0 memory is corrupted and no other qube's windows or clipboard are touched. The [Qubes OS XSA page](https://www.qubes-os.org/security/xsa/) says the project doesn't count mere denial of service as affecting its security. |
| F6 | Everything stays inside one qube: an ordinary program, the agent of the same qube, and 4 bytes of the agent's own stack sent to a daemon that treats every byte of the message as untrusted. |
| F7 | 88 bytes per dialog that a dom0 user answers with "Ignore", whose default answer kills the qube. |

## What was audited

| Component | Versions | Commits |
|---|---|---|
| QEMU of the HVM stubdomain, `qubes-vmm-xen-stubdom-linux` | R4.3.2: `xen-hvm-stubdom-linux` 4.3.4, QEMU 9.0.2 with the `release4.3` patch queue; `main`: 4.4.0, QEMU 11.1.3 with the `main` queue; upstream master v11.2.0-rc4 | `45b6b8687b08`, `33cfacfd50a1`, `20c0565dea` |
| `qubes-core-qrexec` (daemon, agent, data stream, rpc-config parser) | `main` 4.4.2 and `v4.3.15` (Qubes OS 4.3.2 dom0 and templates) | `af105736`, `205db68a` |
| `qubes-core-qubesdb` (dom0 daemon) | `main` (= v4.3.4) and `v4.3.3` (the dom0 version in `current`) | `ec6e8299`, `aeb3c8d8` |
| libxenvchan: Xen `tools/libs/vchan` and `qubes-core-vchan-xen` | Xen 4.19.6 with Qubes patch 0602 (byte-identical to 4.21.2, the version in Fedora 44 qubes); `qubes-core-vchan-xen` 4.2.8 | `9fa87a4d4445` (qubes-vmm-xen), `6a629c8bd911` |
| `qubes-gui-daemon` | `main` and the shipped `qubes-gui-daemon-4.3.20-1.fc41` | `4d8c2519ec70` |
| `qubes-gui-agent-linux` | `main` and `v4.3.21`, each with the [advisory 09][adv09] patch applied | `2ff799ab8542` |

## How

| Campaign | Method | Scale | Kind of evidence |
|---|---|---|---|
| QEMU devices | QEMU's `generic-fuzz` on the device set an HVM can reach, recorded live on a bare-metal Qubes OS 4.3.2 system (KSM off there); 3 builds, 24 jobs; then hand-written qtest reproducers on 8 builds and QEMU's own test suites | 42,474,125 inputs, 23.7 job-hours, 4 hours on 8 shared cores | sanitizer builds without Xen on an Ubuntu build host; [proof][p-qemu] |
| qrexec, qubesdb, vchan | six libFuzzer harnesses with mocked vchan and a hostile-peer model for the ring, two oracles on the policy request and the target command line; then the live runs of F3 | 824,501,569 executions, 459 core-minutes, 9 campaigns | sanitizer builds on the same build host; live runs in a nested Qubes OS 4.3.2 test system; [proof][p-qrexec] |
| GUI daemon and agent | in-process libFuzzer targets of the unmodified programs against `Xvfb` with the shipped `shmoverride.so`, a structured mutator, a window-manager model and three runtime oracles (clipboard, uninitialized output, leaks); then replays against the real `xfwm4` | 12,947,638 executions, about 4 hours on 6 cores, 74,700 corpus inputs | sanitizer builds in a Fedora 41 container on a KVM host; [proof][p-gui] |

The build hosts' KSM status wasn't recorded. The one live environment, the nested test system of F3, had KSM on at its host. No result on this page depends on timing or memory accounting, apart from the loop times of F5 and the out-of-memory counts of the QEMU campaign, which measure each process's own resident set.

## Findings in detail

### F1: QEMU EHCI abort

`ehci_execute()` passes the PID of a guest-supplied transfer descriptor straight to `usb_ep_get()`, which asserts that it is IN or OUT for an endpoint other than 0. SETUP (code 2) and the reserved code 3 end the process. A 23-command qtest reproducer shows it on the shipped 9.0.2, the same with the tracker's fixes, 11.1.3 and upstream master, and a control with an IN token passes everywhere. The fix rejects a bad PID before the call and resets the controller, as QEMU already does for its other guest errors in that function. It is the EHCI counterpart of the OHCI fix `3c3c233677` and the UHCI fix `d0af3cd027` (CVE-2024-8354). QEMU's `usb-hcd-ehci-test` passes 6 of 6 on every build. [Proof][f1].

### F2: QEMU DMA helpers

Two bugs in `system/dma-helpers.c`, reached through IDE bus-master DMA. Since `99868af3d0` (2016), a pass that maps only part of a scatter/gather list drops the aligned bulk instead of the unaligned tail, never unmaps it, and leaves the bounce buffer busy for good, so the guest's transfer never finishes. Since `539343c0a4` (2019), cancelling a request that waits for the bounce buffer never releases it, so `bdrv_aio_cancel()` never returns and a guest reset hangs QEMU with the main loop lock held. Every IDE job of the campaign lost a worker to that hang, which libFuzzer's timeout can't interrupt. Gdb on three of them showed the stack. Six qtest scripts show the stall, the hang, the abort on a bus-master stop, and the same hang without any short entry when another request holds the bounce buffer. Each patch fixes one bug. QEMU's `ide-test` results were unchanged on every build. One case is left open on purpose: stopping the bus master while waiting for another request's bounce buffer still aborts in `ide_cancel_dma_sync()`, and the right behaviour there is an IDE design decision. The [14 December round][u47] re-ran the IDE jobs on builds with these two patches, and they then ran their full budget. [Proof][f2].

### F3: qrexec client never exits

`qrexec_process_io()` buffers output for a slow local reader. When the reader goes away, the buffer stays, and two exit conditions can then never hold once the remote side disappears without an exit code: the client waits for the exit code, and the vchan-closed check waits for the buffer to drain. The fix discards undeliverable data when the local output closes. In the test system, the stock dom0 client was still sleeping in `ppoll` 60 s after `qvm-kill`, and the fixed one exited 9 s after it with status 255. In a qube, the stock `qrexec-client-vm` was still there 87 s and again about 3 minutes after the target was killed, and the fixed one exited after 10 s. Five normal-use checks and a 3 MiB `qvm-copy` gave the same result stock and fixed. [Proof][f3].

### F4: qubesdb fuzz harness

The upstream harness zero-fills the daemon state, so the pending header's type reads as a command that isn't allowed on vchan, and `handle_vchan_data()` returns before the harness feeds it a byte: 11 edges for every input. The fix initializes the pending header the way the daemon does, creates the vchan write queue, and stops on anything but "handled one message". [Proof][f4].

### F5: GUI daemon abort and move loop

The shipped `qubes-guid` asserts that window coordinates stay within the limits it enforces on configure requests. `moveresize_vm_window()` then subtracts `_NET_FRAME_EXTENTS`, 5 and 29 pixels under `xfwm4` 4.18, even for a popup that no longer has a frame, and the X server reports the moved position back into the daemon's record. A popup at the corner of the range lands past the limit, and the next image update aborts. A popup near the top edge bounces between `force_on_screen()` and the move. Advisory 23 found the same stale property as a panel overlap. Its patch reads the extents only for a framed, non-popup window, and with it all 7 abort artifacts and all 15 timeout artifacts of the campaign run clean, as do two hand-made inputs against the real `xfwm4`. The campaign's own patch adds the same guard plus a type check and a cleanup of the stale property, and passes the three hand-made cases and the seed suite. It wasn't run on the 22 artifacts. [Proof][f5].

### F6: GUI agent uninitialized bytes

Two of the nine `XGetWindowAttributes()` calls in `vmside.c` ignore the return value. When the window is already destroyed, the attribute structure keeps its stack contents; `process_xevent_map()` sends them as `override_redirect` and `handle_configure()` logs them. The fix skips the map event when the attributes can't be read (the destroy event follows next) and guards the log line. [Proof][f6].

### F7: GUI daemon window-record leak

`handle_create()` allocates the window record before it reads the message and checks the dimensions. The early return after an ignored verification dialog leaks it. The fix reads and checks first, like every other handler in the file. [Proof][f7].

## Claims that didn't hold up

| Claim | What the logs show |
|---|---|
| F5 is a new finding that "extends" advisory 23 and needs its own patch. | The abort and the loop are new effects, but the replay table shows advisory 23's existing patch clears all 22 artifacts, and the real-`xfwm4` runs used that patch as the "after" build. The campaign's own patch is an alternative, not a requirement. |
| The 12 to 42 ms "patched" times of the F5 timeout artifacts were measured with the campaign's patch. | They were measured with the advisory 23 patch; the campaign's patch was run only on the three hand-made cases and the seed suite. |
| F5 was "verified independent of" the open PR QubesOS/qubes-gui-daemon#193. | No build with that PR was run. The claim is a reading of the source: a window withdrawn by the PR still keeps the property. |
| Three agent artifacts of the GUI campaign are the advisory 09 `TARGETS` read and two are a signed overflow on extreme pointer coordinates. | Only one artifact reproduces on replay, and it is the advisory 09 read. The other four replay clean on every build; the attribution rests on campaign-time reports that weren't kept. |
| The stock `qrexec-client-vm` was "still running about 3 minutes later". | The run logged 87 s; a direct check about 3 minutes after the kill still found it. |
| Two "stock" QEMU binaries of the verification matrix were stock. | They carried the EHCI fix, left in place by the campaign pass; the verification pass found the fix's message string in them, relabelled them and rebuilt true stock binaries before the final matrix. |
| The default-all QEMU job saved 5 harness assertions. | 5 inputs were saved; the job log holds 4 reports. All are the fuzzer's own `pci_enum` assertion after an ACPI hot-unplug, not a QEMU bug. |

## Checked and found clean

### QEMU devices

Every fuzz target other than EHCI and IDE ran its full budget on the R4.3 build with the tracker's fixes and on the `main` build without a crash: the standard VGA with display refreshes, `cirrus-vga`, the PC platform devices, `rtl8139`, `intel-hda`, `nec-usb-xhci` with emulated USB devices, `lsi53c895a` with a read-only disk, and every default device at once. The 72 out-of-memory reports of the shipped 9.0.2 VGA job are the surface leak of advisory 38, absent on the other two builds. The 9 LSI timeouts are slow SCRIPTS memory moves bounded by `LSI_MAX_INSN`. The 5 saved default-all inputs (4 logged assertions) are the fuzzer's own device list. The IDE emulation got only 3.6 to 23 minutes per build before the F2 hang stopped each job, and its other reports were the known bugs of advisory 46 (the NULL address space of tracker patch `0018`, also hit on 11.1.3, which that patch doesn't target), the division by zero fixed by upstream `6c712a86f6`, and aborts fixed by tracker patches `0011` and `0018`. [Campaign proof][p-qemu].

The campaign reviewed code the fuzzer can't run: the guest-facing handlers of `xen-platform` (the debug log port bounds its buffer; the unplug handlers remove only IDE disks after draining them, unparent SCSI and network devices except passthrough ones, and are idempotent; the reentrant unplug from LSI SCRIPTS is advisory 30's QSTUB-02), the Qubes GUI surface allocation (the page count is computed in `int`, and the largest surface `vbe_fixup_regs()` allows, 16000 by 12000 by 4 bytes, stays below `INT_MAX`), and upstream `b1cf266c82` (stdvga blanking with a shared surface), which can't apply because Qubes patch 0004 never shares the surface. The verification pass spot-checked four claims of this review and corrected one line range. The rest stands as the campaign pass wrote it.

The campaign also listed the upstream QEMU fixes after 9.0.2 and after 11.1.3 that touch the device set and carry a stable, fixes or CVE tag ([lists][fixlists]) and matched them against the tracker's patch sets: the EHCI, VGA, USB core, IDE, rtl8139, net core, usb-host, scsi-disk, xHCI, Cirrus and intel-hda fixes are covered by advisories 30, 38 and 46 or their patches. The remaining ones are functional only (`i8257` register semantics, floppy READ ID, PS/2 resend, the xHCI slot-context write), need a configuration Qubes doesn't create (`usb-uas`, `usb-mtp`, a CD medium over 4 TiB), or don't apply (the shared-surface blanking). `main` is one stable release behind v11.1.4, none of whose device fixes has a Qubes trigger beyond those. This matching wasn't re-checked by the verification pass.

### qrexec, qubesdb and libvchan

No campaign saved an artifact. The guards that held, with their coverage from corpus replays: the qrexec daemon's per-type length checks, request-id allow-list and name sanitizing for protocol versions 2, 3 and 4 (`handle_message_from_agent()` 114 of 116 lines, `sanitize_message_from_agent()` 57 of 57); the two oracles that never failed: no input added or changed a field of the request the daemon sends to the policy daemon, and no service name changed the source domain or user that the target sees; the data stream's chunk-length cap, exit-code handling, unknown-type handling and file-descriptor lifetime on both sides (`qrexec_process_io()` 231 of 238 lines; F3 was the one failure); the agent's length checks on dom0 messages; the rpc-config parser's NUL, missing-`=`, duplicate-key and type checks (`qubes_toml_config_parse()` 131 of 138); the dom0 qubesdb daemon's command allow-list, path and data checks, partial-message handling and watch queues, with the database invariants checked after every step, on both shipped versions; and libxenvchan's index clamping, offset masking and ring-order checks under a peer that rewrites the shared page on every read. Two observations without a finding: the 4.3.3 qubesdb daemon's zero-length `memcpy` from NULL on the local client path, unreachable from a qube and already guarded on `main`, and a write-position step in `libxenvchan_write()` that only a failed local notify could cause. [Campaign proof][p-qrexec].

### GUI daemon and agent

In 11,053,858 daemon executions, the clipboard oracles never fired: the daemon never sent clipboard data to the qube without a dom0 paste key and never changed the dom0 clipboard files without a dom0 copy key, including under floods of clipboard messages, timestamp games and the policy-deny variant. The message framing and length checks, the shared-memory window paths with the shipped `shmoverride.so`'s mapping checks, the window title, class, cursor, hint and flag handling and tray docking produced no sanitizer report. The only leftover allocation was F7. In 1,893,780 agent executions with the advisory 09 patch applied, every daemon-to-agent handler, the PNG clipboard conversion, UTF-8 validation and cursor hashing ran without a report and without a leak. The one reproducible agent artifact is the advisory 09 bug on the unpatched trees. [Campaign proof][p-gui].

## Not covered

- No reproducer ran inside a live HVM, and the GUI runs used `Xvfb` and a harness in place of a dom0 display and a vchan. Only F3 ran on a live system, over real qrexec connections.
- QEMU: Xen isn't part of the fuzz builds; `xen-platform` and PCI passthrough were fuzzed only in the 14 December round. The IDE emulation got minutes, not hours, in this round.
- qrexec: the Python policy daemon beyond its request parser, the agent's local trigger socket, the fork server, socket-service setup and the Windows code paths.
- GUI: the Windows and Wayland agents and the daemon's optional qrexec clipboard path. The daemon ran as the fuzzing user, not setuid root.
- Independent verification: no second pass re-ran the seven reproducers. Readers can rerun them from the published files (the qtest scripts, the verification scripts with their hex-dumped inputs, the dom0 reproducer and the patches). The published harness scripts can restart the campaigns, but their corpora, the GUI worker logs and the binary artifacts aren't published, and the qube-side logs of F3 are transcriptions.

[f1]: ../../proofs/qemu-project__qemu__ehci-invalid-qtd-pid-abort/README.md
[f2]: ../../proofs/qemu-project__qemu__dma-helpers-partial-map-hang/README.md
[f3]: ../../proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md
[f4]: ../../proofs/QubesOS__qubes-core-qubesdb__fuzz-harness-reaches-parser/README.md
[f5]: ../../proofs/QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop/README.md
[f6]: ../../proofs/QubesOS__qubes-gui-agent-linux__unchecked-xgetwindowattributes/README.md
[f7]: ../../proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/README.md
[p-qemu]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/README.md
[p-qrexec]: ../../proofs/QubesOS__qubes-core-qrexec__parser-fuzzing-2026-12-13/README.md
[p-gui]: ../../proofs/QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/README.md
[fixlists]: ../../proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/upstream-fix-lists/
[u47]: exp-u47-2026-12-14.md
[adv23]: ../../advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md
[adv09]: ../../advisories/02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md

Models used: QEMU campaign, device-set recording and triage by a pass whose model the lane files don't record apart from triage entries labelled Gemini 4 Carbon and Gemini 4 Neon (after a first attempt by Gemini 4 Carbon declined), QEMU verification by Claude Opus 5.5 (the test matrix, the reproducers, the DMA patches and the reports), the qrexec, qubesdb and vchan harnesses, campaigns, findings, fixes and live runs by Claude Opus 5.5, the GUI harness and campaign by Claude Fable 5.2, GUI replay inspection by Gemini 4 Neon, GUI coverage, patch files, verification and reports by Gemini 4 Carbon, text by Claude Fable 5.1 (this page and the ten proof pages, checked against the raw logs by the same).

Written with AI assistance.
