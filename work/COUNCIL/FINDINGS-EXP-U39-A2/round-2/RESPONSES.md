# Responses, council FINDINGS-EXP-U39-A2 round 2 (prose)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (cut pass and reader). Result of the round: clean, 0 open reader points.

The pages now carry the cut text of this round, with the exceptions below.

## Cuts

| Cut | Outcome |
|---|---|
| "See the [one observed recovery](#workaround)." | Accepted. |
| "Only the attacking qube's device is affected, and only if it supports both MSI and MSI-X." | Accepted. |
| "In one recovery after an attack, dom0 took the device and handed it back to pciback. ..." | Accepted. |
| "All eleven defects are in both the Qubes OS 4.3.2 hypervisor and upstream Xen." | Rejected. The reader of this round asked whether this sentence means the code is present or the failure occurs on the shipped binary, the same question the round-1 reader asked before the fix. Kept "The faulty code of all eleven is in the hypervisor of Qubes OS 4.3.2 and in upstream Xen." |
| "The three Xen reports are drafted without patches and unsent." | Accepted. |
| "The first pass reviewed all 17,979 lines in 15 files." | Accepted. |
| "The follow-up confirmed guest access to 02, 08 and 09 (advisories 85 to 87)." | Accepted with the fact the cut dropped: a plain guest, without a compromised device model, is what makes these three security issues under Xen's rules. Now "The follow-up showed that a plain guest can trigger 02, 08 and 09 (advisories 85 to 87)." |
| 06 `iommu=` sentence | Accepted. |
| "Verification didn't repeat it." | Accepted. |
| "Two checks found no published XSA for any of the eleven." | Accepted. |
| Delete "On stock builds the write test went from a fault to a successful write." | Accepted; the results table right below shows it. |
| Delete "The prototype change for this bug refuses MSI while MSI-X entries are mapped." | Accepted; the lead says what the change does. |
| Prototype builds sentence of the stress-run README | Accepted. |
| "Later runs in the [main proof](../README.md) ..." | Accepted. |
| "Only part 3 of traces `03` and `04` concerns this bug." | Accepted. |
| Prototype debug log sentence | Accepted. |
| "On the shipped Qubes OS 4.3.2 hypervisor, Xen refused all three binds with `-EBUSY` instead of crashing." | Accepted. |
| "The mask state didn't change on either build, so the check was inconclusive." | Accepted. |
| "Basic IOMMU quarantine is the default." | Accepted. |
| "Stopping a qube with an RMRR USB controller twice can trigger this in normal use." | Accepted. |
| "Firmware that later reads page 0, such as legacy BIOS resume, wasn't tested." | Accepted. |
| "In these runs, a dom0 device's live entry took the requesting device's source ID." | Accepted without the second possessive (style rule W12): "In these runs, the live entry of a dom0 device took the source ID of the requesting device." |
| "An entry's source ID (SID) identifies the permitted device." | Accepted. |
| "for Xen's classification." | Accepted as "for the classification under Xen's rules." Xen hasn't classified these bugs, so "Xen's classification" would claim a decision the project didn't make. Applied in the three READMEs that carry the sentence. |

## Reader, answer 5

| Question | Outcome |
|---|---|
| What supports "The effect on the next qube doesn't depend on the device"? | Fixed: the sentence now says it comes from source reading ("By source reading, the `-ENODATA` effect on the next qube doesn't depend on the device."). Only one device was tested, as the same list says. |
| "All eleven defects are in both ..." | See the rejected cut above. |
| Observed change of the remapping entry versus predicted loss of interrupts | The 01 README already separates them ("By the VT-d rules, the hardware will then reject ... The runs didn't check interrupt delivery."). Fixed on the notes page, where the corrections list now says that for 01 the overwritten entry makes another device lose its interrupts by the VT-d rules. |

## Reader, answer 6

The skimmed sentences are the scope line, the verifier's verdict, the setup lines, the notes on replaced names in the logs and the disclosure. All are kept, for the reasons given in round-1/RESPONSES.md: the brief asks for the verifier's verdict, the setup with versions and the KSM state, and a reader of the logs needs to know which lines were changed.

## Reader, answer 7

There is no "Testing and verification" fold because these are tracker pages, not a PR or an issue.
