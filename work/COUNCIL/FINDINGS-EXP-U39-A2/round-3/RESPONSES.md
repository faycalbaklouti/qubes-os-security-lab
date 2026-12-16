# Responses, council FINDINGS-EXP-U39-A2 round 3 (prose)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (cut pass and reader). Result of the round: clean, 0 open reader points. This is the last round; the pages now carry this round's cut text with the three fact restorations below.

## Cuts

| Cut | Outcome |
|---|---|
| "Dom0 could still use the device. After dom0 handed it back to pciback, ..." | Accepted. |
| "No Xen release has a fix. See the [one observed recovery](#workaround)." | Accepted; "No workaround prevents the bug" stays in the Workaround section. |
| "The outer host's emulated NEC xHCI has MSI and 16 MSI-X vectors." | Accepted with the fact the cut dropped, that this was the tested device: "The tested device, the emulated NEC xHCI of the outer host, has MSI and 16 MSI-X vectors." |
| "Use the address from that list." | Accepted; the command and "Look for both `MSI:` and `MSI-X:`" follow. |
| "Check yours with `qvm-prefs <qube> virt_mode`." | Accepted. |
| "The single-change build made `__pci_enable_msi()` return `-EBUSY` ..." | Accepted; its result stays in the Impact table and the "Verified fix" row. |
| "The first pass covered all 17,979 lines in 15 files. No Qubes OS patch touches them." | Accepted; the 80 patches are named in the table above. |
| "Only the first source review covered these checks." | Accepted; the heading says the parts were found clean. |
| "Neither check found a published XSA: ..." | Accepted. |
| "The emulated e1000e has its MSI-X table at MFN `0xfebd0`." | Accepted. |
| "The builds also survived 2,500 plus 400 guest-driven teardown cycles." | Accepted. |
| "An MSI-X map request from dom0 triggered the error." | Accepted; the lead names memory decoding as the cause. |
| Delete "These runs used dom0." | Accepted; the lead says the request came from dom0. |
| "The AMD logs also cover the [page 0 quarantine bug](...), but Xen rejected the IVMD before the test could run." | Accepted with a correction: the test sequence did run, but the case wasn't set up because Xen had rejected the IVMD at boot, and the logs don't cover the bug. Now "The AMD logs also contain an attempt at the [page 0 quarantine bug](...), but Xen had rejected the IVMD at boot, so the case wasn't set up." |
| "The prototype debug log gives no test domain return code." | Accepted; the table row says the host stayed up. |
| "When a device model binds a guest's passed-through interrupt as MSI:" | Accepted; the title names the two missing checks. |
| Quarantine lead "On stock debug and release source builds, ..." | Accepted. |
| "Prototype builds kept it intact through three deassigns." | Accepted. |
| "The source ID (SID) identifies the permitted device. The dom0 and xHCI SIDs were ..." | Accepted. Its four SIDs draw a W11 warning from the style check; they are the values a reader matches against the table right below. |

## Reader, answer 5

| Question | Outcome |
|---|---|
| Does the main proof of advisory 87 show the failure, the recovery, and failed assignment versus assignment without interrupts? | No change: the published proof folder has the control and attack logs, `logs/recovery-through-pciback.log`, and its "Not covered" section describes the `-EBUSY` restart of `sys-usb`; the advisory links it. |
| Observed effects versus predictions | Fixed for the quarantine page: the normal-use scenario now says it follows from the same code path and wasn't tested on Qubes OS. The VT-d page already says interrupt delivery wasn't checked, and the notes page marks that effect as following from the VT-d rules (round 2). |
| Do all relative links resolve? | Yes: `render_md.py --check` reports 0 errors (broken links and missing anchors) on all nine pages after this round. |

## Reader, answer 6

The skimmed sentences are the scope line, the verifier's verdict, the setup lines, the regression line, the notes on replaced names in the logs and the model lines. All are kept for the reasons in round-1/RESPONSES.md: the brief asks for the verifier's verdict, the setup with versions and the KSM state, and the regression check, and a reader of the logs needs to know which lines were changed.

## Reader, answer 7

No "Testing and verification" fold: these are tracker pages, not a PR or an issue.

## After the round

The `Models used:` line of all nine pages now ends with ", review of this text by GPT 6.3 Astra", the critic of rounds 1 to 3, so that every step has its model, as advisories 85 and 86 do. No other text changed after this round.
