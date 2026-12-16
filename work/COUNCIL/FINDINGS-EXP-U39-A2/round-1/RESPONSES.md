# Responses, council FINDINGS-EXP-U39-A2 round 1 (prose)

Author: Claude Opus 5.5 (refusal fallback for Claude Fable 5.1 in this lane). Critic: GPT 6.3 Astra (cut pass and reader). Result of the round: clean, 0 open reader points.

The pages now carry the cut text, with the exceptions below. Prose diff: 57,300 bytes before this round (`docs-prose.r1.patch` in the lane scratch), 56,521 after; 9 files, 649 lines.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "The next qube that gets the device receives no interrupts..." shortened to "Without interrupts, the device doesn't work in the next qube." | Fixed by deleting the sentence instead. The reader skimmed the shortened version (answer 6), and the security grounds already say that the next qube gets no interrupts. |
| 2 | Delete "The tested USB controller has both." | Accepted. |
| 3 | "To see whether a device has both MSI and MSI-X..." | Accepted. |
| 4 | "One line with `MSI:` and one with `MSI-X:`..." | Accepted. |
| 5 | "The Xen report describes the bug, reproducer and required fix." | Fixed by deleting the sentence instead. The reader skimmed it, the Upstream row already says the report has no patch, and "required fix" could read as if the report carried a fix. |
| 6 | "The first pass reviewed all 17,979 lines across 15 files." | Accepted. Kept although the reader skimmed it: it is the only statement of the audit's scope. |
| 7 | Verification row of the method table | Accepted. |
| 8 | Introduction of the clean list | Accepted. |
| 9 | "For now, all four remain in this tracker with the other ordinary bugs." | Accepted. |
| 10 | Lead of the write-protection README | Accepted. |
| 11 | "The main proof shows that the next guest loses MSI-X." | Accepted. |
| 12 | "These runs took place on 14 December 2026." | Fixed differently: the reader skimmed the standalone sentence, so the date moved into the next sentence ("On 14 December 2026, stock source builds ... survived ..."). The second paragraph keeps the order of events. |
| 13 to 24 | Shorter wording in the stress-run, mask-all, multi-MSI, passthrough-bind and quarantine READMEs | Accepted as written. |
| 25 | "The source ID (SID) identifies the permitted device." | Accepted with one precision: "The source ID (SID) of an entry identifies the device allowed to use it." |
| 26 | "The test guest requests MSI from an emulated NEC xHCI (`00:05.0`)." | First half rejected: the requester in those runs is the test device model, not the test guest, so the cut changed a fact. Kept "The requesting device is the emulated NEC xHCI (`00:05.0`) of the test guest." Second half accepted: "The dom0 device at `00:06.0` supports only MSI." |

## Reader, answer 5

| Question | Outcome |
|---|---|
| "All eleven are in the hypervisor" could mean all eleven effects were shown | Fixed: "The faulty code of all eleven is in the hypervisor of Qubes OS 4.3.2 and in upstream Xen." The results table says which effect was shown where. |
| "No workaround was tested" next to the recovery through pciback | Fixed: the advisory now says that no workaround prevents the bug, and that one run showed a recovery after an attack (`logs/recovery-through-pciback.log`). |
| Assignment failure versus lost interrupts for the same device | Fixed: the "What was not tested" item now says that the `-EBUSY` came when `sys-usb` itself restarted right after the attack, because the device has no reset method and the mask-all bit was still set, and that the effect on the next qube doesn't depend on the device. This matches the published proof README. |
| Do the proofs support the classifications where the first label changed? | No change: every row of the results table links its proof or advisory, and "Corrections to the first pass" gives each changed label with its reason. |
| Dates and sources of the XSA checks | Fixed: "None of the eleven appears in a published XSA, by two checks", followed by each check with its date and scope. |

## Reader, answer 6 (sentences skimmed)

- "See the [proof]..." in the advisory: kept, it holds the proof links.
- The shortened sentences of cuts 1, 5 and 12: deleted or merged, as above.
- "The first pass reviewed all 17,979 lines across 15 files.": kept, scope.
- "Verification made all eleven `bug:low`.": kept, the brief asks the page to say where the verifier corrected the finder.
- The setup lines (Xen version and patches, nested QEMU with emulated VT-d, KSM state, the test device model): kept, the brief asks each proof README for the setup with versions and the KSM state, and the lab-assisted attacker position has to stay visible.
- The notes on replaced names in the logs: kept, they tell a reader which lines of the published logs differ from the originals.
- The model lines and "Written with AI assistance.": kept, required disclosure.

## Reader, answer 7

There is no "Testing and verification" fold because these are tracker pages, not a PR or an issue. The house format of proof READMEs puts setup and results in visible sections.
