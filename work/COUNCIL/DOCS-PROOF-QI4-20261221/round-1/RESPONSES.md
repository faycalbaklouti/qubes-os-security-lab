# Responses to council round 1 (DOCS-PROOF-QI4-20261221, prose)

Author: anthropic/claude-opus-5-5. Critic and reader: openai/gpt-6.3-astra. Result: clean, 0 open reader points.
shortstat before the round: 1 file changed, 123 insertions(+); after the cuts and these answers:  1 file changed, 121 insertions(+)

The cut text was taken as the new text, with the exceptions below.

| # | Point | Outcome |
|---|---|---|
| 1 | REPLACE "In a test on upstream Xen this crashed the whole host." | Accepted as given. |
| 2 | REPLACE "On Qubes OS, that is the stub domain of any HVM qube..." WITH "On Qubes OS, this affects stub domains of all HVM qubes..." | Accepted, then reworded to "the attacker would be the stub domain of an HVM qube with a PCI device, such as sys-net-dm or sys-usb-dm on default installs". "This affects stub domains" can read as if the stub domains were the victims, and the attacker is part of the security grounds, which the round's instructions say to keep. |
| 3 | REPLACE the two sentences on the QEMU compromise and what the test showed | Accepted as given. |
| 4 | REPLACE "The test booted once on each build." | Accepted as given. |
| 5 | DELETE "It had device-model rights over the guest, like a stub domain." | Accepted. The Test setup section keeps the fact. Four words, "acting as the stub domain", were added where "a test domain" first appears, so the Results sentence reads on its own. |
| 6 | REPLACE the fold summary | Accepted as given. |
| 7 | REPLACE "Lines 259 and 260 of the same run: the fatal trap." | Accepted as given. |
| 8 | REPLACE the heading "What the test ran on" | Accepted as given. |
| 9 | REPLACE the first setup sentence ("QEMU VM") | Accepted with "virtual machine" instead of "VM": D0 rule W9 keeps "VM" for quoted code, and the setup table says "Virtual machine". |
| 10 | REPLACE "The test domain had the rights a stub domain has:" | Accepted as given. |
| 11 | REPLACE "Its changed lines differ from the upstream diff only in one line break." | The sentence was deleted instead, because the reader would skip it (answer 6). The sentence before it already says that 0012 is the same change. |
| 12 | REPLACE "The records show no run that binds a real device's interrupt..." | Accepted as given. It is the one case a reviewer would assume was tested, and the reader asks about it in answer 5. |
| 13 | REPLACE the first "Not tested" sentence | Accepted as given. The emulated Intel VT-d stays in the setup table. |
| 14 | REPLACE the sentence on where the models come from | The sentence was deleted, because the reader would skip it (answer 6). The table itself says "not recorded" where a record names no model. |
| 15 | REPLACE the model fold summary WITH "Show models by step" | Accepted as "Models by step". A summary names what the fold holds, and "Show" reads like a button label. |
| 16 | REPLACE the R4.4 verification row | Accepted as given. |
| 17 | REPLACE "written from the records above, then reviewed" | Accepted as given. The Model cell names the reviewer. |
| R5a | Reader: is it supported that every Qubes HVM qube with a PCI device is affected, since the test used a PVH test domain? | No change. The page says that Qubes stub domains are PV, that the bind path doesn't depend on the domain's type (from the priority judge's checked fact sheet), and that Qubes OS was checked by reading the code only. |
| R5b | Reader: why does the linked advisory file this outside the threat model? | One sentence added after the Advisory 37 link, with the advisory's own reason: it keeps the bug below the bar for a Qubes security bulletin until a live run on bare-metal Qubes OS with an IOMMU shows it (Advisory 37, section "A stubdomain can bind an interrupt with out-of-range values"). |
| R5c | Reader: was the patch tested with a legitimate hardware interrupt bind? | Already answered on the page: no recorded run did (point 12). |
| R6 | Reader: sentences they would skim | The KSM sentence was deleted; its table cell keeps the state and a short reason ("not recorded (it can't change whether Xen crashes)"). The line-break and model-source sentences were deleted (points 11 and 14). The AI disclosure sentence stays, as the round's instructions require. |
| R7 | Reader: no "Testing and verification" fold | Not applicable. This is a proof page of our tracker, not a PR description. |

Round 2 reviews the changes made after the cuts (points 2, 5, 9, 11, 14, 15, R5b and R6).
