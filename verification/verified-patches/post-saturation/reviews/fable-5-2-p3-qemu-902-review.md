> **Published copy.** Copied on 7 December 2026 from the lab run directory `verify-fable-p3/review.md` (SHA-256 `d9a7968cebdfb26f593f8374f24eddac5edf8848368f99253b1ecca73e3218d3`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Independent review of the 18 QEMU 9.0.2 stubdomain patches (`p3-qemu-902`)

Reviewer: anthropic/claude-fable-5-2

- Role: `Fable-QA-P3-QEMU` (defensive device-emulation QA; code correctness and Qubes boundary placement)
- Date: 6 December 2026 (UTC)
- Reviewed: `/srv/qubes-lab/tracker/patches/verified/post-saturation/p3-qemu-902/0001..0018*.patch` (`sha256sum -c SHA256SUMS.txt`: 18 of 18 OK)
- Verdict: **14 PASS, 4 NEEDS-CHANGE** (`0007`, `0013`, `0017`, `0018`). One patch (`0007`) adds a new way for a guest to stop its own device model. No patch adds a memory-safety problem that I could find.
- Evidence: the real `qemu-system-i386` built from the published series, driven through `qtest` with shims. No live Xen stubdomain or dom0 test.

## 1. Summary in plain words

These 18 patches are meant to make the QEMU device model that runs inside each HVM qube's own stubdomain more robust against a misbehaving or compromised guest. I rebuilt the whole stack from the upstream tarball with my own tools, compared every backport with the upstream commits it names, and ran the earlier reviewers' tests, QEMU's own tests for the affected devices, and 48 scenarios of my own against sanitizer builds and a production-like build.

- **`0007` (EHCI) makes things worse in one respect and should not ship as it is.** It is an accurate backport, but with it a guest can make QEMU exit through the USB controller that every Qubes HVM has: point the controller's schedule at an address that is not RAM and enable it. Before `0007` the same register writes do nothing visible. Both earlier reviews passed this patch. Upstream `master` has the same problem by reading. A 16-line follow-up fixes it; leaving the EHCI part of `0007` out is the cautious alternative.
- **`0018` (IDE, original work) does everything it says and breaks nothing I tested, but it is not complete.** With a CD at the slave position of an IDE channel, which is where Qubes puts the CD of an HVM that boots its own kernel, a guest can still make QEMU abort by resetting the channel while a long CD read is in flight. This crash exists before the series as well; `0018` stops one step short of closing it. A small follow-up closes it.
- **`0013` (HDA audio) backports a commit that upstream QEMU reverted** about five weeks later and replaced with a simpler fix. The published code is memory-safe and does stop the leak, but it is not what any maintained QEMU branch carries. It should follow upstream's final form.
- **`0017` (Xen I/O requests) contains one hunk that can never trigger on 9.0.2** because the upstream commit it depends on is missing. The rest of the patch is a faithful backport.
- **Fourteen patches are correct as published.** The backports match upstream line for line or differ only in small ways that section 6 lists. Where a test exists, the defect shows on my build of the unpatched tree and is gone on my build of the patched tree; the remaining changes were built and read, and section 6 says which.
- **Some published wording needs correcting** (section 11): the lane report calls an upstream TRIM fix "not applicable" although the hang it fixes is present; the advisory lists `0005` under a device that cannot reach it; the 25-test matrix contains one timing-dependent test; and the advisory still says that no Fable review exists.
- **Placement is correct.** Everything here, including the four findings, stays inside the misbehaving qube's own stubdomain. Published Qubes security bulletins consistently treat a QEMU bug as the first step of a longer chain, not as a break of Qubes isolation, and the Qubes XSA tracker does not count denial of service. `02-outside-threat-model-worth-fixing` is the right folder.

Nothing in this review was run in a real Xen stubdomain or in dom0. All dynamic results come from the real `qemu-system-i386` binary driven through QEMU's `qtest` interface, with small shims standing in for Xen grant pages and vchan. That is a model of the Qubes environment, not a live test.

## 2. Verdict for each patch

| Patch | Subject | Kind | Verdict | Main reason |
|---|---|---|---|---|
| `0001` | VGA `panning_buf` size | Backport of `95687639e647` | **PASS** | Same change as upstream. Heap overflow in `vga_draw_line4` on my unpatched build, clean after. |
| `0002` | VGA text mode after a graphics mode | Backport of `418396be8013` | **PASS** | Same change as upstream. Write past the surface in `vga_draw_glyph9` before, clean after. |
| `0003` | VGA surface size check | Backport of `35164929cfa3` | **PASS** | Same lines as upstream. No trigger in Qubes; the patch text says so. |
| `0004` | Qubes GUI surface refused | Original + `7e078153c7a8` | **PASS** (notes) | `assert(data != NULL)` before, QEMU keeps running after. No leak report with the lab's GUI-agent patch. Three small notes in section 8. |
| `0005` | USB control transfer length | Backport of 2 commits | **PASS** | Faithful. Assertion in `usb_packet_copy` before, clean after. Reachable through xHCI only (section 10.2). |
| `0006` | xHCI checks | Backport of 4 commits | **PASS** | Faithful; keeps the stack's RAM-only DMA attribute on purpose. |
| `0007` | EHCI DMA errors, USB host interface number | Backport of 3 commits | **NEEDS-CHANGE** | Accurate backport, but it turns an unreadable schedule address into a QEMU abort on a controller every HVM has (section 4.1). No abort before the patch. |
| `0008` | `usb-uas` tags and streams | Backport of 2 commits + original | **PASS** | Correct, and better than upstream for the task-management path. Two other aborts in the same device remain (section 5.2); the device is not created in Qubes. |
| `0009` | `lsi53c895a` request lifetime | Backport of 5 commits | **PASS** | Code identical to upstream apart from one pair of braces. |
| `0010` | `scsi-disk` WRITE SAME, MODE SELECT | Backport of 4 commits | **PASS** | Faithful; only a machine not built here (m68k `q800`) is left out. |
| `0011` | IDE/ATAPI fixes | Backport of 5 commits | **PASS** | Faithful. Upstream's `9b899ddb2706` is itself incomplete; that gap is discussed under `0018`. |
| `0012` | Cirrus VGA shifts | Backport of 2 commits | **PASS** | Code identical to upstream (comments left out). |
| `0013` | HDA timer leak, audio checks | Backport of 4 commits + original | **NEEDS-CHANGE** (one file) | Carries `6d6e23361fc7`, which upstream reverted in `e125d9835b` and replaced with `626b39006d` (section 4.3). |
| `0014` | ISA DMA, RTC, PCI | Backport of 4 commits | **PASS** | Faithful. |
| `0015` | Short network frames, `net/eth.c` | Backport of 9 commits | **PASS** | Faithful. Takes part of an upstream series; see the note in section 6. |
| `0016` | Test companion for `0015` | Backport of 1 commit (tests only) | **PASS** | Identical to upstream; both filter tests pass on my build. |
| `0017` | Xen I/O requests, map cache, `physmem` | Backport of 5 commits | **NEEDS-CHANGE** (minor) | The `596ccccdbfa1` hunk has no effect without `337265dbf2`, which the series does not carry (section 4.4). Everything else is faithful. |
| `0018` | IDE: stale bus-master callback | Original | **NEEDS-CHANGE** (one addition) | All claims confirmed, no regression found, but a reset with the CD at the slave position still aborts QEMU (section 4.2). Add a follow-up before calling the IDE reset path hardened. |

## 3. What was checked, and what kind of evidence each check is

The kinds of evidence below are different observations and are kept apart in this review. A passing `qtest` run on a sanitizer build is not a live Xen test, and a statement "by reading" is not a test at all. Traces are copied from the logs; hexadecimal addresses and unrelated stack frames are left out. In table cells the opening backtick of an assertion message is written as a single quote.

| Kind of evidence | What I did | Result |
|---|---|---|
| File integrity | `sha256sum -c SHA256SUMS.txt` in the published directory | 18 of 18 OK |
| Re-assembly from scratch | Upstream `qemu-9.0.2.tar.xz`, then the 21 Qubes `v4.3.4` patches, the 8 earlier verified patches, then the 18 patches with `git am --whitespace=error` in my own repository | Final tree `3c9186156d7a9970d77e9ff5c9f635fe555c1f51`, equal to the published value; `git diff --check` clean |
| Attribution | Looked up all 54 `Upstream:` trailers (53 in the 17 patches the Opus review counted, plus `0016`) in my own clone of upstream QEMU (`master` = `1774f2209b91`, 4 December 2026) | All 54 exist on `master`, none is in `v9.0.0`..`v9.0.4`; authors, subjects and the four CVE numbers match (`logs/03-attribution.tsv`) |
| Backport fidelity | Applied each named upstream commit to the tree just before the patch and compared the result with the published patch (`logs/fidelity/`) | Every difference read and explained in section 6 |
| Source reading | Qubes libxl patches, Qubes `xen.xml` and block-device templates, stubdomain `init`, Xen 4.19.6 `emulate.c`, upstream QEMU history (`logs/source-evidence/`) | Used for reachability and for the findings |
| Sanitizer builds | My own `--enable-sanitizers --enable-werror` builds at `-j2`: the tree without the 18 patches, the series cut after `0006`, the tree before `0018`, the published tree, and trees with follow-ups | All `rc=0`, about 3.6 to 3.9 minutes, peak 442 MiB; the only diagnostic is a linker note about the lab's Xen library versions |
| Production-like build | Published tree with the Qubes `Makefile.stubdom` feature list, `--enable-werror`, no sanitizers | `rc=0`; used to confirm that the aborts are not sanitizer artefacts and that memory use is flat |
| `qtest` runs (model of the stubdomain) | Earlier lanes' suites, QEMU's own tests and my own 48 scenarios, against my binaries | Table below |
| Control for the leak check | The same harness with a shim that leaks 4242 bytes on purpose | Reported (`Direct leak of 4242 byte(s)`, exit status 79); silent with the normal shim. So "no leak report" below is a real observation |

Results of the dynamic runs (pass / total). "No patches" is the tree without any of the 18 patches. "After `0006`" is the series cut after its sixth patch, so it is the "before" state for `0007` to `0018`. "Recommended" is the published tree plus the four follow-ups this review recommends (section 11).

| Suite | No patches | After `0006` | Published | Published, production-like build | Recommended |
|---|---|---|---|---|---|
| My EHCI scenarios (`t_ehci.py`, 9) | not run | 9 / 9 | **4 / 9** | 4 / 9 | 9 / 9 |
| My IDE scenarios (`t_ide.py`, 26) | 12 / 21 | 15 / 26 | **21 / 26** | 21 / 26 | 24 / 26 |
| The passing IDE scenarios again, LeakSanitizer enabled for all | not run | 15 / 15 | **21 / 21**, 0 leak reports | not applicable | 24 / 24, 0 leak reports |
| My `usb-uas` scenarios (`t_uas.py`, 5) | not run | 2 / 5 | **3 / 5** | 3 / 5 | 5 / 5 |
| My HDA scenarios (`t_hda.py`, 4) | not run | 2 / 4 | **4 / 4** | 4 / 4 | 4 / 4 |
| My VGA and GUI-surface scenarios (`t_vga.py`, 4) | 1 / 4 | 4 / 4 | **4 / 4** | 4 / 4 | 4 / 4 |
| Gemini lane matrix (`run_full_qa_matrix.py`, 25 tests) | 5 / 25 | 12 / 25 | **25 / 25** (see note) | 25 / 25 | 25 / 25 |
| Opus IDE regression (`ide_regress.py`, 17 scenarios) | not run | 16 / 17 | **17 / 17** | 17 / 17 | 17 / 17 |
| QEMU's own tests: 17 programs, 174 cases (list below) | not run | 174 / 174 | **174 / 174**, 0 sanitizer reports | not built | 174 / 174, 0 sanitizer reports |

How to read this table:

- **The EHCI row is the one that goes the wrong way.** Nine of nine before `0007`, four of nine on the published tree: section 4.1.
- **Pre-fix observations.** The failures in the first two columns of the other rows are the pre-fix sanitizer reports and assertions for the patches (listed in section 6), plus the residual problems of sections 4.2, 5.1 and 5.2, which exist before the series.
- **Published tree, IDE.** The five failing scenarios are two separate residual problems: `s15`, `s22` and `s25` hit the reset assertion (section 4.2); `s19` and `s21` hit a hang in multi-range TRIM (section 5.1). With the recommended follow-ups the reset assertion is gone; the TRIM hang needs an upstream fix that was not backported.
- **Published tree, `usb-uas`.** `u4` and `u5` are section 5.2.
- **One matrix test depends on timing.** `qa_11_ide_hd_bmdma` reads the bus-master status right after starting a write and does not wait for the write to finish. When the write is not finished it reports `WRITEDMA bmdma status=0x1` and counts as a failure. Run 100 times on each build, interleaved, it passed 96 times on the published build, 93 on the production-like build, and 98 and 87 on two follow-up builds; every failure was this same message (`logs/tests/prior/carbon-qa_11_ide_hd_bmdma-repeat-interleaved.txt`). So "25 of 25" means 24 deterministic tests plus one that usually passes. In the full runs, the published build gave 25 of 25 five times, the run without patches lost this test (it is one of that column's 20 failures), and two of ten runs on follow-up builds gave 24 of 25. My own write-and-read-back scenario (`s05`), which waits, passes on every build. The test should wait for the transfer before it is used as a gate.
- **QEMU's own tests.** `display-vga-test` (6 cases), `usb-hcd-ehci-test` (6), `usb-hcd-uhci-test` (3), `usb-hcd-xhci-test` (3), `intel-hda-test` (3), `rtc-test` (15), `rtl8139-test` (2), `fuzz-lsi53c895a-test` (3), `fuzz-sb16-test` (3), `i440fx-test` (4), `fdc-test` (15), `hd-geo-test` (10), `ide-test` (13), `test-filter-mirror` (1), `test-filter-redirector` (2), `qos-test` (85, including e1000e, igb and vmxnet3) and `cdrom-test` (ran no cases in this build). The test programs were built once from the published tree and run against each binary. The advisory lists "the other upstream suites were not re-run on this exact series" as a limit; this covers the device-related part of that gap. None of these tests exercises the error path of section 4.1.
- **Other builds.** The tree before `0018` was run with the 21 IDE scenarios that existed at the time (13 of 21). Two more follow-up builds were run with the suites that existed then: the published tree plus only follow-up A (IDE 24 of 26), and the published tree with follow-up B plus the HDA and `usb-uas` follow-ups (IDE 24 of 26, `usb-uas` 5 of 5). The builds without patches and before `0018` were deleted to free disk space; their logs are kept.
- **Opus's VGA script** (`vga_regress.py`) passes 9 of 10 on the published tree. The tenth, `B2b_stock_grant_exhaustion_no_0004`, is a control that expects the old assertion to fire on a tree without `0004`; on the published tree it reports `assert(data != NULL) fired=False`, which is the intended effect of `0004`.
- **Opus's `usb-uas` script** (`uas_regress.py`) was written before the published `0008` rejected the reserved tag 0, so its tag-0 step now gets no answer; the script has already queued a status buffer for that answer, and that buffer then blocks the script's later steps. My scenario `u1` makes the same checks without that step order and passes: valid tags are answered, invalid ones are dropped, and nothing stays queued.

Not done: no test in a real Xen stubdomain or in dom0, no Windows guest, no real audio backend, no real USB device, and no fuzzing re-run.

## 4. Findings that need a change

### 4.1 `0007` (EHCI): the new DMA error check lets a guest abort QEMU through the USB controller that every HVM has

**What breaks.** With `0007` applied, a guest that points the EHCI controller's schedule at a guest-physical address that is not RAM, and then enables the schedule, makes QEMU exit. For a Qubes user this means that a compromised or faulty HVM guest kernel can stop its own device model, and with it the qube, with a few register writes. Without `0007` the same writes have no visible effect. It is a crash only (an assertion); no memory is corrupted.

**Why this is the most important item in this review.** Qubes' `xen.xml` gives every HVM a USB tablet (`<input type="tablet" bus="usb"/>`, inside the HVM block without a condition), and Qubes' libxl patch `1006` turns that into `-device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0`. The boot-time unplug that removes emulated disks and network cards does not cover USB controllers. The other aborts in this review need an optional device or an attached CD; this one needs neither. And the series adds it: the tree just before `0007` does not have it.

**Observed** (`qtest`, `-device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0`). "Before `0007`" is the series cut after `0006`; no later patch touches `hw/usb/hcd-ehci.c`.

| Scenario | What the guest does | Before `0007` | Published | Published, production-like build | Recommended (with the follow-up) |
|---|---|---|---|---|---|
| `e1` | Control transfer on the asynchronous schedule (`GET_DESCRIPTOR`) | works | works | works | works |
| `e2` | Interrupt transfer on the periodic schedule; a pointer event is injected with QMP | report `000040002000` arrives | same | same | same |
| `e3` | Asynchronous list address outside RAM, schedule enabled | keeps running | **abort** | **abort** (`SIGABRT`) | keeps running; Host System Error set, controller halted |
| `e8` | Asynchronous list address inside the controller's own registers (a device, not RAM) | keeps running | **abort** | **abort** | keeps running; Host System Error, halted |
| `e4` | Valid list head; a queue head points to a transfer descriptor outside RAM | keeps running | **abort** | **abort** | keeps running; Host System Error, halted |
| `e6` | Periodic frame list entry points to a queue head outside RAM | keeps running | **abort** | **abort** | keeps running; Host System Error, halted |
| `e7` | As `e3`, then a controller reset and the transfer of `e1` | works | **abort** | **abort** | works |
| `e5` | Periodic frame list itself outside RAM | keeps running | keeps running; Host System Error, halted | same | same |
| `e9` | Periodic frame list entry points to an isochronous descriptor outside RAM | keeps running | keeps running (the controller resets itself) | same | same |

`e1` and `e2` show that the normal path, including the pointer device that every HVM uses, works with `0007`. The aborts on the published tree:

```
e3: ehci: Bad asynchronous state 1004. Resetting to active
    ERROR:../src-final/hw/usb/hcd-ehci.c:2194:ehci_advance_async_state: code should not be reached
        #7 in ehci_advance_async_state ../src-final/hw/usb/hcd-ehci.c:2194
        #8 in ehci_work_bh ../src-final/hw/usb/hcd-ehci.c:2343
e4: ehci: Bad asynchronous state 1010. Resetting to active        (same location)
e6: ehci: Bad periodic state 1006. Resetting to active
    ERROR:../src-final/hw/usb/hcd-ehci.c:2244:ehci_advance_periodic_state: code should not be reached
```

**Cause.** `0007` makes `get_dwords()` report a failed read of guest memory (upstream `2b2a0e4f465a`): it raises Host System Error, clears the Run bit and returns an error. Three callers, `ehci_state_waitlisthead()`, `ehci_state_fetchqh()` and `ehci_state_fetchqtd()`, then return without taking the schedule state machine out of its intermediate state (1004, 1006 and 1010 in the messages above). The next run of `ehci_work_bh()` calls `ehci_advance_async_state()` or `ehci_advance_periodic_state()`, which accept only the two idle states and call `g_assert_not_reached()` for any other. Before `0007`, `get_dwords()` could not fail for a PCI controller. An unreadable descriptor was read as zeroes and the walk ended normally.

**The backport itself is accurate.** The three upstream commits are reproduced correctly (section 6). Upstream `master` has the same three callers and the same two assertions, so by reading it has the same problem (`logs/source-evidence/05-ehci-master.txt`; I did not build or run `master`). The upstream commits are only in release candidates so far (first tag `v11.2.0-rc0`). The published patch adds one thing of its own, the RAM-only attribute (`.memory = 1`) on descriptor reads, which makes addresses that belong to a device fail as well (`e8`). Addresses that are not mapped at all fail with or without it (`e3`).

**Reachability in Qubes.** By reading, not tested live: the guest needs kernel-level access to the controller's registers, which every HVM guest kernel has, and any guest-physical address that is not RAM, for example one in the PCI hole. I did not run this in a Xen stubdomain. A well-behaved guest driver never does this, so normal use is not affected.

**Why earlier checks did not see it.** Both earlier reviews gave `0007` a pass on fidelity, and QEMU's own `usb-hcd-ehci-test` passes (6 of 6 on my build). The lane's EHCI fuzzer reported no crash in 424,918 iterations, but it keeps the list and descriptor addresses inside RAM and varies only the data buffer pointers (`p3-qemu/fuzz/stateful_qtest_fuzz.py`, function `fuzz_ehci`), so it cannot reach a failing descriptor read.

**Fix.** Two options:

- **Add `logs/proposed/0004-hw-usb-hcd-ehci-keep-the-schedule-state-machine-vali.patch`** (16 added lines, built and tested here). When `ehci_advance_state()` ends in an intermediate state, it puts the state machine back to the active idle state; the next pass sees that the schedule is disabled, releases its queues and goes inactive. The guest then sees what the hardware specification describes: Host System Error and a halted controller, and a controller reset makes it usable again (`e7`). All nine scenarios pass with it and no other result changes.
- **Or leave the EHCI hunks out of `0007`** and keep only its one-line `host-libusb.c` change. This returns EHCI to the behaviour in the "Before `0007`" column (I did not build that variant separately; no other patch of the series touches `hw/usb/hcd-ehci.c`). For a stable series this is the more cautious choice until upstream has dealt with the problem; no test showed a defect that the EHCI hunks fix.

Either way, the upstream problem should be reported to QEMU through its normal channel.

### 4.2 `0018` (IDE): a channel reset can still abort QEMU when the CD is the slave drive

**What breaks.** This one is not a regression: it exists before the series. If an IDE channel has a CD drive at the slave position, a guest can start a bus-master (DMA) read of more than 64 CD sectors (128 KiB) from that CD and then reset the channel (software reset, `SRST`). QEMU then fails an assertion and exits. For a Qubes user this means the qube's device model dies and the qube stops. It is a crash only; no memory is corrupted.

**Why this layout matters.** For an HVM that boots its own kernel (for example a Windows qube, or any HVM started from an installer ISO), Qubes attaches a CD or ISO as `xvdd` (`qubes-core-admin` `templates/libvirt/devices/block.xml` lines 6-8, `qubes/ext/block.py` lines 491-494). `xvdd` is the slave of the second IDE channel; the master of that channel is the disk `xvdc`. A Linux guest unplugs the emulated disks during boot, which leaves the CD as a slave with no disk at the master position. I tested both layouts. HVMs that use a dom0-provided kernel, such as a default `sys-net` or `sys-usb`, have their kernel-modules disk at `xvdd` and get no emulated CD, so they are not exposed to this.

**Observed on the published tree** (`qtest`, my sanitizer build; the same on the production-like build, where QEMU dies with `SIGABRT`):

```
qemu-system-i386: ../src-final/hw/ide/core.c:765: ide_cancel_dma_sync: Assertion `s->bus->dma->aiocb == NULL' failed.
    #7 in ide_cancel_dma_sync ../src-final/hw/ide/core.c:765
    #8 in ide_perform_srst ../src-final/hw/ide/core.c:2378
    #9 in ide_bus_perform_srst ../src-final/hw/ide/core.c:2396
    #10 in aio_bh_call ../src-final/util/async.c:171
```

Follow-up A and follow-up B in the table are the two fixes described below. "After `0006`" is the series cut before its first IDE patch.

| Scenario | Layout | How the read is kept in flight | After `0006` | Before `0018` | Published | Published + A | Published + B |
|---|---|---|---|---|---|---|---|
| `s15` | disk master, CD slave | I/O throttle on the CD | assert | assert | **assert** | pass | pass |
| `s22` | no disk at the master position, CD slave | I/O throttle on the CD | NULL dereference (fixed by `0011`) | not run | **assert** | pass | pass |
| `s25` | disk master, CD slave | nothing: Start and reset sent back to back | assert | not run | **assert** (6 of 6 runs on the sanitizer build, 6 of 6 on the production-like build) | pass | pass |
| `s16` (control) | as `s15`, read of one chunk | I/O throttle | assert (fixed by `0011`) | pass | pass | pass | pass |
| `s26` (control) | CD master, disk slave, multi-chunk read | I/O throttle | pass | not run | pass | pass | pass |
| `s23` (control) | as `s15`, ATAPI `DEVICE RESET` instead of `SRST` | I/O throttle | pass | not run | pass | pass | pass |
| `s24` (control) | as `s15`, guest clears the Start bit | I/O throttle | pass | not run | pass | pass | pass |

`s25` shows that the throttle is only a test aid: without it, starting the transfer and resetting the channel in direct succession is enough.

**Cause.** `ide_bus_perform_srst()` resets the master first. For the master, `ide_cancel_dma_sync()` cancels ("orphans") only the master's own buffered requests and then waits for the requests of both drives to finish. While it waits, the current chunk of the slave's read completes. The slave has not been halted yet, so the `DRQ` check that `0018` added to `ide_atapi_cmd_read_dma_cb()` lets the callback submit the next chunk. A request submitted during that wait is queued until the wait is over, so the function returns with a request still pending and the assertion fails. When the drive being reset owns the request (`DEVICE RESET`, clearing Start, or a CD at the master position), its requests are orphaned first and nothing goes wrong, which is why the controls pass.

**Where it comes from.** The assertion is reachable before the series and, by reading, on upstream `master` (`1774f2209b91`): `ide_bus_perform_srst()` and `ide_atapi_cmd_read_dma_cb()` are textually identical to the tree before `0018`, `ide_perform_srst()` differs only in an argument of `ide_reset()`, and `ide_cancel_dma_sync()` only in a comment (`logs/source-evidence/01-function-identity.txt`). I did not build or run upstream `master`. So `0018` does not cause this. It is listed against `0018` because that patch's text says the new `DRQ` check lets the reset path finish "without launching a new read request on a halted or idle drive", and for the slave during a channel reset that does not hold yet.

**Fix.** Either of these closes it. Both were built with `--enable-werror` and run through the IDE scenarios, the lane matrix, Opus's IDE regression and QEMU's `ide-test`; follow-up A is also part of the recommended tree, which went through every suite of section 3:

- **Follow-up A (recommended):** `logs/proposed/alternative/0001-hw-ide-orphan-the-buffered-requests-of-both-drives-w.patch` (14 added lines, 6 removed). `ide_cancel_dma_sync()` orphans the buffered requests of both drives, in the same way that `9b899ddb2706` (part of `0011`) made it wait for both drives. It does not depend on `0018`, so it is also the natural form for an upstream report. The slave's read is cancelled and nothing is copied to the guest, which is what already happens when the CD is the master (`s26`). One visible consequence: a one-chunk read on the slave that the published tree lets finish during the reset (`s16`: data delivered) is now cancelled as well (data not delivered). Both are valid outcomes of a reset.
- **Follow-up B:** `logs/proposed/0001-hw-ide-halt-both-drives-before-a-software-reset-canc.patch`. `ide_bus_perform_srst()` halts both drives before it cancels DMA, so the `DRQ` check of `0018` ends the slave's transfer. One chunk still reaches guest memory before the command is aborted.

I recommend adding follow-up A to the series (as `0019`, or folded into `0018`) and sending it upstream together with the stale-callback fix.

### 4.3 `0013` (HDA audio): the series carries a commit that upstream reverted

**Facts** (from my clone of upstream QEMU):

| Upstream commit | What it is | First release |
|---|---|---|
| `f27206ceedbe` | "hw/audio/hda: free timer on exit" | `v9.2.0-rc0` |
| `6d6e23361fc7` | "hw/audio/hda: fix memory leak on audio setup" (adds `hda_close_stream()`, closes and reopens the audio voice on every `SET_STREAM_FORMAT`) | `v9.2.0-rc0` |
| `e125d9835b` | Revert of the commit above: "causes SPICE audio to break ... it is possible to fix the leak in a less heavy-handed way" (GitLab issue 2639) | `v9.2.0-rc1` |
| `626b39006d` | Replacement with the same title: create the timer once in `hda_audio_init()`, only `timer_del()` it in `hda_audio_setup()` | `v9.2.0-rc1` |

Among final releases, `hda_close_stream()` exists only in `v9.1.1` (it is also in the release candidate `v9.2.0-rc0`). It is absent from `v8.2.10`, `v9.0.4`, `v9.1.2`, `v9.1.3`, `v9.2.0`, `v10.0.0`, `v11.1.3` and `master`. Patch `0013` lists `6d6e23361fc7` as its upstream source and reproduces the `v9.1.1` state. Its text says "Backport four upstream QEMU audio fixes" and does not mention the revert.

**What this means.** The published code is memory-safe and it does stop the leak: on my unpatched build LeakSanitizer reports `432 byte(s) leaked in 9 allocation(s)` from `timer_new_ns` in `hda_audio_setup`, on the published build it reports nothing. The concern is behaviour, not safety: upstream withdrew this exact change because reopening the audio voice on every format change broke guest audio with one backend. Qubes uses PulseAudio inside the stubdomain. My builds have no audio backend, so I could not test real audio, and I have no evidence that Qubes audio breaks. A stable series should still follow what upstream kept.

**Change requested.** Replace the `hw/audio/hda-codec.c` part of `0013` with upstream's final form and name `e125d9835b` and `626b39006d` in the text. `logs/proposed/0002-hw-audio-hda-follow-upstream-626b39006d-instead-of-t.patch` does this: after it, `hda-codec.c` differs from the tree before `0013` by exactly `f27206ceedbe` plus `626b39006d`. It builds with `--enable-werror`; the lane's leak test, QEMU's `intel-hda-test` and my four HDA scenarios pass on it with no leak report. The other parts of `0013` (NULL voice check, SB16 load checks, the CORB and buffer-list DMA result checks) are fine and should stay.

### 4.4 `0017` (Xen I/O requests): one hunk has no effect, and one claim is wider than the code

**Dead hunk.** `0017` takes `596ccccdbfa1`, which makes `qemu_ram_block_from_host()` return `NULL` when `xen_ram_addr_from_mapcache()` returns `RAM_ADDR_INVALID`. Upstream that works because an earlier commit, `337265dbf2` ("xen: let xen_ram_addr_from_mapcache() return -1 in case of not found entry", first in `v9.1.0-rc0`), changed that function. The series does not carry `337265dbf2`. In the published tree the function still ends in `abort()` when the pointer is unknown, and returns `0` when the entry is not in the cache:

```
    if (!found) {
        ...
        abort();
        return 0;
    }
    ...
    if (!entry) {
        trace_xen_ram_addr_from_mapcache_not_in_cache(ptr);
        raddr = 0;
```

So the new check can never be true on 9.0.2. It is harmless, but the patch text presents it as a fix. Either drop the hunk and its line in the text, or say plainly that it has no effect until `337265dbf2` is also taken. I did not evaluate a backport of `337265dbf2`.

**Wording of the repeat-count check.** The check itself (`bc1237db3472`) is a faithful backport and safe: Xen 4.19.6 limits a repeated I/O request to 4096 repetitions before it reaches QEMU (`xen/arch/x86/hvm/emulate.c` lines 848 and 940), and every caller that passes a repeat count has gone through one of those two places, so no legitimate request is rejected. For the same reason a guest cannot send a larger count through Xen. By reading, the page that carries the request is not part of the guest's memory map either: Xen allocates it for the device model (`ioreq_server_alloc_mfn()`), and QEMU maps it as a resource (`hw/xen/xen-hvm-common.c` lines 676-677). The upstream commit describes the check as protection against "a corrupted one". The published advisory's sentence "a huge repeat count could spin a vCPU" should say that this is hardening and not guest-reachable with Xen 4.19.

**Rest of the patch.** The cap on buffered requests per pass (`410b4d560dfa`), the map-cache search fix (`a4b20f737cda`; adapted only for the older variable names) and the `physmem` pointer fix (`2dbaf58bbe78`) match upstream. None of these paths can run without Xen, so they were built and read, not executed. The advisory already says this.

## 5. Remaining problems outside the 18 patches (not blockers for the series)

These are defects the series neither introduces nor claims to fix. They are listed because they sit next to code the series changes and because two published statements about them should be corrected.

### 5.1 IDE: a multi-range TRIM in flight during a reset hangs QEMU

**What breaks.** A guest sends a TRIM command (`DATA SET MANAGEMENT`, DMA) with more than one range to an emulated IDE disk and then resets the channel, or clears the bus-master Start bit, while the first discard is still in flight. QEMU's main loop then waits forever. The qube's device model stops answering; nothing else is affected.

**Observed** on every tree I built (without the 18 patches, after `0006`, before `0018`, published, all follow-up trees, production-like build): scenarios `s19` (reset) and `s21` (Start cleared) stop answering; the single-range control `s20` passes. Stack of the blocked main thread on the published tree, captured by sending `SIGABRT` to the hung process:

```
    #5 in aio_poll ../src-final/util/aio-posix.c:670
    #6 in bdrv_do_drained_begin ../src-final/block/io.c:378
    #8 in blk_drain ../src-final/block/block-backend.c:2069
    #9 in ide_cancel_dma_sync ../src-final/hw/ide/core.c:762
    #10 in ide_perform_srst ../src-final/hw/ide/core.c:2378
    #11 in ide_bus_perform_srst ../src-final/hw/ide/core.c:2396
```

The test sends the Start write and the reset in one `qtest` write, so the reset is handled before the first discard completes. How easily a real guest hits that window with a real disk backend was not measured.

**Upstream.** This is the deadlock that upstream fixed in `095c08a7ba68` ("ide: Minimal fix for deadlock between TRIM and drain", `v11.1.0-rc0`, marked for stable; the bug dates from `7e5cdb345f77` in `v7.0.0`). The lane report lists `095c08a7ba68` under "Audited and confirmed N/A to Qubes R4.3 QEMU 9.0.2" with the remark that it needs a newer block-layer function. That label is not accurate: the fix does not apply as it is, but the bug is present. Please reword it to "not backported; the defect is present in 9.0.2". Qubes `main` (QEMU 11.1.3) already has the fix.

### 5.2 `usb-uas`: two more guest-triggerable aborts in packet tracking

`usb-uas` is compiled into the stubdomain QEMU but Qubes never creates it, so this has no effect on a Qubes system today. It is relevant to `0008` because that patch's third item says that rejecting a stream ID on a HighSpeed device means cancelling a packet "cannot hit the unreachable assert() in usb_uas_cancel_io()". That is true for the route `0008` closes. Two other routes remain. `0008` does not cause them: the five functions involved are byte-for-byte the same in the tree before the series, in the published tree and on upstream `master` (`logs/source-evidence/01-function-identity.txt`). On the tree cut after `0006`, which has none of the `usb-uas` changes, `u4` and `u5` abort with the same two assertions (`dev-uas.c:694` and `core.c:573` there).

| Scenario | Steps (HighSpeed `usb-uas` on xHCI, one `scsi-hd` with a slow backend) | After `0006` and published tree | With follow-up |
|---|---|---|---|
| `u2` (control) | WRITE of one block; a 1024-byte Data-OUT packet for the 512-byte data phase | pass: packet ends as a short packet when the write finishes | pass |
| `u3` (control) | as `u2`, then Stop Endpoint while the packet is pending | pass: packet ends as "stopped" | pass |
| `u4` | as `u2`, then `ABORT TASK` for that command, then Stop Endpoint | **abort** | pass |
| `u5` | READ of two chunks; Stop Endpoint cancels the pending Data-IN packet; the next Data-IN packet for the same command | **abort** | pass |

```
u4: qemu-system-i386: ../src-final/hw/usb/dev-uas.c:709: usb_uas_cancel_io: Assertion `!"canceled usb packet not found"' failed.
        #7 in usb_uas_cancel_io ../src-final/hw/usb/dev-uas.c:709
        #8 in xhci_ep_nuke_one_xfer ../src-final/hw/usb/hcd-xhci.c:1245
        #10 in xhci_stop_ep ../src-final/hw/usb/hcd-xhci.c:1364
u5: qemu-system-i386: ../src-final/hw/usb/core.c:573: usb_packet_check_state: Assertion `!"usb packet state check failed"' failed.
        #8 in usb_packet_complete ../src-final/hw/usb/core.c:500
        #9 in usb_uas_copy_data ../src-final/hw/usb/dev-uas.c:526
        #10 in usb_uas_handle_data ../src-final/hw/usb/dev-uas.c:943
```

Cause of `u4`: when the SCSI layer cancels a request, `usb_uas_scsi_free_request()` frees it while a pending data packet is still attached, so nothing tracks that packet any more. Cause of `u5`: `usb_uas_cancel_io()` detaches the packet but leaves `req->data_async` set, so the next packet, which is handled synchronously, is completed as if it were asynchronous. `logs/proposed/0003-hw-usb-dev-uas-keep-track-of-data-packets-when-a-req.patch` (10 added lines) fixes both; with it all five `usb-uas` scenarios and the 25-test matrix pass. Suggested use: include it in the upstream report about the `usb_uas_task()` problem; it is optional for the Qubes series.

## 6. Notes for each patch: backport accuracy, bounds checks, resource handling

"Before" is what the matching test shows on my build of a tree without the patch: the tree without the 18 patches for the lane's tests, and the series cut after `0006` for my EHCI and HDA scenarios and for QEMU's own tests. "After" is the published tree, where all of these tests pass with no sanitizer report, except for `0007`. Where no test exists, the patch was checked by building it and reading it, and the table says so.

| Patch | Compared with the upstream commits it names | Before the patch, on my builds |
|---|---|---|
| `0001` | Same lines as `95687639e647`: `panning_buf` is resized on every `vga_draw_graphic()` call. | `AddressSanitizer: heap-buffer-overflow`, `WRITE of size 4`, in `vga_draw_line4` (`vga-helpers.h:203`) |
| `0002` | Same as `418396be8013`: separate text-mode size cache plus a comparison with the real surface size. | `AddressSanitizer: SEGV` in `vga_draw_glyph9` (`vga-helpers.h:80`), a write past the end of the page-exact surface |
| `0003` | Same lines as `35164929cfa3`. | The control test passes before and after; no Qubes trigger exists, as the patch text states. |
| `0004` | The `dpy_gfx_update()` part equals `7e078153c7a8`; the rest is original (section 8). | `ui/console.c:524: qemu_create_displaysurface_from: Assertion 'data != NULL' failed.` |
| `0005` | Same as `68809288c7e5` and `a525551d86ae`. | `hw/usb/core.c:612: usb_packet_copy: Assertion 'p->actual_length + bytes <= iov->size' failed.` |
| `0006` | Four commits. One intended difference: the device-context read keeps the stack's `.memory = 1` attribute (RAM only) where upstream uses the default. | Scatter-list error: the same `usb_packet_copy` assertion. MSI vector: `hw/pci/msi.c:360: msi_notify: Assertion 'vector < nr_vectors' failed.` The other two commits have no test of their own (read only). QEMU's `usb-hcd-xhci-test` (3 cases) passes after. |
| `0007` | Three commits. Intended differences: `.memory = 1` on EHCI descriptor access; the old `if (!ehci->as)` guards are kept; failures are tested with `< 0` because 9.0.2 does not have `cdc3840afd` (which made `get_dwords()` return `bool`). That adaptation is correct. The backport is accurate; its effect is the problem (section 4.1). | Nothing to fix was observed: on the tree before `0007` all nine EHCI scenarios pass. After it, five of them abort QEMU. |
| `0008` | `b7520c9a5912` and `15700a66ecb5` applied cleanly, plus three original changes (section 9). | Command path and task path: `AddressSanitizer: heap-buffer-overflow`, `READ of size 8`, in `usb_uas_queue_status` (`dev-uas.c:388`). Short status buffer: the `usb_packet_copy` assertion. Stream on HighSpeed: `dev-uas.c:694: usb_uas_cancel_io: Assertion`. Tag 0: later response never delivered. |
| `0009` | All five commits apply cleanly to the tree before the patch; the result differs from the published patch by one pair of braces. | `AddressSanitizer: heap-use-after-free`, `READ of size 8`, in `lsi_do_msgout` (`lsi53c895a.c:1083`) |
| `0010` | Four commits. Left out: the `hw/m68k/q800.c` compatibility lines (that machine is not built). The two property definitions that did not apply mechanically are present. | `AddressSanitizer: heap-buffer-overflow`, `READ of size 65024`, in `scsi_disk_emulate_write_same` (`scsi-disk.c:1908`) |
| `0011` | Five commits. Left out: a debug `printf` format in `hw/ide/macio.c` (not built for x86), the additions to `tests/qtest/ahci-test.c`, and one comment. | Empty drive: `runtime error: member access within null pointer of type 'struct BlockBackend'` (`block-backend.c:762`). High LBA: `hw/ide/atapi.c:326: ide_atapi_cmd_read_pio: Assertion '0 <= lba && lba < (s->nb_sectors >> 2)' failed.` The other three commits have no test (read only). |
| `0012` | Both commits apply cleanly; only the explanatory comments are left out. | `hw/display/cirrus_vga_rop2.h:216:23: runtime error: shift exponent -3 is negative` |
| `0013` | Section 4.3. The `intel-hda.c` DMA result checks are original and correct: a failed read stops the CORB or drops the buffer list, and `intel_hda_xfer()` already handles a missing list. | Lane test: `LeakSanitizer: 432 byte(s) leaked in 9 allocation(s)`. My `h3`/`h4`: a leaked timer from `hda_audio_setup` (`hda-codec.c:490`). My `h2` (CORB address outside RAM): before, the controller executes a zero verb and writes a response; after, it stops the CORB and sets the memory-error bit, and works again once the guest repairs the address. |
| `0014` | Four commits, same code. Left out: two comments. In the config-read path the debug message drops a `val` argument that does not exist there (upstream's line only compiles because the debug macro is normally empty). | No test shows a defect that the patch fixes. QEMU's own `rtc-test` (15 cases), `i440fx-test` (4) and `fdc-test` (15) pass before and after. The ISA DMA change was only read. |
| `0015` | Nine commits; the padding commit `f448e6d9cf0a` needed hand adaptation of three hunks, which I compared with upstream. | No test shows a defect that the patch fixes. QEMU's own tests pass before and after: the two filter tests (with `0016`), `rtl8139-test`, and the e1000e, igb and vmxnet3 cases of `qos-test`. |
| `0016` | Identical to `f996ee991c`, minus a test file that 9.0.2 does not have. Tests only; nothing in the shipped binary changes. | Not re-checked here that the two tests fail without it (the Opus review did). |
| `0017` | Section 4.4. | No test possible without Xen (build and reading only). |
| `0018` | Original; sections 4.2 and 7. | `hw/ide/core.c:659:26: runtime error: division by zero` in `ide_set_sector`, called from `ide_dma_cb` |

Further notes:

- **Uninitialised-memory wording (`0013`, `0014`).** QEMU 9.0.2 is built with `-ftrivial-auto-var-init=zero` (visible in the configure output of both of my builds), so local variables that the old code left unset are zero, not stack contents. The added initialisations are still right; the text should not describe the old behaviour as a leak of stack data in this build.
- **`0014`, ISA DMA.** The verify-mode change only matters for a device that uses ISA DMA (floppy, SB16, CS4231A). None of these is created in a default Qubes HVM.
- **`0015`, scope.** A default Qubes HVM gets an `rtl8139` card (the Qubes network template names no model and libxl falls back to `rtl8139`). The `net/eth.c` parsers hardened by eight of the nine commits are only used by `net_rx_pkt.c`, `net_tx_pkt.c` (e1000e, igb, vmxnet3) and COLO, so that part is unreachable in a default qube. Upstream's series has 14 commits; the six left out (`7149c66149`, `5251fee208`, `bd649f019f`, `d95e10195a`, `fda35a236c`, `e4236a7e87`) harden `net_rx_pkt.c`, `net_tx_pkt.c` and one helper in `eth.h`. Each commit stands alone, so taking eight is safe; taking all 14 would be more consistent.
- **`0016`, metadata.** It keeps Peter Maydell as author and has no `Co-authored-by: sisyphus-dev-ai` trailer, unlike the other 17. For an unmodified upstream test patch that is defensible; it is only noted because the workspace convention asks for the trailer.
- **Leak checks.** LeakSanitizer was enabled for all passing IDE scenarios (second pass), the VGA, EHCI and HDA scenarios and the lane's HDA test. It reported nothing on the published tree. A control with a deliberate leak shows that the check works (section 3).

## 7. Patch `0018` in detail (original IDE work)

### 7.1 What it claims, and what I saw

| Claim in the patch | Check | Result |
|---|---|---|
| A DMA command armed on one drive but never started survives a reset and later runs against the other drive | `s01` (the lane's case), `s17` (TRIM variant) on the tree before `0018` | Confirmed: `runtime error: division by zero` in `ide_set_sector` |
| Same root cause, other outcomes | `s02`: armed on a slave disk, reset, the callback then runs against the empty master position. `s03`: armed on a CD master, `DEVICE RESET`, then Start with the slave disk selected. `s11`: armed, system reset, then Start | Before: `s02` NULL `BlockBackend` in `ide_sect_range_ok` called from `ide_dma_cb`; `s03` the stale callback changes the other drive's sector-count register (`0x48` becomes `0x4b`); `s11` an unrequested DMA transfer into guest memory. After: all three pass |
| The armed callback is dropped on `SRST`, `DEVICE RESET` and bus or system reset | `s01`, `s03`, `s11`, `s18` on the published tree | Pass; no transfer happens after the reset |
| The bus-master status is left alone | `s09`, `s10` | Pass: the Active bit stays set where the specification expects it |
| The request's scatter-gather list is released when a reset interrupts a transfer | `s12`, `s13`, `s14`, `s16`, `s23`, `s24`, `s26`, and a second pass of all 21 passing scenarios with LeakSanitizer enabled | No leak report in any of the 21 logs. QEMU ended with status 0 after `SIGTERM`, so the leak check at exit did run |

`s02` is a new variant that needs no CD drive: a disk at the slave position and nothing at the master position. Qubes does not create that layout by default; the scenario only shows that the same root cause had a second outcome, and that it is closed as well.

### 7.2 Guest driver compatibility (SFF-8038i bus-master programming)

The specification's normal order is: program the descriptor table, issue the command, set Start. Setting Start first is also legal, because the controller simply waits for the drive. The first draft of this patch broke the second order; the published one must not. The orders below behave the same on my builds without `0018` and on the published build:

| Scenario | Order of operations | Result on both builds |
|---|---|---|
| `s05` | ATA: command, then Start (write, then read back) | `st=0x50 bm=0x04`, data correct |
| `s04` | ATA: Start, then command | `st=0x50 bm=0x04` |
| `s06` | ATAPI: PACKET, command packet, then Start | `st=0x50 bm=0x04` |
| `s08` | ATAPI: PACKET, Start, then command packet | `st=0x50 bm=0x04` |
| `s07` | ATAPI: Start, then PACKET and command packet | `st=0x50 bm=0x04` |
| `s09` | Descriptor table longer than the transfer; second command without touching Start | Active stays set (`bm=0x05`), second transfer completes |
| `s10` | Start set, `SRST`, then a DMA command without touching Start | Active survives the reset (`bm=0x05`), transfer completes |

In addition, Opus's 17 IDE scenarios and QEMU's own `ide-test` (13 cases) pass on the published build. The reason these orders keep working is visible in the code: `bmdma_cancel_unstarted()` clears the callback only when no request is in flight and the Active bit is clear, and it never writes the command or status registers. If the guest set Start first, Active is already set and nothing is dropped.

Limit: these are register sequences sent through `qtest`. No real guest driver (Linux libata, a BSD, Windows) was run against the published build.

### 7.3 State-machine invariants

| Invariant | Before `0018` | After `0018` |
|---|---|---|
| An armed callback always belongs to a drive that is waiting for DMA | Broken by `SRST`, `DEVICE RESET`, bus reset and system reset when the command was never started | Holds: dropped on those four events. If it were ever called for the wrong drive, the entry checks (`blk`, drive kind, `dma_cmd`) reject it. By reading the code, I looked for other ways to clear `DRQ` on the armed drive or to select the other drive (another command, drive select, data-port access, disk unplug) and found none that bypasses these events: while `DRQ` is set, command-block writes are ignored and only `DEVICE RESET` is accepted |
| The Active status bit follows Start and the stay-active rule | Holds | Unchanged |
| Once a request has prepared a scatter-gather list, every way out of the callback releases it | Holds | Holds; the new `DRQ` checks sit after `dma_buf_commit()` |
| After `ide_cancel_dma_sync()` no request is pending on the channel | Broken for a multi-chunk ATAPI read owned by the slave (section 4.2) and for multi-range TRIM (section 5.1) | Still broken in those two cases; follow-up A restores it for the first |

The entry checks and the `DRQ` check in the ATA callback are defence in depth: with the callback dropped at reset time I found no sequence that reaches them. The guarded division in `ide_set_sector()` and the `ide_dma_error()` in place of `abort()` are in the same category. That is fine; the text should not present them as fixes for separate reachable bugs.

## 8. Patch `0004` in detail (Qubes GUI surface refusal)

**What it does.** When the Qubes GUI agent cannot provide a display surface (size above the agent's limit, or no grant pages left), QEMU used to stop at `assert(data != NULL)`. With `0004` it keeps the old surface, skips drawing, and tries again at the next refresh.

**Checks on my builds.**

| Scenario | Unpatched build | Published build |
|---|---|---|
| `c1`: guest sets 1024x6145 at 8 bpp (the lab GUI agent refuses heights above 6144) | `Assertion 'data != NULL' failed` | QEMU keeps running; 167 refusals logged in 5.0 s (about 33 per second); they stop as soon as the guest returns to 1024x768 |
| `c2`: 4096x1100 at 8 bpp with a shim that refuses more than 4096 grant pages | same assertion | QEMU keeps running; about 33 failed allocations per second |
| `c3`: after a refusal, blank the screen, switch to text mode, then to 800x600 | same assertion | all three work |
| `c4`: 40 valid mode changes | pass | pass, no leak report |

Memory during the retries is flat on the production-like build: 37316 kB one second into the retries and 37316 kB after five seconds (`c1`); 35612 kB and 35612 kB (`c2`) (`logs/tests/vga/run-prodlike.txt`; the absolute numbers differ a little from run to run, the two readings were equal in every run). The one-off step before that is the guest's mode switch clearing video memory. On the sanitizer build the resident size keeps creeping up during the retries; that is AddressSanitizer keeping freed blocks in quarantine, and LeakSanitizer reports nothing at exit.

A detail for anyone who replays this: a mode of that height only becomes active if its frame fits into the 16 MB of video memory, so the trigger needs a low colour depth (the lane's 8x6145 at 8 bpp, or 1024x6145 at 8 bpp). With 32 bpp the mode is never enabled and nothing happens.

**Notes (none of them blocks the patch).**

1. *Retry and log on every refresh.* A refused mode is retried about 33 times per second (once per 30 ms display refresh) and each attempt prints one line. By reading Qubes' Xen patch `1004` (`XENCONSOLED_TRACE=all`), the stubdomain console is written to a log file in dom0; I did not measure this live. A qube can already write to its own console log at will, so this is not a new channel, and the advisory already mentions the rate. Retrying only when the requested size changes, or logging once, would be kinder.
2. *Dependence on the lab GUI-agent patch.* With the lab's agent patch (`s2-qemu-stubdom/01`), a failed allocation frees the grant-reference array and clears the pointer, so `0004` leaks nothing (measured above). The stock agent `397b35c` returns `NULL` without freeing that array; `0004` on top of the stock agent would leak it on every retry. The published README does state that the stack includes the agent patch. Freeing `surface->xen_refs` in QEMU's `!data` path would make `0004` correct with either agent.
3. *Unchecked callers that remain.* `qemu_create_placeholder_surface()` still uses the result without a check; standard VGA reaches it only at start-up with 640x480. The `share_surface` branch of `vga_draw_graphic()` also passes an unchecked result on, but the Qubes tree forces `share_surface = false` (`hw/display/vga.c` line 1630), so that branch cannot run in this build. If `pixman_image_create_bits()` failed after the grant pages were shared, the pages would stay shared; I found no way to make that call fail for a size the agent accepts.

The patch text is accurate about when the assertion is reachable (lab agent: by size; stock agent: only when allocation fails).

## 9. Patch `0008` in detail (`usb-uas`, device not created in Qubes)

- **Upstream part.** `b7520c9a5912` and `15700a66ecb5` apply cleanly and are unchanged.
- **Task-management path (original).** On upstream `master`, `usb_uas_task()` still sends an out-of-range tag to `usb_uas_queue_response()`, which ends in `assert(st->stream <= UAS_MAX_STREAMS)` (by reading `master`; before `b7520c9a5912` it was an out-of-bounds read, which my unpatched build shows as `heap-buffer-overflow ... READ of size 8` in `usb_uas_queue_status`). The published patch logs the bad tag and returns. That is the better behaviour.
- **Tag 0 at SuperSpeed (original).** Tag 0 is reserved, and Linux's `uas` driver numbers its tags from 1 (`drivers/usb/storage/uas.c`: `cmdinfo->uas_tag = idx + 1`). The patch rejects tag 0 in both paths. The two new assertions (`st->stream >= 1`) cannot be reached from the guest: every status is created from a tag that has passed the entry check (`usb_uas_queue_response`, `usb_uas_queue_fake_sense`, and the sense, read-ready and write-ready messages of an accepted command).
- **Stream ID at HighSpeed (original).** A packet with a stream ID is now refused on the status and data pipes of a device that does not use streams. Before, it was stored where `usb_uas_cancel_io()` does not look, and cancelling it aborted QEMU (`dev-uas.c:694` on my unpatched build).
- **My scenario `u1` on the published build:** `ABORT TASK` and `LOGICAL UNIT RESET` with tags 2, 3 and 16 are answered `TMF_COMPLETE`, an unsupported function is answered `TMF_NOT_SUPPORTED`, task-management tags 0, 17, 0x1000, 0xffff and command tags 0, 17, 0xffff are dropped, the following valid requests (tags 5 and 7) are answered, and nothing is left in the queue.

What `0008` does not cover is in section 5.2.

## 10. Stubdomain boundary placement and `qubes-secpack` precedents

### 10.1 Where this code runs

For every HVM qube, Qubes starts QEMU inside a separate small domain, `<qube>-dm`, not in dom0. The stubdomain's start script runs it as `qemu -sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` (`qubes-vmm-xen-stubdom-linux` `v4.3.4`, `rootfs/init` line 189). All 18 patches change code that handles input from that one guest: register writes, guest memory read through DMA, and, for two patches, data from that qube's own network backend (`0015`) or from a USB device the user attached to it (`0007`, USB host part). The boundary under discussion is therefore "HVM guest to its own stubdomain QEMU". dom0, the GUI daemon and other qubes are behind further boundaries that this series does not touch.

### 10.2 Which devices a guest can actually reach

From source reading (recorded in `logs/source-evidence/04-qubes-reachability.txt`); I did not repeat the advisory's live `dm-argv` check, because this review had no dom0 access.

| Reachable | Devices | Patches |
|---|---|---|
| In every HVM | Standard VGA with the Qubes GUI console; `piix3-ide` with its disks; `usb-ehci` with `usb-tablet` (Qubes libxl patch `1006`); the Xen I/O request path; RTC and PCI host bridge | `0001`-`0004`, `0007` (EHCI), `0011`, `0014`, `0017`, `0018`, section 4.1 |
| In common configurations | An emulated CD for HVMs that boot their own kernel; `lsi53c895a` with `scsi-hd` for read-only disks (Qubes libxl patch `1008`); `rtl8139` for networked HVMs; `nec-usb-xhci` when the stubdomain has `qrexec-agent` (`rootfs/init` lines 24-25); a passed-through USB device | `0005`, `0006`, `0007` (USB host), `0009`, `0010`, `0015`, section 4.2 |
| Only when the user opts in | `intel-hda` audio; `cirrus-vga` | `0012`, `0013` |
| Never created by Qubes | `usb-uas`; SB16; devices that use ISA DMA; e1000e, igb, vmxnet3 | `0008`, parts of `0013`, `0014`, `0015`, section 5.2 |

A Linux guest that uses the PV drivers unplugs the emulated disks, the SCSI controller and the network card early in boot, as the advisory explains; a guest that controls its own kernel can choose not to.

One correction to the advisory's device table: it lists `0005` under `usb-ehci`. The code that `0005` changes, `do_parameter()`, only runs for packets that carry the setup data in `p->parameter`, and in this tree only `hcd-xhci.c` sets that field (apart from the Xen PV USB backend `xen-usb.c`, which the stubdomain does not instantiate). EHCI uses the classic three-stage control transfer and never reaches it. `0005` therefore belongs with the xHCI devices, which exist only in the "full" stubdomain.

### 10.3 What a guest gains

| Class | Items | Effect |
|---|---|---|
| The guest stops or hangs its own device model | `0004`, `0005`, `0006`, `0011`, `0012`, `0018`, and sections 4.1 (added by `0007`), 4.2, 5.1, 5.2 | The qube loses its emulated devices. Before `0018`, a stale callback could also run against the qube's other drive on the same channel. Nothing outside the qube is involved. |
| The guest makes its own stubdomain use more memory | `0013` (timer leak) | Bounded by the stubdomain's memory. |
| Memory corruption or an out-of-bounds read inside the guest's own stubdomain QEMU | `0001`, `0002`, `0009`, `0010`, and `0008` (device not created) | A possible first step towards running code in the stubdomain. Neither the lanes nor I turned any of these into code execution, and nothing beyond the stubdomain was shown. |
| No benefit demonstrated in a Qubes HVM (hardening) | `0003`, `0007`, `0014`, `0015`, `0016`, `0017` | No defect that these fix was shown by the lanes or by me. `0007` has the side effect described in section 4.1. |

### 10.4 Precedents (files fetched into `logs/secpack/` on 6 December 2026)

- The Qubes XSA tracker states: "For the purpose of this tracker, we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS." The first two classes in the table above are denial of service by a guest against its own qube.
- The tracker lists 529 advisories (up to XSA-543). All 30 whose title names QEMU, `qemu-dm`, the device model or a QEMU-emulated device are marked "Is Qubes affected? No", and none has a bulletin (`logs/secpack/precedents-xsa.txt`). This includes memory-corruption bugs of the same kind as this series: XSA-135 (PCNET heap overflow), XSA-138 (ATAPI heap overflow), XSA-179 (VGA bounds checks), XSA-199 (I/O port array overflow), XSA-208, XSA-209 and XSA-211 (Cirrus VGA), XSA-335 (USB out-of-bounds access). The tracker gives no reason per entry, so this is consistent with the placement rather than proof of it.
- The bulletins themselves say how Qubes sees a QEMU bug (`logs/secpack/precedents-qsb.txt`):
  - QSB-003 (2012): "qemu is not part of TCB in our case."
  - QSB-015 (2015): "The attacker must find and successfully exploit a bug in the associated stubdomain (so, in the qemu process) ... On Qubes OS they are just one stage in a multi-stage attack."
  - QSB-080 (2022): "an adversary would first have to discover and exploit an independent vulnerability in QEMU in order to gain control of an appropriate stubdomain."
  - QSB-105 (2024) and QSB-116 (2026) use the same wording: "an independent vulnerability (in QEMU)".

**Conclusion.** A bug in stubdomain QEMU is, in Qubes' own terms, the "independent vulnerability" that those bulletins presuppose: worth fixing because it is a link in a possible chain, but not by itself a break of Qubes isolation. `advisories/02-outside-threat-model-worth-fixing/`, with the explicit "not a Qubes security bulletin" label, is the correct place for all 18 patches and for the items in sections 4 and 5 of this review. The EHCI abort of section 4.1 is in the same class: a guest stopping its own device model. Nothing here meets the bar for contacting the Qubes security team. The upstream defects (the `usb_uas_task()` path, the stale IDE callback, and the items in sections 4.1, 4.2 and 5.2) belong in QEMU's normal bug channels.

### 10.5 Two remarks on the published wording

- The advisory's paragraph "Architectural significance" ends with "Patching `xen-hvm-stubdom-linux` ... therefore matters urgently". The facts it lists about what a stubdomain can reach agree with the bulletins quoted above, but no test in this series shows anything beyond the stubdomain, so "urgently" claims more than was demonstrated. "Worthwhile hardening of the first boundary" would match the evidence. That paragraph also cites results from other advisories, which I did not review.
- Outside the scope of this review, noticed while checking placement: `advisories/01-in-qubes-threat-model-qsb/00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md` now contains a retraction ("No end-to-end security impact demonstrated"), but its folder and its `CRITICAL` file name still sort it among bulletin-grade issues. By the precedents above it belongs with the other QEMU items.

## 11. Changes requested, in order of importance

1. **EHCI (`0007`).** Either add `logs/proposed/0004-hw-usb-hcd-ehci-keep-the-schedule-state-machine-vali.patch`, or leave the EHCI hunks out of `0007` and keep only its `host-libusb.c` line (section 4.1). Until one of the two is done, the advisory should say that the published series lets a guest stop its own device model through `usb-ehci`, which the tree without `0007` does not. Report the problem to upstream QEMU.
2. **IDE reset (`0018`).** Add follow-up A, `logs/proposed/alternative/0001-hw-ide-orphan-the-buffered-requests-of-both-drives-w.patch`, to the series (as `0019`, or folded into `0018`), and adjust the sentence in `0018` about the reset path. Until then the advisory should say that a channel reset during a long CD read can still stop the device model of an HVM that has an emulated CD.
3. **HDA (`0013`).** Replace the `hda-codec.c` part with upstream's final form (`logs/proposed/0002-...patch`) and name `e125d9835b` and `626b39006d` in the text.
4. **Xen I/O requests (`0017`).** Drop the `596ccccdbfa1` hunk or state that it has no effect without `337265dbf2`. In the advisory, describe the repeat-count check as hardening that a guest cannot reach through Xen 4.19.
5. **Lane report.** Change the entry for `095c08a7ba68` from "N/A" to "not backported; the TRIM hang is present in 9.0.2" (section 5.1), and mention it under the advisory's limits.
6. **Advisory wording.** Replace "No `anthropic/claude-fable-5-2` review" and "no Fable review exists for this lane" with a pointer to this file and its four NEEDS-CHANGE verdicts. Move `0005` from the `usb-ehci` row to the xHCI row of the device table (section 10.2). Say that the 25-test matrix contains one timing-dependent test (section 3). For `0007`, the evidence cell "fuzzing (`ehci` 424,918 iterations, 0 crashes)" should not be read as covering the error path: the lane's EHCI fuzzer keeps the schedule and descriptor addresses inside RAM and varies only the data buffer pointers (`p3-qemu/fuzz/stateful_qtest_fuzz.py`, `fuzz_ehci`). Reconsider "matters urgently" (section 10.5).
7. **Optional.** The `usb-uas` follow-up (`logs/proposed/0003-...patch`) for the upstream report; freeing `surface->xen_refs` in `0004`'s failure path so that it does not depend on the GUI-agent patch; logging a refused resize once instead of 33 times per second; taking the remaining six commits of the upstream network series in `0015`; making the matrix test `qa_11_ide_hd_bmdma` wait for the transfer.

**The recommended combination was built and tested as a whole.** Published tree + the EHCI follow-up + follow-up A + the HDA replacement + the `usb-uas` follow-up (tree `5d70eccae9e5eb89df8630fb71f9cbd52be0a947`; `git am --whitespace=error` and `git diff --check` clean; sanitizer build `rc=0` with `--enable-werror`). Its results are in the "Recommended" column of section 3. Compared scenario by scenario with the published tree over all 48 scenarios (`logs/tests/compare-published-vs-recommended.txt`), it turns ten aborts into passes (`e3`, `e4`, `e6`, `e7`, `e8`, `s15`, `s22`, `s25`, `u4`, `u5`) and changes no other verdict; the only other difference is the cancelled read in `s16` described in section 4.2. These follow-ups are review artefacts. They have had no second review and no live test, and they are not part of the published series.

## 12. How to repeat these checks

Everything below writes only inside `verify-fable-p3/logs/`. The scratch source and build trees were removed after the runs to free disk space; these commands re-create them (about 1.2 GB per sanitizer build, plus 1.3 GB for the source repository). Builds use `-j2`. Four binaries were kept (about 0.6 GB in total) so that the main results can be replayed at once: `logs/work/build-final/`, `build-rec/`, `build-pre0007/` and `build-prodlike/`, each with its `qemu-system-i386`, plus the firmware directory `logs/work/src-final/pc-bios`. With them, the `python3 t_*.py <build>` lines of steps 3 to 6 work without steps 1 and 2; I replayed them once more after the clean-up.

| Kept binary | Tree it was built from | SHA-256 of `qemu-system-i386` |
|---|---|---|
| `build-final` | published series, tree `3c9186156d7a9970d77e9ff5c9f635fe555c1f51` (sanitizers) | `0c967b0f62d59a0ad35c3780f26b64fb3534f9e5d886db45465c805871d522cf` |
| `build-prodlike` | the same tree, Qubes feature list, no sanitizers | `93e82dceb510cee173a4a9d4da432c8fd8ac1d40e60eb3438baa922706121086` |
| `build-pre0007` | series cut after `0006`, tree `3508ac7df76b46f5db51c96ee1aec39b7854e195` (sanitizers) | `76674a80c5e6388a8e64a8a26a314596c7dfa4f88b6a25c41d6f8cc8ca84e32f` |
| `build-rec` | published + four follow-ups, tree `5d70eccae9e5eb89df8630fb71f9cbd52be0a947` (sanitizers). Built from the tree with three follow-ups; the EHCI follow-up was then applied to the build tree and compiled incrementally, and the four changed files were compared with the tagged tree | `d30158fa7577e4cb78ed3e84af3b94e6b5c318976406c9853ff36f488cf9d7e7` |

```bash
D=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3
S=$D/logs/work/scripts

# 1. Integrity and re-assembly (expected: 18 OK, then FINAL_TREE=3c9186156d7a9970d77e9ff5c9f635fe555c1f51)
( cd /srv/qubes-lab/tracker/patches/verified/post-saturation/p3-qemu-902 && sha256sum -c SHA256SUMS.txt )
bash $S/01-assemble.sh

# 2. Sanitizer build of the published tree (about 4 minutes; expected: BUILD_RC=0).
#    Build "final" first: the test harness takes the firmware files from its source tree.
bash $S/02-build.sh p3-0018 final

# 3. Section 4.1, EHCI (expected: e1, e2, e5, e9 PASS; e3, e4, e6, e7, e8 FAIL)
cd $D/logs/work/t
python3 t_ehci.py final
grep -h "code should not be reached" $D/logs/tests/ehci/final/e3_*.log
#   expected: ERROR:../src-final/hw/usb/hcd-ehci.c:2194:ehci_advance_async_state: code should not be reached

# 4. The same scenarios on the tree before 0007 (expected: nine PASS lines)
bash $S/02-build.sh p3-0006 pre0007
python3 t_ehci.py pre0007

# 5. Section 4.2, IDE reset (expected: three FAIL lines with marks=asan,assert)
python3 t_ide.py final s15_srst_inflight_atapi_slave_multichunk \
    s22_srst_inflight_atapi_slave_multichunk_no_master \
    s25_srst_inflight_atapi_slave_multichunk_unthrottled
grep -h Assertion $D/logs/tests/ide/final/s15_*.log
#   expected: ... hw/ide/core.c:765: ide_cancel_dma_sync: Assertion `s->bus->dma->aiocb == NULL' failed.

# 6. Both with the recommended follow-ups (expected: nine PASS lines, then three PASS lines)
BUILD=rec bash $S/15-rebuild-followups.sh
python3 t_ehci.py rec
python3 t_ide.py rec s15_srst_inflight_atapi_slave_multichunk \
    s22_srst_inflight_atapi_slave_multichunk_no_master \
    s25_srst_inflight_atapi_slave_multichunk_unthrottled

# 7. Every suite of mine and of the earlier lanes on one build (final, rec, prodlike, pre0007)
bash $S/13-rerun-all.sh final

# 8. QEMU's own tests for the affected devices on several builds
bash $S/18-upstream-qtests-wide.sh final rec pre0007

# 9. Pre-fix observations for 0001-0006: build the tree without the 18 patches, run the matrix on it
bash $S/02-build.sh s2-qemu-902-base base
cd $D/logs/work/t/prior/carbon && python3 run_full_qa_matrix.py $D/logs/work/build-base/qemu-system-i386 fable-base

# 10. Attribution and fidelity (needs network: blobless clone of upstream QEMU)
bash $S/00-clone-upstream.sh
bash $S/03-attribution.sh > /dev/null && bash $S/04-fidelity.sh
```

Other entry points: `09-build-prodlike.sh` (build without sanitizers, Qubes feature list), `t_vga.py <build>`, `t_uas.py <build>`, `t_hda.py <build>`, `FQ_LSAN_ALL=1 python3 t_ide.py <build> <scenarios>` (leak check for every scenario), `t_lsan_control.py <build>` (shows that the leak check reports a deliberate leak), `t_matrix_repeat.py <binary> <tag> qa_11_ide_hd_bmdma 100` (the timing-dependent matrix test), `16-source-evidence.sh` (the source-reading notes in `logs/source-evidence/`).

## 13. Limits of this review

- **No live Qubes test.** Nothing ran in a Xen stubdomain or in dom0; this review was not allowed to touch dom0. Package freshness of the live lab was therefore not checked here. All dynamic results are `qtest` runs with shims for grant pages and vchan. In particular, the EHCI abort of section 4.1 and the IDE abort of section 4.2 were shown on the real binary under `qtest`, not in a running qube.
- **Shared test dependencies.** My repository, builds, harness and scenarios are my own. Three things are shared with the earlier lanes and are therefore not independent: the shim sources (unmodified copies, compiled by me), the Xen 4.19 library directory from the Opus review, and the earlier lanes' test scripts where I re-ran them.
- **Not executed:** the Xen request and map-cache code of `0017`; the USB host part of `0007`; the ISA DMA change of `0014`; real audio for `0013`; a real USB device; any real guest operating system. No Windows guest was tested. `0014`'s RTC and PCI changes and `0015`'s parsers were only exercised by QEMU's own tests.
- **Upstream `master` was read, not built.** Statements that a defect also exists on `master` rest on identical or equivalent function text (`logs/source-evidence/01-function-identity.txt`, `05-ehci-master.txt`).
- **In-flight tests use test aids.** I/O throttling, a slow `null-co` backend and back-to-back `qtest` commands were used to hold requests in flight. `s25` shows the reset assertion without throttling; for the TRIM hang no such unaided variant was run.
- **The follow-up patches are untested outside this review.** Each was built and run through the suites above. None was reviewed by anyone else.
- **Upstream moves.** Freshness was checked on 6 December 2026, 02:37 UTC: upstream `master` `1774f2209b91`, `stable-9.0` at `v9.0.4`, Qubes `release4.3` at `v4.3.4` (`45b6b86`; the `v4.3.5` tag is a version bump), Qubes `main` at `v4.4.0`.

## 14. Notes about the environment

- `ssh aws` reaches instance `<aws-instance>` (`m8i.4xlarge`, 16 vCPU, 61 GiB RAM), not the `m8i.8xlarge` instance named in the workspace rules. I worked on the host that `ssh aws` gave me and stayed within `-j2`.
- The disk under `/srv` was 94 to 95 percent full during the review. My scratch trees (about 9 GB at the peak) were removed at the end, except the four binaries named in section 12.
- Two idle `qemu-system-i386` processes from another lane's test (`stage-vmm`, PIDs `1350958` and `1351118`, started about 13 hours earlier) were running throughout. They are not mine and I left them alone.
- My first attempt at follow-up A failed to compile under `--enable-werror` (a shadowed loop variable). The log is kept as `logs/build-altb.first-attempt-shadow-error.log`; the exported patch is the corrected one.
- The connection to the lab dropped once for about three minutes; one background run had to be started again. No result was lost.

## 15. Where everything is

| Path below `verify-fable-p3/` | Content |
|---|---|
| `review.md` | This file |
| `logs/proposed/` | Follow-up patches with `SHA256SUMS.txt`: `0004` (EHCI), `alternative/0001` (IDE, follow-up A), `0002` (HDA), `0003` (`usb-uas`), and `0001` (IDE, follow-up B, not recommended) |
| `logs/tests/ehci/`, `ide/`, `uas/`, `hda/`, `vga/`, `lsan-control/` | My scenarios: one log per scenario and build, `run-<build>.txt` summaries; `<build>-lsan/` holds the leak-check pass. Build names: `base` = no patches, `pre0007` = after `0006`, `pre0018`, `final` = published, `prodlike`, `rec` = recommended, `altb` = published + A, `proposed` = published + B + HDA + `usb-uas` |
| `logs/tests/prior/`, `logs/tests/upstream-qtest/` | Earlier lanes' suites and QEMU's own tests on my builds (summaries). The per-test logs of the earlier lanes' suites, including the pre-fix traces quoted in section 6, are in `logs/work/t/prior/carbon/logs/` and `logs/work/t/prior/opus/logs/` |
| `logs/tests/compare-published-vs-recommended.txt` | Scenario-by-scenario comparison of the two trees |
| `logs/fidelity/` | Per patch: the upstream commits, the apply log, and the difference from the published patch |
| `logs/03-attribution.tsv` | The 54 upstream references with author, date, subject and first release |
| `logs/source-evidence/` | Source-reading notes (function identity, EHCI on `master`, HDA history, Xen limits, Qubes templates, freshness) |
| `logs/secpack/` | Qubes bulletins, the XSA tracker data and the two precedent summaries |
| `logs/01-assemble.log`, `logs/02-build-*.log`, `logs/build-*.log` | Assembly and build logs |
| `logs/work/scripts/`, `logs/work/t/` | Scripts, test harness, shims and the mirrored earlier suites |

---

## Round-2 Re-Verification Addendum

Reviewer: anthropic/claude-fable-5-2

- Role: `Fable-QA-P3-QEMU`, second round (read-only verification of the corrected series)
- Date: 6 December 2026 (UTC)
- Verified: the 18 patch files in `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/fix-p3-fable/out/` (`sha256sum -c SHA256SUMS.txt`: 18 of 18 OK; SHA-256 of that `SHA256SUMS.txt`: `4b4819703df4f8b18b715119f5156e3007b7758e4f8f5d88e07e7b4c44cad434`)
- Verdict: **17 of 18 PASS. Do all 18 patches now receive PASS? Not yet.** `0017` passes on its code, but one sentence of its commit message is factually wrong and has to be corrected before the series is published (section R2.5). With that one-sentence correction all 18 are PASS. No code change is requested for any patch. (Round 1, on the published series: 14 PASS, 4 NEEDS-CHANGE.)
- Round-1 findings: all four NEEDS-CHANGE items are resolved in the code.
- Evidence: my own re-assembly and builds of the round-2 series, `qtest` runs with shims, and source reading. No live Xen stubdomain or dom0 test.

Everything above this heading is the round-1 review of the published series. It has not been edited (SHA-256 of `review.md` before this addendum: `276cb1cfff86463734ef58c00780c854b3139fa83c038dca7508cb701346df74`). Section numbers without the prefix "R2." refer to that text. Section R2.6 lists the round-1 statements that this addendum corrects.

### R2.1 Summary in plain words

- **The four changes that round 1 asked for were made, and each does what was asked.**
  - `0007` (EHCI): a guest can no longer stop QEMU by pointing the USB controller's schedule at an address that is not RAM. The controller now reports a Host System Error and halts, and a controller reset makes it usable again. This removes the regression that the published `0007` introduced.
  - `0018` (IDE): resetting an IDE channel during a long read from a CD at the slave position no longer stops QEMU.
  - `0013` (HDA audio): the timer code is now the version that upstream QEMU kept, not the commit that upstream reverted.
  - `0017` (Xen I/O requests): the missing upstream commit `337265dbf2` was added, so the check that could never trigger now can.
- **The other 14 patches are the same patches as before.** Each file is byte-for-byte the published file except for its first line (the commit hash), which differs because the series was exported again.
- **Nothing got worse in any test.** Compared scenario by scenario with the published series, ten aborts became passes and no scenario that passed now fails. The four scenarios that still fail are the two problems outside the series that round 1 described: the TRIM hang (section 5.1) and the two `usb-uas` aborts (section 5.2).
- **One sentence has to be fixed before publication.** The new text of `0017` says that Xen limits repeat counts "in hvmemul_do_pio_addr() / hvmemul_do_mmio_addr()". The limit is real, but Xen applies it in two other functions. A maintainer who checks the sentence against the Xen source will not find what it describes. The code is not affected.
- **The fix lane found something I had missed.** Round 1 named three places in the EHCI code that can leave the schedule state machine in a state that later aborts QEMU. There are four. The round-1 follow-up handles the fourth as well, because it acts after the walk whichever function failed, and a new scenario (`e10`) confirms it.
- **Two limits to keep in mind.** Three of the four changes are the follow-up patches I wrote in round 1, folded in without modification. For those lines this addendum is a re-test of my own code, not an independent review; the fix lane states that it audited them. And as in round 1, nothing here ran in a real Xen stubdomain or in dom0.

### R2.2 Verdict for each patch

"Unchanged" means that the round-2 file is byte-for-byte the published file after its first line, so the round-1 review applies as it stands (`logs/round2/files-vs-published.txt`).

| Patch | Subject | Round 1 | Round-2 file | Round 2 | Basis for the round-2 verdict |
|---|---|---|---|---|---|
| `0001` | VGA `panning_buf` size | PASS | Unchanged | **PASS** | Round-1 review |
| `0002` | VGA text mode after a graphics mode | PASS | Unchanged | **PASS** | Round-1 review |
| `0003` | VGA surface size check | PASS | Unchanged | **PASS** | Round-1 review |
| `0004` | Qubes GUI surface refused | PASS (notes) | Unchanged | **PASS** (notes) | Round-1 review; the three notes of section 8 still apply |
| `0005` | USB control transfer length | PASS | Unchanged | **PASS** | Round-1 review |
| `0006` | xHCI checks | PASS | Unchanged | **PASS** | Round-1 review |
| `0007` | EHCI DMA errors, USB host interface number | NEEDS-CHANGE | Code and text changed | **PASS** | The 16-line recovery from round 1 is folded in. 12 of 12 EHCI scenarios pass (published: 5 of 12), including the fourth caller and two scenarios with a USB packet in flight. Section R2.4.1 |
| `0008` | `usb-uas` tags and streams | PASS | Unchanged | **PASS** | Round-1 review; the two other aborts of section 5.2 remain (device not created in Qubes) |
| `0009` | `lsi53c895a` request lifetime | PASS | Unchanged | **PASS** | Round-1 review |
| `0010` | `scsi-disk` WRITE SAME, MODE SELECT | PASS | Unchanged | **PASS** | Round-1 review |
| `0011` | IDE/ATAPI fixes | PASS | Unchanged | **PASS** | Round-1 review |
| `0012` | Cirrus VGA shifts | PASS | Unchanged | **PASS** | Round-1 review |
| `0013` | HDA timer leak, audio checks | NEEDS-CHANGE (one file) | Code and text changed | **PASS** | `hda-codec.c` now equals upstream `f27206ceedbe` + `626b39006d2f` with no difference. 5 of 5 HDA scenarios pass with no leak report. Section R2.4.2 |
| `0014` | ISA DMA, RTC, PCI | PASS | Unchanged | **PASS** | Round-1 review |
| `0015` | Short network frames, `net/eth.c` | PASS | Unchanged | **PASS** | Round-1 review |
| `0016` | Test companion for `0015` | PASS | Unchanged | **PASS** | Round-1 review |
| `0017` | Xen I/O requests, map cache, `physmem` | NEEDS-CHANGE (minor) | Code and text changed | **Code: PASS. Text: one sentence must be corrected** | `337265dbf2c3` added exactly as upstream; the hunk that had no effect now has one. The commit message names the wrong Xen functions. Built and read only (the code needs Xen). Sections R2.4.3 and R2.5 |
| `0018` | IDE: stale bus-master callback, reset with a slave CD | NEEDS-CHANGE (one addition) | Code and text changed | **PASS** | Follow-up A from round 1 is folded in. `s15`, `s22` and `s25` pass (published: assertion). 24 of 26 IDE scenarios pass; the two failures are the TRIM hang of section 5.1, which the patch does not claim to fix. Section R2.4.4 |

### R2.3 What was checked, and what kind of evidence each check is

As in round 1, the kinds of evidence are kept apart. A passing `qtest` run is a result on the real `qemu-system-i386` binary in a model of the stubdomain; it is not a live Xen test. "By reading" is not a test.

| Kind of evidence | What I did | Result |
|---|---|---|
| File integrity | `sha256sum -c SHA256SUMS.txt` in `fix-p3-fable/out/`, when the files were first applied (`logs/round2/20-round2-assemble.log`) and again just before this addendum was appended (`logs/round2/out-sha256-verified.txt`) | 18 of 18 OK both times; the files carry one timestamp (04:53 UTC) and did not change during the review |
| Which files changed | Byte comparison and `git patch-id --stable` of each file against the published file | 14 files identical after the first line; `0007`, `0013`, `0017`, `0018` changed in diff and in message |
| Re-assembly from scratch | Same base as round 1 (upstream `qemu-9.0.2.tar.xz`, the 21 Qubes `v4.3.4` patches, the 8 earlier verified patches), then the 18 round-2 files with `git am --whitespace=error` in my own repository (`logs/round2/20-round2-assemble.log`) | Final tree `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9`, equal to the fix lane's value; `git diff --check` clean |
| Extent of the change | Difference between the published final tree and the round-2 final tree | Four files, 50 added and 37 removed lines: `hw/usb/hcd-ehci.c`, `hw/audio/hda-codec.c`, `hw/xen/xen-mapcache.c`, `hw/ide/core.c` |
| Comparison with the round-1 follow-ups | Difference between the round-2 final tree and the tree I recommended in round 1 (`5d70eccae9e5...`) | Two files: `hw/usb/dev-uas.c` (the optional `usb-uas` follow-up was not taken) and `hw/xen/xen-mapcache.c` (the `337265dbf2` backport, new in round 2). So the EHCI, HDA and IDE changes are my round-1 follow-ups byte for byte |
| Attribution | All 55 `Upstream:` trailers looked up in my clone of upstream QEMU (`master` = `1774f2209b91`), `logs/round2/03-attribution-r2.tsv` | All 55 exist on `master`, none is in `v9.0.0`..`v9.0.4`. New: `626b39006d2f` (Paolo Bonzini, first in `v9.2.0-rc1`) and `337265dbf2c3` (Juergen Gross, first in `v9.1.0-rc0`); authors match the `Original-author:` lines |
| Backport fidelity | For `0007`, `0013` and `0017`: applied the named upstream commits to the tree before the patch, compared the result with the patch, and compared that difference with the same difference from round 1 (`logs/round2/fidelity/`, `logs/round2/fidelity-vs-round1.txt`) | `0007`: the round-1 difference plus exactly the 16-line recovery block. `0013`: `hda-codec.c` no longer differs from upstream at all; the rest as in round 1. `0017`: the difference is the same file as in round 1 although one more upstream commit is applied, so the added code is exactly that commit |
| Source reading | Xen 4.19.6 `emulate.c`, the upstream history of the HDA revert, the callers of `xen_ram_addr_from_mapcache()`, EHCI on upstream `master` (`logs/round2/source-evidence-r2.txt`) | Used in sections R2.4 and R2.5 |
| Sanitizer build | `--enable-sanitizers --enable-werror`, `-j2`, of the round-2 tree | `rc=0`, 3 min 38 s; the only diagnostic is the same linker note as in round 1 |
| Production-like build | Round-2 tree with the Qubes `Makefile.stubdom` feature list, `--enable-werror`, no sanitizers | `rc=0`, 1 min 53 s |
| `qtest` runs (model of the stubdomain) | My 52 scenarios, the earlier lanes' suites, QEMU's own tests, and the fix lane's two own scripts, against my binaries | Table below |
| Control for the leak check | The harness with a shim that leaks 4242 bytes on purpose, on the round-2 build | Reported (exit status 79); silent with the normal shim |
| Secret scan | Pattern search for keys and tokens in the 18 files | No match |

Results of the dynamic runs (pass / total). "After `0006`" is the series cut after its sixth patch (before `0007`). The EHCI, HDA, `usb-uas` and VGA rows were all run in round 2 with the current scenario files; the other rows of the first two columns are the round-1 runs, whose scripts did not change.

| Suite | After `0006` | Published | Round 2 | Round 2, production-like build |
|---|---|---|---|---|
| My EHCI scenarios (`t_ehci.py`, now 12) | 12 / 12 | 5 / 12 | **12 / 12** | 12 / 12 |
| My IDE scenarios (`t_ide.py`, 26) | 15 / 26 | 21 / 26 | **24 / 26** | 24 / 26 |
| The passing IDE scenarios again, LeakSanitizer enabled for all | 15 / 15 | 21 / 21, 0 leak reports | **24 / 24, 0 leak reports** | not applicable |
| My `usb-uas` scenarios (`t_uas.py`, 5) | 2 / 5 | 3 / 5 | **3 / 5** | 3 / 5 |
| My HDA scenarios (`t_hda.py`, now 5) | 2 / 5 | 5 / 5 | **5 / 5** | 5 / 5 |
| My VGA and GUI-surface scenarios (`t_vga.py`, 4) | 4 / 4 | 4 / 4 | **4 / 4** | 4 / 4 |
| Gemini lane matrix (25 tests) | 12 / 25 | 25 / 25 (see the note in section 3) | **25 / 25** (two runs) | 25 / 25 (two runs) |
| Opus IDE regression (17 scenarios) | 16 / 17 | 17 / 17 | **17 / 17** | 17 / 17 |
| QEMU's own tests: 17 programs, 174 cases | 174 / 174 | 174 / 174 | **174 / 174**, 0 sanitizer reports | not built |
| Fix lane's `test_ehci_sitd.py` | not run | abort | **pass** | not run |
| Fix lane's `test_sg_drain_lsan.py` | not run | not run | **pass**, no leak report | not run |

How to read this table:

- **Published to round 2, all 52 scenarios** (`logs/round2/compare-scenarios.txt`): ten verdicts change from FAIL to PASS (`e3`, `e4`, `e6`, `e7`, `e8`, `e10`, `e11`, `s15`, `s22`, `s25`) and none from PASS to FAIL. Two passing scenarios show a different detail: `s16` (section R2.4.4) and `h5` (section R2.4.2).
- **The four scenarios that fail on round 2** are `s19` and `s21` (TRIM hang, section 5.1) and `u4` and `u5` (`usb-uas`, section 5.2). They fail in the same way on every tree. The series does not claim to fix them.
- **Round 2 against my round-1 recommendation:** the same verdict in every scenario except `u4` and `u5`, because the optional `usb-uas` follow-up was not taken. That is consistent with round 1, which called it optional.
- **Sanitizer build against production-like build:** the same verdict in all 52 scenarios.
- **The suites grew in round 2.** Four scenarios are new: `e10`, `e11`, `e12` (section R2.4.1) and `h5` (section R2.4.2). Round 1 had 48.
- **The fix lane's two scripts** were copied into my scratch with one change each (the build label). They are its own test design; I ran them on my binaries as a cross-check of its results. Its other dynamic results come from copies of my harness, my compiled shims and my scenarios, run on its own build of the same tree. They confirm that a second build behaves the same; they are not a second, independent set of tests.
- **The timing-dependent matrix test** described in section 3 passed in all four matrix runs of round 2. That does not change what section 3 says about it.

### R2.4 The four changed patches

#### R2.4.1 `0007` (EHCI): the regression is gone

**What changed.** Sixteen lines were added at the end of `ehci_advance_state()`. When a walk of the schedule ends in any state other than the two idle states, the state is set back to the active idle state. The next pass then sees that the schedule is no longer enabled, releases its queues and goes inactive. `hw/usb/hcd-ehci.c` in the round-2 tree is byte for byte the file of my round-1 recommended tree. Nothing else in the patch's code changed: measured against a mechanical application of the three upstream commits, the round-2 patch differs from the published patch by exactly this block. The commit message now describes the block and names the four states.

**The fourth caller.** Section 4.1 named three functions that return after a failed descriptor read without leaving their state. The fix lane found a fourth: `ehci_state_fetchsitd()`, which handles split-transaction descriptors on the periodic schedule (state 1008). It is right. I wrote scenario `e10` for it, and I also ran the fix lane's own script for it on my binaries; both give the same result:

```
published series, e10:
    ehci: Bad periodic state 1008. Resetting to active
    ERROR:../src-final/hw/usb/hcd-ehci.c:2244:ehci_advance_periodic_state: code should not be reached
round 2, e10:
    split-transaction descriptor at 0x10000000: QEMU keeps running; USBSTS=0x1014 (Host System Error=True, halted=True), Run bit=0
```

The added block does not look at which function failed, so it needed no change for the fourth caller. By reading, upstream `master` has the same four callers and no such block (`logs/round2/source-evidence-r2.txt`, part 3).

**New scenarios.** The nine EHCI scenarios of round 1 used only the USB tablet, which never leaves a packet pending. `e11` and `e12` put a `usb-storage` device behind the same controller, with a disk backend that answers after two seconds, so that a read is still in flight when the error happens.

| Scenario | What the guest does | Before `0007` | Published (both builds) | Round 2 (both builds) |
|---|---|---|---|---|
| `e10` | Periodic frame list entry points to a split-transaction descriptor outside RAM | keeps running (the controller resets itself) | **abort** | keeps running; Host System Error, halted |
| `e11` | A disk read is in flight on one queue; the next queue head is outside RAM | keeps running (the controller resets itself) | **abort** (`Bad asynchronous state 1006`) | keeps running; Host System Error, halted; after a controller reset a control transfer works |
| `e12` | A disk read is in flight; the guest appends a transfer descriptor outside RAM behind it | keeps running; the schedule stays active | keeps running (the controller resets itself); after a controller reset a control transfer works | same as published |

In `e11` and `e12` the round-2 build shows no AddressSanitizer report and no leak report, although a packet is still pending when the schedule shuts down (`e11`) or when the controller resets itself (`e12`). `e12` exercises upstream's own error path in `ehci_fill_queue()`, which the published series already had; it is listed because it had not been tested, not because it changed.

All twelve scenarios pass on the round-2 sanitizer build and on the production-like build. `e1` and `e2` show that normal operation, including the pointer device every HVM uses, still works. QEMU's own `usb-hcd-ehci-test` passes (6 of 6).

**What rests on reading.** That the pending packet is cancelled when the schedule shuts down (`ehci_queues_rip_all()`). The tests show only what a guest and the sanitizers can see: no crash, no leak report, and a controller that works again after a reset.

**Independence.** I wrote these 16 lines in round 1, so this is not an independent review of them. The fix lane reports that it went through all eleven states of the state machine and both shut-down paths; its finding of the fourth caller shows that it read the code. The lines are original work and are not in upstream QEMU.

#### R2.4.2 `0013` (HDA audio): now upstream's final form

**What changed.** In `hw/audio/hda-codec.c` the published patch reproduced `6d6e23361fc7`, which upstream reverted. The round-2 patch takes upstream's replacement `626b39006d2f` instead: the timer is created once in `hda_audio_init()`, only stopped in `hda_audio_setup()`, and freed in `hda_audio_exit()`. After the patch the file equals the tree before the patch plus `f27206ceedbe` and `626b39006d2f` applied mechanically, with no difference at all. The other three files of the patch are unchanged. The trailer, the author list and the text were updated; the text names the revert `e125d9835b` and says why this form was chosen.

**The reworded `intel-hda.c` paragraph** no longer speaks of uninitialised stack bytes, as section 6 suggested. It now says that a failed read stops the CORB with the memory-error bit, or drops the buffer list. That matches the code and what `h2` (CORB) and `h3` (buffer list) show.

**Observed.** `h1` to `h4` pass as before. New scenario `h5`: the guest changes the stream format six times while the output stream is running, then stops the stream and starts it again.

| Build | LeakSanitizer at exit | Stream moves again after stop and start |
|---|---|---|
| Before the patch (after `0006`) | `336 byte(s) leaked in 7 allocation(s)`, allocated by `timer_new_ns` in `hda_audio_setup` (`hda-codec.c:490`) | yes (link position 26880 after 100 ms) |
| Published | no report | yes (25152) |
| Round 2 | no report | yes (26880, the value of the tree before the patch) |

In all three builds the stream stops advancing once the format has been changed while it is running (in the tree before the patch after one more timer period), and moves again once the guest stops and restarts it. So that behaviour is not new. QEMU's own `intel-hda-test` passes (3 of 3). The lane's leak test is part of the 25-test matrix, which passes.

**Not tested: real audio.** My builds have no audio backend. The reason for upstream's revert (SPICE audio stopped working) can therefore not be reproduced here, and the PulseAudio path that Qubes uses in the stubdomain was not exercised. The case for the round-2 form is that it is the timer handling upstream has shipped since `v9.2.0`: I found the same calls in `v9.2.0`, `v10.0.0`, `v11.1.3` and `master`, and `hda_close_stream()` in none of them (`logs/round2/source-evidence-r2.txt`, part 2).

**A note for whoever checks the revert.** The message of `e125d9835b` names commit `6d03242a7e47`, not `6d6e23361fc7`. `6d03242a7e47` is the `stable-9.1` copy of the same change, released in `v9.1.1`; the bug report (GitLab issue 2639) named that hash. The revert's diff is the exact inverse of `6d6e23361fc7` (identical `git patch-id`), and `6d6e23361fc7` is an ancestor of the revert. So the statement in the patch text is correct (`logs/round2/source-evidence-r2.txt`, part 2).

#### R2.4.3 `0017` (Xen I/O requests): the missing commit was added

**What changed.** Upstream `337265dbf2c3` was added (3 added lines, 7 removed, in `hw/xen/xen-mapcache.c`). In `xen_ram_addr_from_mapcache()`, a pointer that is not found now makes the function release its lock and return `RAM_ADDR_INVALID` instead of calling `abort()`, and a missing cache entry gives `RAM_ADDR_INVALID` instead of 0. The upstream commit applies to the tree before the patch without conflict. The patch's difference from a mechanical application of its upstream commits is the same 50-line file as in round 1, although one more commit is now applied. So the added code is exactly the upstream commit, and nothing else in the patch's code changed.

**Effect, by reading.** This code cannot run without Xen. As in round 1 it was compiled (both builds, warnings as errors) and read, not executed.

- **The hunk that round 1 called dead is now live.** The function has one caller, `qemu_ram_block_from_host()`, and the `596ccccdbfa1` hunk makes that caller return `NULL` for the invalid address.
- **QEMU still stops for an unknown pointer.** In a stubdomain the result is used by `address_space_unmap()`, which asserts that the pointer belongs to a memory region (`system/physmem.c` line 3230 in the round-2 tree). So for a pointer the map cache does not know, QEMU stopped at `abort()` before and stops at this assertion now. On this path the change neither removes a way to stop QEMU nor adds one. The words "instead of aborting" in the commit message are true of the function. They should not be read as "QEMU keeps running".
- **One case changes from a wrong answer to a stop.** For a pointer that is in the list of locked mappings but whose cache entry is gone, the old code returned RAM address 0 and QEMU carried on with a wrong address; now QEMU stops at the same assertion. Stopping is the safer of the two. I found no way for a guest to reach this case in normal operation.
- **Upstream has shipped both commits together since `v9.1.0`.**

**A lead for a live test. This is not a finding and not part of the verdict.** While reading this path I looked at how a pointer can be unknown to the map cache. Under Xen, for every RAM block except the one at offset 0 (normally main guest RAM, `xen.ram`), QEMU maps the whole block once and keeps the pointer (`qemu_ram_ptr_length()` and `qemu_map_ram_ptr()` in `system/physmem.c`). `address_space_map()` then returns that pointer plus an offset, and the later `address_space_unmap()` looks the result up in the map cache, which only knows the exact pointers it handed out itself (`hw/xen/xen-mapcache.c` line 389). By reading, a DMA transfer that a guest aims at such a block at an offset other than zero, for example at video memory, would therefore end in the `abort()` before the series and in the assertion after it. If that is right, it is one more way for a guest to stop its own device model; it is older than this series, and `0017` neither causes nor fixes it. I could not test it: the path needs Xen, and `qtest` does not use the map cache. I did not check upstream `master` for it. It should be confirmed or refuted in a live stubdomain before anyone relies on it or repeats it. The code I read is in `logs/round2/source-evidence-r2.txt`, part 4.

#### R2.4.4 `0018` (IDE): the reset with a slave CD no longer aborts

**What changed.** Follow-up A of section 4.2 was folded in: `ide_cancel_dma_sync()` now orphans the buffered requests of both drives of the channel before it waits for them (14 added lines, 6 removed). `hw/ide/core.c` in the round-2 tree is byte for byte the file of my round-1 recommended tree; the other three files of the patch are unchanged. The commit message was rewritten as two numbered problems and a list of changes. I compared each statement with the code and found them accurate. The sentence that section 4.2 objected to is gone.

**Observed** (sanitizer build and production-like build):

| Scenario | Layout | Published | Round 2 |
|---|---|---|---|
| `s15` | disk master, CD slave; read of several chunks held in flight by an I/O throttle; channel reset | **assert** | pass |
| `s22` | no disk at the master position, CD slave; as `s15` | **assert** | pass |
| `s25` | as `s15` without the throttle: Start and reset sent back to back | **assert** | pass |
| `s16`, `s23`, `s24`, `s26` (controls) | one-chunk read; `DEVICE RESET`; Start cleared; CD as master | pass | pass |

One detail differs, as section 4.2 announced: in `s16` the one-chunk read on the slave is now cancelled by the reset, where the published tree let it finish. Both are valid outcomes of a reset.

The second pass with LeakSanitizer enabled for all 24 passing IDE scenarios gave no report. Opus's IDE regression passes (17 of 17), QEMU's own `ide-test` passes (13 of 13), and the fix lane's own script `test_sg_drain_lsan.py` (16 resets, each issued directly after the start of a DMA transfer, then a leak check) passes on my binary.

**Unchanged.** `s19` and `s21` (the TRIM hang of section 5.1) fail as on every other tree. `0018` does not claim to fix that.

**Independence.** As for `0007`: I wrote follow-up A in round 1.

### R2.5 The correction that is needed, and optional wording changes

**Needed: one sentence in the commit message of `0017`.** The round-2 text says:

```
  against a corrupted ioreq (Xen 4.19 already clips guest rep batches to
  4096 in hvmemul_do_pio_addr() / hvmemul_do_mmio_addr()).
```

In Xen 4.19.6 (`/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/hvm/emulate.c`) the limit is applied in two places only: `hvmemul_linear_to_phys()` (line 848) and `hvmemul_virtual_to_linear()` (lines 940 and 958). `hvmemul_do_pio_addr()` (line 593) and `hvmemul_do_mmio_addr()` (line 637) contain no limit. They are handed a count that their callers have already limited: each of the four handlers for repeated instructions starts with a call to `hvmemul_virtual_to_linear()`, and normally goes through `hvmemul_linear_to_phys()` as well, before it sends the request (`logs/round2/source-evidence-r2.txt`, part 1).

So the fact the sentence relies on is right, and only the place is wrong. Round 1 gave the line numbers (section 4.4) but not the function names, which made this slip easy. It still has to be corrected, because this is the sentence that tells a reader why the check is hardening and not a fix for something a guest can reach. A reader who looks up the two named functions finds nothing there. Suggested replacement:

```
  against a corrupted ioreq (Xen 4.19 already clips guest rep batches to
  4096 in hvmemul_virtual_to_linear() and hvmemul_linear_to_phys(), before
  the rep handlers send the request).
```

The same two names appear in the fix lane's `SUMMARY.md` (section 1.3) and should be corrected there too, so that they do not reach the advisory.

As a convenience, `logs/proposed-round2/` holds a copy of the round-2 `0017` file with only this sentence changed, and the checks I ran on it (`CHECKS.txt`): the same `git patch-id`, and byte-identical from the `---` separator to the end. It is a review artefact, not a reviewed deliverable. Its first line still carries the old commit hash; amending the commit and exporting it again is the cleaner way.

**How to confirm the corrected file without another full round.** The correction changes a commit message only. For the corrected series these three checks are enough:

- `git patch-id --stable` of the new `0017` file is still `8d57c95ebf105b900b9643e306b2b5ca134619ff`.
- Applying the series still gives tree `02a906266a90bf552b002ece43de1a5eb56ab364` after `0017` and `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9` at the end.
- A `diff` of the old and the new `0017` file shows the first line (the commit hash) and this sentence, and nothing else. If the series is exported again, the other 17 files differ from the round-2 files in their first line at most.

If all three hold, `0017` is a PASS, and with it all 18. `SHA256SUMS.txt` has to be regenerated in that step.

**Optional wording changes. None of these is a condition.**

- `0013`: "...because closing and reopening the audio voice on every format change broke audio output." Upstream's revert message says only that the commit "causes SPICE audio to break". "because it broke SPICE audio" would be exact. The mechanism in the sentence comes from this review, not from upstream (section R2.6, item 2).
- `0007`: the text could say in so many words that the recovery in `ehci_advance_state()` is original work and not an upstream commit. The trailers already list only the three upstream commits.
- `0017`: "returning GPA 0". The function returns a RAM address; upstream's message says "return 0".
- `0014` (unchanged file): the note in section 6 about the words "uninitialized host stack/heap memory" still applies.

### R2.6 Corrections to my round-1 text

1. **Section 4.1, "Three callers".** There are four: `ehci_state_fetchsitd()` (state 1008) also returns without leaving its state. The same applies to "Upstream `master` has the same three callers". A report to upstream should name all four. The round-1 follow-up was right for all four; my description of the cause was incomplete. The fix lane found this.
2. **Section 4.3, "upstream withdrew this exact change because reopening the audio voice on every format change broke guest audio with one backend".** Upstream's revert message gives the symptom ("causes SPICE audio to break") and no mechanism, and the bug report describes only the symptom (`logs/round2/gitlab-issue-2639.txt`). The mechanism was my inference from the reverted diff. I should have marked it as an inference.
3. **Section 4.4, "I did not evaluate a backport of `337265dbf2`".** Done in section R2.4.3.
4. **Section 3, "peak 442 MiB".** The measured value is about 442,000 kB, which is about 432 MiB. The round-2 sanitizer build peaked at 442,472 kB.
5. **Section 12, step 10.** `03-attribution.sh` ended with exit status 1, because the last patch has no `Upstream:` trailer. The `&&` in that command line would therefore have skipped `04-fidelity.sh`. The script now ends with status 0. Its output is byte-identical to `logs/03-attribution.tsv`.
6. **Section 12, steps 3, 4 and 6.** The EHCI suite now has 12 scenarios and the HDA suite 5. Expected today: `t_ehci.py final` gives 5 PASS lines (`e1`, `e2`, `e5`, `e9`, `e12`) and 7 FAIL lines; `t_ehci.py pre0007` and `t_ehci.py rec` give 12 PASS lines. `t_hda.py pre0007` gives 2 PASS and 3 FAIL lines (the leak that `0013` fixes); `t_hda.py` on every later build gives 5 PASS lines.

### R2.7 Still open after round 2

Apart from item 1, none of these affects the verdict on the 18 files. Items 3 to 6 go back to round 1 (sections 6 and 11) and have not been acted on; I list them so that they are not lost when the series is staged.

1. **The sentence in `0017`** (section R2.5). This is the only item that stands between the series and 18 PASS.
2. **Staging.** `/srv/qubes-lab/tracker/patches/verified/post-saturation/p3-qemu-902/` still holds the published series (tree `3c9186156d7a...`), including the `0007` that lets a guest stop its device model through `usb-ehci`. When the round-2 files are staged, its `SHA256SUMS.txt` and `README.md` (tree hash, results) have to be regenerated, and the advisory rows for `0007`, `0013`, `0017` and `0018` have to follow: `626b39006d2f` in place of `6d6e23361fc7`, `337265dbf2c3` added, and the number of upstream references (the round-2 files carry 55 `Upstream:` trailers, one more than the published files).
3. **Advisory wording** (`46-MEDIUM-qemu-902-stubdom-...md`, unchanged since 5 December). "No `anthropic/claude-fable-5-2` review" and "no Fable review exists for this lane"; the `0017` row "a huge repeat count could spin a vCPU"; the `0007` evidence cell "fuzzing (`ehci` 424,918 iterations, 0 crashes)"; `0005` listed under `usb-ehci`; "matters urgently"; the timing-dependent matrix test. Details in section 11, item 6.
4. **Lane report** (`/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/report.md`, lines 109 to 114): `095c08a7ba68` is still listed as "N/A". The TRIM hang it fixes is present: `s19` and `s21` fail on the round-2 tree as on every other tree.
5. **Reports to upstream QEMU.** Round 1 recommended reporting the EHCI state-machine problem (now: four callers), the IDE reset assertion with follow-up A, and the `usb-uas` problems. I saw no record that this was done.
6. **Round-1 notes that were never conditions** still apply to the unchanged patches: the three notes on `0004` (section 8), the wording of `0014`, the partly taken upstream series in `0015`, and the missing `Co-authored-by` trailer of `0016` (section 6).
7. **A live test is still missing.** The EHCI recovery and the IDE reset were shown on the real binary under `qtest`, not in a running qube. The lead in section R2.4.3 needs a live test as well.

### R2.8 How to repeat round 2

Everything below writes only inside `verify-fable-p3/logs/`. The scratch source and build trees were removed again after the runs. Six binaries are kept, so step 0 works at once; I replayed it after the clean-up, with the expected results (`logs/round2/28-replay-after-cleanup.log`).

| Kept binary | Tree it was built from | SHA-256 of `qemu-system-i386` |
|---|---|---|
| `build-r2` | round-2 series, tree `1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9` (sanitizers) | `6e2958a006d1d480c9a022ba71a644f1d7fc2ed733ebdebfbfb3cf5072b4b35f` |
| `build-r2prod` | the same tree, Qubes feature list, no sanitizers | `41b5ba136b3af793068ac63a96eafa270df7afab92fb3c531f6522a101195dce` |
| `build-final`, `build-prodlike`, `build-pre0007`, `build-rec` | as listed in section 12 | unchanged (`logs/round2/harness-sha256.txt`) |

```bash
D=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3
F=/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/fix-p3-fable
S=$D/logs/work/scripts

# 0. Replay on the kept binaries (no build needed)
cd $D/logs/work/t
python3 t_ehci.py r2        # expected: 12 PASS lines
python3 t_ehci.py final     # expected: 5 PASS lines (e1, e2, e5, e9, e12), 7 FAIL lines
python3 t_ide.py r2 s15_srst_inflight_atapi_slave_multichunk \
    s22_srst_inflight_atapi_slave_multichunk_no_master \
    s25_srst_inflight_atapi_slave_multichunk_unthrottled      # expected: three PASS lines
python3 t_hda.py r2         # expected: 5 PASS lines
python3 t_hda.py pre0007 h5_format_change_while_running       # expected: FAIL with marks=lsan (the leak before 0013)

# 1. Integrity (expected: 18 OK)
( cd $F/out && sha256sum -c SHA256SUMS.txt )

# 2. Re-assembly in a fresh scratch repository
#    (expected: R2_FINAL_TREE=1d6b7d59dcccc1ba4e454a0e3db8acfd3fe3fdf9, the same as CLAIMED_TREE, and "git diff --check: clean")
bash $S/01-assemble.sh && bash $S/15-rebuild-followups.sh && bash $S/20-round2-assemble.sh

# 3. Builds with -j2 (expected: BUILD_RC=0 twice; about 4 and 2 minutes)
bash $S/02-build.sh r2-0018 r2
bash $S/09-build-prodlike.sh r2-0018 r2prod

# 4. Every suite on r2 and r2prod, the new scenarios on the round-1 binaries,
#    the fix lane's two scripts, and the scenario comparison (ends with ROUND2-FINAL-DONE)
bash $S/23-round2-final.sh

# 5. QEMU's own tests on the round-2 build (expected: 17 lines, each with not_ok=0 sanitizer_reports=0)
TB=$D/logs/work/build-r2 bash $S/18-upstream-qtests-wide.sh r2

# 6. Attribution, fidelity and source notes (needs network for the upstream clone)
bash $S/00-clone-upstream.sh
P3=$F/out bash $S/03-attribution.sh > $D/logs/round2/03-attribution-r2.tsv
bash $S/22-round2-fidelity.sh && bash $S/26-round2-fidelity-vs-round1.sh
bash $S/25-round2-source-evidence.sh > $D/logs/round2/source-evidence-r2.txt
```

Steps 4 and 5 need the build trees of step 3 for QEMU's own test programs; the scenario suites of step 4 also run on the kept binaries alone. Steps 2 to 6 assume that the tracker directory still holds the published series, because the round-1 scripts read it. Once the round-2 files are staged there, `01-assemble.sh` and `15-rebuild-followups.sh` no longer reproduce the round-1 trees.

### R2.9 Limits of round 2

- **No live Qubes test.** Nothing ran in a Xen stubdomain or in dom0; this review was not allowed to touch dom0, and package freshness of the live lab was not checked here. All dynamic results are `qtest` runs with shims for grant pages and vchan.
- **Three of the four changes are my own round-1 follow-ups.** For the EHCI recovery, follow-up A and the choice of the HDA replacement, this addendum is a re-test by their author. The HDA code itself is upstream's. The fix lane states that it audited all three. Its dynamic results share my harness, shims and scenarios, apart from its two own scripts. Its binary no longer exists, so the two builds could not be compared file against file; both were built from the same tree.
- **`0017` was not executed.** The Xen request and map-cache code cannot run under `qtest`. The evaluation in section R2.4.3 is reading plus two clean builds. The lead in that section is untested.
- **No real audio, no real USB device, no real guest operating system, no Windows guest.**
- **The 14 unchanged patches were not reviewed again line by line.** They were shown to be the same files as in round 1, and they are part of every round-2 build and test run.
- **In-flight tests use test aids.** A slow `null-co` backend (EHCI, `usb-uas`), I/O throttling and back-to-back `qtest` commands (IDE) hold requests in flight.
- **Upstream `master` was read, not built.** The statement that `master` has the same four EHCI callers rests on the function text.
- **Not re-checked in round 2:** the Qubes branch state (`release4.3` at `v4.3.4` in round 1). Upstream `master` was the same commit as in round 1 when I cloned it again.
- **The fix lane's `SUMMARY.md` is not part of the verdict.** I read it and used its claims as a checklist. Apart from the Xen function names (section R2.5) I found nothing in it that contradicts what I observed. I did not check the section number of the EHCI specification that it quotes.

### R2.10 Environment, and where the round-2 material is

- Same host as in round 1 (`ssh aws`, instance `<aws-instance>`), builds with `-j2`, one QEMU under test at a time. The disk under `/srv` was 94 percent full. My scratch trees were removed at the end, which took `verify-fable-p3/logs/` from 4.2 GB back to 0.9 GB.
- The two idle `qemu-system-i386` processes of another lane (`stage-vmm`, PIDs `1350958` and `1351118`) were still running. They are not mine and I left them alone.
- `fix-p3-fable/`, `/srv/qubes-lab/tracker/` and `/srv/qubes-lab/repos/` were only read.
- In round 2 I edited four of my own round-1 scripts and their `README.txt`: `03-attribution.sh` (exit status, optional patch directory), `13-rerun-all.sh` and `18-upstream-qtests-wide.sh` (they accept the round-2 builds) and `19-cleanup.sh` (it knows the round-2 trees). The scenario files `t_ehci.py` and `t_hda.py` gained the four new scenarios; no existing scenario was changed.

| Path below `verify-fable-p3/` | Content |
|---|---|
| `review.md` | Round-1 review, followed by this addendum |
| `logs/round2/out-sha256-verified.txt`, `files-vs-published.txt` | Integrity of the 18 files; comparison with the published files |
| `logs/round2/harness-sha256.txt` | Checksums of the harness files and of the six binaries used |
| `logs/round2/20-round2-assemble.log` | Re-assembly, tree hashes after each patch, extent of the change |
| `logs/round2/03-attribution-r2.tsv` | The 55 upstream references |
| `logs/round2/fidelity/`, `fidelity-vs-round1.txt` | Backport fidelity of `0007`, `0013`, `0017`, and what changed since round 1 |
| `logs/round2/source-evidence-r2.txt`, `gitlab-issue-2639.txt` | Source-reading notes; the upstream bug report behind the HDA revert |
| `logs/round2/02-build-r2.log`, `09-build-r2prod.log`, `logs/build-r2*.log` | Build logs |
| `logs/round2/23-round2-final.log`, `23-final-rerun-r2.log`, `23-final-rerun-r2prod.log` | Final pass of every suite on both round-2 builds |
| `logs/round2/21-round2-run.log`, `13-rerun-r2*.log`, `18-upstream-qtests-wide-r2.log` | First pass, and QEMU's own tests |
| `logs/round2/27-uas-vga-on-round1-builds.log` | The `usb-uas` and VGA suites again on the round-1 binaries |
| `logs/round2/compare-scenarios.txt` | Scenario-by-scenario comparison: after `0006`, published, recommended, round 2, production-like |
| `logs/round2/fixlane/` | Logs of the fix lane's two scripts on my binaries |
| `logs/round2/28-replay-after-cleanup.log`, `19-cleanup-round2.log` | Replay of step 0 of section R2.8 after the clean-up; the clean-up itself |
| `logs/proposed-round2/` | Corrected copy of `0017` (commit message only), with `CHECKS.txt`, `check.sh` and `SHA256SUMS.txt` |
| `logs/tests/<suite>/run-r2.txt`, `run-r2prod.txt`, `logs/tests/<suite>/r2/`, `r2prod/` | Per-scenario results and logs for the round-2 builds |
| `logs/work/scripts/20-*.sh` to `27-*.sh`, `24-compare-scenarios.py` | Round-2 scripts (`README.txt` lists them) |
| `logs/work/t/t_ehci.py`, `t_hda.py`, `logs/work/t/prior/fixlane/` | Scenarios `e10` to `e12` and `h5`; the fix lane's two scripts with the build label changed |
