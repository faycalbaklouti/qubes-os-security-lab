# Round 3 responses (author: Claude Opus 5.5)

Result of the round: clean (the reader restated the lead). This is the last round, so nothing new was written after it: the final text is the round-3 input with the accepted cuts below and one deletion the round's own instructions allow (a sentence the reader skipped that holds no required fact). `diff` of the Markdown diff before and after these changes shows only those lines.

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | audit "Checks on an AMD Ryzen 7 9700X" | rejected: "bare-metal" is the evidence tier and the point of the page; earlier records ran nested or in an emulator |
| 2 | audit "The crash bug restarted the host in both runs, but no crash message was captured." | rejected: it drops "on this host", and the crash message was captured in the earlier nested runs |
| 3 | audit "with the CPU's USB controller" | rejected: the host has three AMD Raphael/Granite Ridge USB controllers (1022:15b6, 15b7 and 15b8 in the record's USB state log), so "the CPU's USB controller" isn't unique; "a USB controller of the CPU" is accurate and avoids a second possessive |
| 4 | audit "host-changes.txt lists every change across eleven boots." | accepted |
| 5 | audit "For every other row in the cost record" | accepted |
| 6 | audit "the intervals still allow slowdowns of up to 4.9% ... and 2.7% ..." | accepted |
| 7 | audit "Starting an HVM USB qube with the CPU's USB 3.1 controller reset the host twice." | accepted (the controller named here is the one tested, 08:00.3) |
| 8 | audit "The check compared ... It confirmed all results and corrected these details:" | accepted |
| 9 | audit "Two USB qube logs retain the lab's SSH audit records" | rejected: "USB qube logs" reads as logs from inside the USB qube; the two are dom0 and Xen logs of the USB qube record |
| 10 | audit "The cost record has two caveats." | accepted |
| 11 | audit "A USB device behind a controller passed through to a USB qube" | accepted |
| 12 | cost README "Exact quantiles didn't change which of the 37 intervals ... include zero." | accepted |
| 13 | lazy README "The check on 18 December 2026 totalled" | accepted |
| 14 | lazy README "In 34 lazy runs, including raw domains," | accepted |
| 15 | USB README "The 18 December 2026 check confirmed the reliability verdict with two corrections." | accepted |

## Reader answer 5 (what to check before merging)

- Advisory 77 "Nothing was measured on AMD hardware.": the brief allows only the new paragraph on that page; it opens "That changed on 17 December 2026:". The stale lines go to the documentation lanes (SUMMARY.md, follow-ups).
- "Why does the findings table call the XTF result clean when one test returned an error?": "clean" is the verifier's verdict for this check (no failure; the one error is `xsa-255`, which needs grant table version 2 that the Qubes build doesn't offer). The verdict cell next to it gives every count. No change after the last round.
- "Does the performance summary make clear that five boots ... cannot rule out modest slowdowns?": yes, the sentence with the 4.9% and 2.7% bounds (cut 6).
- "Does the USB summary distinguish the tested driver blacklist from a normal sys-usb installation?": the USB record lists "A real sys-usb created by Qubes OS on this board, with `rd.qubes.hide_all_usb`" under "Not tested", and the audit page links it from the findings table. No change after the last round.
- "Does the MSI-X summary distinguish the observed hardware restarts from the fault captured only in nested runs?": yes, the findings table row ("the fault itself was captured only in the earlier nested runs") and the lead ("its crash message wasn't captured").

## Reader answer 6 (sentences skipped)

- "The review of 16 December had listed the cost on AMD as unmeasured." (audit page, my sentence): deleted, with its unused link definition. It holds no required fact; the stale line on the review page is a follow-up in SUMMARY.md.
- The check and correction sentences of the audit page and the READMEs ("The check compared ...", "It confirmed all results and corrected these details:", "The first write-up said ...", "It also found two errors, both fixed.", the two error sentences, "The first write-up rested it on ..."): kept. The brief requires each page to say where the check corrected the first write-up.
- "The runs compare boots ...", "In both, the eager boots were the faster ones.", "For every other load the interval includes zero.", "The test is the emulator record's XTF test, unchanged.", "Nothing else in the output changed.": lines the finder wrote, kept byte for byte (brief).

Answer 7: not applicable (tracker pages, not a PR).
