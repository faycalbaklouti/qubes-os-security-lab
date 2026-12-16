# FINDINGS-EXP-U60, round 2 responses (prose, author Claude Opus 5.5)

Result of the round: clean (reader restated the lead, 0 gaps). The cut pass proposed 54 edits: 46 taken as proposed, 5 taken with a change, 3 rejected. The reader's four questions in answer 5 led to four changes.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "Folder `01` requires demonstrated impact, which this audit didn't show." | taken (80, 81) |
| 2 | one sentence for the proof and notes links | taken (80, 81, 82) |
| 3 | "The fix explains why the two flushes miss entries ..." | taken |
| 4 | "If the batch fails after removing the old mapping, Xen skips the flush." | taken |
| 5 | DELETE "Other HVM qubes with PCI devices count too." | taken: "only HVM qubes with a PCI device can use this" already covers them |
| 6 | DELETE "On a default install, `sys-net` and `sys-usb` have one." | rejected: it is the sentence in "Am I affected?" that tells a reader with a default install that the answer is yes |
| 7 | "install the fixed Xen packages from security-testing until they reach current" | rejected: the shorter sentence reads as an instruction to keep installing from security-testing; the original says where the packages are now and where they will go |
| 8 | "The second identifies the running hypervisor after restart." | taken (80, 81) |
| 9 | R4.4 sentence | taken (80, 81) |
| 10 | "Xen truncates the guest frame number while walking the nested page tables ..." | taken |
| 11 | "By default, application qubes and most system qubes are PVH. ..." | taken |
| 12 | "`GenuineIntel` means the host is unaffected." | taken |
| 13 | "... so the affected code didn't run." | taken |
| 14 | "Neither the audit nor QSB-130 establishes whether a qube can reach the missing check on Qubes OS or through which call." | taken with a change: QSB-130 doesn't discuss calls, so "or through which call" is dropped |
| 15 | `CONFIG_BIGMEM` sentence (82) | taken |
| 16 | "run these soon after boot, before `xl dmesg` loses the early Xen log" | taken |
| 17 | "XSA-534 has no practical workaround on affected hosts." | taken |
| 18 | "On 15 December, Qubes OS patched only XSA-537, XSA-538 and XSA-552 ..." | taken |
| 19 | "Qubes OS lists XSA-537 and XSA-538 as affecting default systems." | taken |
| 20 | "The audit found no new security issue." | taken |
| 21 | "That day Qubes OS dropped two Linux advisory patches already included upstream." | taken |
| 22 | "It fetched the advisories and checked their patches." | taken |
| 23 | first-pass sentence | taken |
| 24 | DELETE "It corrected the first pass in three places, listed under the findings." | taken: rows 4 and 5 of the findings table show the corrections |
| 25 | 16 December sentence | taken |
| 26 | independence sentences | taken |
| 27 | `CONFIG_BIGMEM` sentence (notes) | taken with a change: "a normal host" became "a host without RAM above that boundary", which follows the reader's point 2 of round 1 |
| 28 | XSA-540 hunk sentence (notes) | taken |
| 29 | #11325 sentence | taken |
| 30 | other reports sentence | taken |
| 31 | R4.4 package sentence (notes) | taken |
| 32 | open question sentence | taken |
| 33 | kernel lead sentence | taken |
| 34 | "Find the other patches on ..." | taken |
| 35 | "The check verified presence only, not runtime behaviour." | taken, spelled "run-time behavior" |
| 36 | "Only the lab hostname changed in the output, to `build-host`." | taken (kernel page and R4.4 page) |
| 37 | "XSA-534 and XSA-540 remain unfixed in both releases but affect only non-default setups." | taken with a change for reader point 2: "but they affect only very large Intel hosts or a non-default boot option" |
| 38 | source tree sentence | taken |
| 39 | read-only sentence | taken |
| 40 | KSM sentence | taken |
| 41 | "One XSA-540 hunk applies neither way." | taken in the rewrite for reader point 3 |
| 42 | "The first three rows are from the 15 December re-check" | taken |
| 43 | "The last two are from 16 December ..." | taken |
| 44 | "XSA-537 reaches only HVM qubes with PCI devices" | taken |
| 45 | "The first pass also missed the advisory's second path ..." | taken |
| 46 | R4.4 branch sentence (proof README) | taken |
| 47 | "... so the XSA-538 code didn't run." | taken |
| 48 | R4.4 bullet (proof README) | taken |
| 49 | "Log 04 ends with a script error. Log 05 repeats that step." | taken |
| 50 | "The build is `xen-hypervisor-4.22.0-1.18`, from qubes-vmm-xen `main`, unchanged since 8 December." | taken |
| 51 | "The build still lacks four fixes present in R4.3: ..." | rejected: the original starts with "So the parent record's result still holds", the reason why the unchanged build lacks the fixes; the shorter sentence states the result without its basis |
| 52 | re-check summary sentence (R4.4 page) | taken |
| 53 | "its ID `0996e8ad…` matches the package" | taken with a change: "build ID", as "ID" alone is ambiguous |
| 54 | "The boot evidence is from the earlier record." | taken |

## Reader, answer 5

1. "Why does XSA-538 say every default qube on AMD is affected and retain `sec:high`?": fixed. The security grounds now attribute the scope to the advisory ("Xen's advisory says any HVM or PVH guest can use the bug, and on such a host every default qube is one"). The classification row says what the HIGH rating rests on, Xen's description and the Qubes bulletin, and that this audit didn't show that a qube can reach the missing check. The rating itself stays as the re-check set it; QSB-130's caution is quoted in the grounds.
2. "Does 'no default install meets either precondition' hold for XSA-534?": fixed, it didn't. A default install on a very large Intel host meets the XSA-534 precondition, because it is about hardware. Page 82 now says that no default install meets the XSA-540 precondition and that XSA-534 needs rare hardware. Its title, the proof README lead, the notes page lead and findings row 3 say "very large Intel hosts or a non-default boot option" instead of "a non-default setup", and the notes section is now "The two advisories for rare setups".
3. "Qualify 'Every advisory patch applies forward to both Qubes trees'": fixed. The sentence now starts "Except for one hunk of XSA-540". The XSA-533 sentence adds that the patch for later versions still applies to the R4.3 tree, as the re-check's log 02 shows.
4. "Does the earlier R4.4 binary check independently establish that XSA-525 is missing?": yes, and both pages now say so. The parent record's table shows that the shipped `xen-syms-4.22.0` lacks the `TSA_FILL_NO` strings that its patched build has. That check doesn't depend on applying the upstream patch series, so the unexplained XSA-525 series failure doesn't weaken it.

## Reader, answer 6 (sentences skimmed)

Kept, each for a reason: the boundary sentence of the security grounds; the sentence that names the Xen Project as the finder and QSB-130 as the bulletin; the link sentence (now one sentence after cut 2); "Nothing was sent upstream", the destination of each finding; the times of the two passes, which date the evidence before QSB-130; the two independence sentences, which disclose that part of the re-check isn't independent; the sentence on qubes-linux-kernel#1426, which says that the reverted patches were ours; "The issue was still open on 16 December", the state of #11325; the correction of "reproduced"; the substitution notes of the logs, which disclose every change to the evidence; the model line and the AI disclosure, which are required.

## Reader, answer 7

These are tracker pages without a "Testing and verification" fold; the proof record holds the binary comparison and the limits, as the reader found.
