# Responses to council round 2 (DOCS-PROOF-QI4-20261221, prose)

Author: anthropic/claude-opus-5-5. Critic and reader: openai/gpt-6.3-astra. Result: clean, 0 open reader points.
shortstat before the round: 1 file changed, 121 insertions(+); after: 1 file changed, 121 insertions(+) (lines got shorter, none were added).

| # | Point | Outcome |
|---|---|---|
| 1 | REPLACE "This crashed the whole host on upstream Xen in testing." | Accepted as given. |
| 2 | DELETE " or `sys-usb-dm`" | Rejected. `sys-usb` is the other default qube with a PCI device, so its stub domain `sys-usb-dm` is part of the precondition in the security grounds (FACTS-4.final.md names both). |
| 3 | REPLACE "The test showed a crash, not that initial compromise or code execution in Xen." | Accepted as given. The sentence before it already says the test crashed the host. |
| 4 | REPLACE "It keeps the bug below the bar for a Qubes security bulletin..." WITH "It rules out a Qubes security bulletin..." | Rejected. Advisory 37 only keeps the bug below the tracker's bar ("it stays below the QSB bar until a live proof on bare metal with an IOMMU"). Bulletins are the Qubes security team's decision, so "rules out" claims more than the advisory does. |
| 5 | DELETE " The guest then signalled two EOIs." | Accepted. The lead and the table column "The guest's two EOIs" carry it. |
| 6 | REPLACE the first sentence of the trace fold | Accepted as given. |
| 7 | REPLACE the intro of the patched excerpt WITH "Patched, lines 460 to 465:" | Accepted. The six lines show the -22 and the completed EOIs themselves. |
| 8 | REPLACE the first setup sentence WITH "...QEMU VM on Linux KVM, not Qubes OS." | Rejected. It brings back "VM", which round 1 (point 9) kept out under D0 rule W9. |
| 9 | REPLACE the sentence on the Qubes OS check WITH "Qubes OS R4.3 and R4.4 checks covered only..." | Rejected. "Qubes OS R4.3 and R4.4 checks" is a stack of nouns in a heavy subject (D0 S2 and S10). The current sentence names who did what. |
| 10 | REPLACE the harness sentence | Rejected. The cut drops "in the table below", the only pointer to where that review is listed and linked, so "the second review" would have no referent on the page. |
| 11 | REPLACE "The test also didn't try to turn the bit clears into more than the crash." WITH "The test attempted nothing beyond a crash." | Rejected. The current sentence says what wasn't tried, and that untested scope is a fact the page has to keep. |
| 12 | DELETE "## Steps and models" | Rejected. Without the heading the model fold would sit under "Not tested", and the brief asks for the step table as the page's last section. |
| R5a | Reader: why is the hardware domain exempt? | Neither the patch message nor the two reviews give a reason, so the page says what the patch does and doesn't guess why. |
| R5b | Reader: do valid interrupts still work with a real device? | Already answered: no recorded run bound a real device's interrupt on a patched build. |
| R5c | Reader: does the evidence support the stated Qubes OS exposure? | The page says Qubes OS was checked by reading the code and the structure layout only, and gives Advisory 37's reason for keeping the bug below the bar. |
| R5d | Reader: do the advisory and the page agree on what is unproven? | They do: both say the crash was shown on upstream Xen under QEMU and that Qubes OS was checked in the source only. |
| R6 | Reader: sentences they would skim | "Each build booted once." was deleted. Kept, because each holds a required fact: "Qubes OS ships release builds." (the precondition: the only check is compiled out of release builds), both "Not tested" sentences (the untested scope, the second in its current form, point 11), and the AI disclosure sentence. |
| R7 | Reader: no "Testing and verification" fold | Not applicable. This is a proof page of our tracker, not a PR description. |

The final README is this round's input with points 1, 3, 5, 6 and 7 and the R6 deletion applied. A script confirmed that it adds no other wording, so no further round is needed.
