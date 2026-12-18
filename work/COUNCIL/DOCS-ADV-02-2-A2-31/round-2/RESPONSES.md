# Page 31, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it.". The lead must say what to do.
1. Rejected: DELETE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor.". The brief asks each page to say why it is still worth fixing.
2. Rejected: DELETE "| Shown by | Hostile verification, `objdump` of the live 6.18.64 kernel, and sanitizer harnesses that fail before the fixes and pass afte...". Every page of this folder has this status row; it separates the cases at a glance.
3. Accepted: REPLACE "When `pacat-simple-vchan` in `qubes-gui-daemon` reconnects, it doesn't zero the pointers it freed, and it closes the QubesDB watch descri...".
4. Accepted: REPLACE "The use-after-free and double free also need the PulseAudio stream to end while it is still being created, or a QubesDB or out-of-memory ...".
5. Accepted: REPLACE "Xen's `libxenvchan` allocates its control structure with `malloc()` instead of `calloc()`.".
6. Accepted: REPLACE "Patch 10 doesn't touch the proxy or Qubes patch `0609`.".
7. Rejected: DELETE "The hostile review refuted two parts.". That the review refuted two claims is a recorded fact.
8. Accepted: REPLACE "And the late-EOI use-after-free doesn't happen on normal paths.".
9. Rejected: REPLACE "The review confirmed one effect: a stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state.". Keeps that the review confirmed the deadlock.
10. Accepted: REPLACE "The live 6.18.64 `xen-scsiback.ko` has a crash on a zero-size scatter list, an 8-byte read past the end of a page, a double fetch of a le...".
11. Accepted: REPLACE "Discarding a message by timestamp leaks 256 KiB per message.".
12. Rejected: REPLACE "This audit has not re-tested `v4.3.20` against these cases.". "We" is not the tracker's voice (W10).
13. Accepted: REPLACE "In Xen, the grant-table function `get_paged_frame()` doesn't refuse a writable mapping of a read-only or ioreq-server page.".
14. Rejected: REPLACE "## Fix and how it was tested". Every page of this folder with one fix section calls it "Fix and how it was tested"; only page 25 splits its fixes by component.
15. Accepted with a change: REPLACE "The evidence is hostile verification (`v-m1m2`, `v-m4-kernel`, `v-w2-xen`), `objdump` of the live `6.18.64` kernel, and ASan/UBSan harnes...", applied as "Evidence includes hostile verification, `objdump` of the live `6.18.64` kernel and ASan/UBSan harnesses that fail before the fixes and pass after them". Keeps the scope of the old page: harnesses failing before the fixes and passing after them, not a per-fix claim.
16. Accepted: REPLACE "A separate check tested whether an attacker could control the instruction pointer (`RIP`).".
17. Accepted: DELETE "After the fixes, all subtests pass with `PC_CONTROLLED = 0`.".
18. Accepted: REPLACE "The second proof, `lane-10-11330-gui-agent-pacat-pw`, files its result as Class A1 / B / C:".
19. Accepted: REPLACE "In it, `#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability).".
20. Accepted: REPLACE "The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`).".
21. Accepted: REPLACE "The qrexec items are `QREXEC-01` and `QREXEC-02`, and the libxl QMP item is `LIBXL-QMP-01`.".

## Reader

The reader restated the lead. Answer 5: (a) whether the pciback patch fixes the deadlock, the possible use-after-free or both is not settled by the records and is a follow-up in SUMMARY.md. (b) The scsiback findings are in the installed module, which Qubes never loads; the sentence now says "installed" instead of "live". (c) "Confirmed all nine upstream defects" now reads "confirmed all nine as real defects in the audited code", because upstream `v4.3.20` fixed the clipboard defect itself. (d) The claim that all nine patches were built with `-Werror` and tested under sanitizers comes from the old page and the patch indexes.

## Other changes after this round

The two precision fixes under answer 5. Round 3 reviews the result.
