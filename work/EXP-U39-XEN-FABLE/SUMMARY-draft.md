# EXP-U39-XEN-FABLE: the EXP-U39 Xen MSI, MSI-X and IOMMU bugs under Xen's own policy

Three of the seven bugs are security issues under Xen's own rules, and each one now has a patchless bug report for xen-devel with security@xenproject.org in Cc, a publish-ready proof folder and a judge-queue item:

- 08: an HVM guest can crash the host by racing reads of its MSI-X table with MSI-X disable.
- 02: a guest that enables MSI while an MSI-X vector is mapped leaves the device without MSI-X for the next guest.
- 09: after a forced PCI detach, the old guest can read and set the MSI-X mask bits of the new owner.

The other four (01, 03, 04, 05) need the privileges of a device model over its own guest, which Xen's `AGENTS.md` 5.1 names as an ordinary bug. They stay in our tracker; 04 didn't reproduce in this lab.

STATUS_LINE_PLACEHOLDER

## Result

| Bug | Under Xen's policy | Shipped 4.19.6-7 | Only its change | Change reverted | Report | Queue item |
|---|---|---|---|---|---|---|
| 08 descriptor freed while walked | security, sec:mid | crash, 3 of 3 runs (15, 143, 675 s) | FIX08_RESULT | crash after 38 s | `mails/mail-08-msix-desc-free-race.txt` | `EXP-U39-XEN-FABLE-mail-08` |
| 02 MSI enable during MSI-X use | security, sec:low | next guest gets no MSI-X (control works) | next guest works | next guest gets no MSI-X | `mails/mail-02-msi-enable-breaks-msix.txt` | `EXP-U39-XEN-FABLE-mail-02` |
| 09 stale MSI-X table entry | security, sec:low | old guest masks dom0's vector, tablet not seen | stale write doesn't reach dom0 | masking again | `mails/mail-09-msix-stale-entry.txt` | `EXP-U39-XEN-FABLE-mail-09` |
| 01 VT-d multi-vector IRTE | ordinary bug (step 1) | dom0's AHCI entry overwritten | (all-seven build) kept | overwritten | none | none |
| 03 MULTI_MSI explicit pirq | ordinary bug (step 1) | crash | (all-seven build) `-EDOM` | crash | none | none |
| 04 MSI bind on a GSI pirq | ordinary bug (step 1) | not reproduced (`-EBUSY`) | - | not reproduced | none | none |
| 05 msixtbl on MSI-only device | ordinary bug (step 1) | crash | (all-seven build) `-EINVAL` | crash | none | none |

The details are in CLASSIFY.md (policy quotes with line numbers at staging `217b999d4264`, both questions per bug, code and versions, the duplicate search) and PLAN.md (route, form, questions, subjects, recipients, decisions after each council round).

## Decisions for the orchestrator

1. Route. The reports go to xen-devel with Cc security@xenproject.org, as the orchestrator set on 15 Dec. Xen's `AGENTS.md` rule 1 asks for security@ alone, and the lane XEN-KITS-PUBLIC chose security@ alone after its council. Every council round's GPT critic held that conflict as blocking, and it stays an owner decision. To switch to security@ alone, change the header block and replace the sentence that says where the report and logs are public with one that says they are public and that the security team may post or forward the report.
2. Sender. Xen's `AGENTS.md` rule 2 wants a human sender; the owner's rule is that all work stays AI-done and disclosed. Each report says so in one sentence.
3. Stub domain bugs. This lane reads `AGENTS.md` 313-317 as naming 01, 03, 04 and 05 ordinary bugs; XEN-KITS-PUBLIC reads the same texts as "security, step 1 disputed" for its ioreq kit. If Xen answers the ioreq report that a compromised stub domain is in scope, 01, 03 and 05 become reports (04 needs a reproduction first).
4. Hold on non-security Xen reports. Xen's `AGENTS.md` 5.5 asks for ordinary bugs to be reported in public on xen-devel, and Stefano Stabellini called patchless bug reports "very welcome" (msg01088). Our hold is the owner's decision of 14 Dec. If it is lifted for patchless reports, 01, 03 and 05 are ready as ordinary reports from this lane's logs.
5. EXP-U55-ver's two items (`EXP-U55-ver-xen-msix-desc-free-race`, `EXP-U55-ver-xen-msix-stale-entry`, in `items/` and `held/`) are replaced by this lane's 08 and 09 items and should not be sent. Their runs are folded into the proof folders here.
6. The first record of 08 is tracker commit `d43756b8684e` (5 Dec, patch 0013, lane H3-xen-boundary). That lane's summary doesn't name the model that found it; the judge should take it from that lane's transcript for the model line.

## Duplicates

None. Checked on 15 Dec 15:00 UTC: xen.git `staging` and `master` `217b999d4264`, `stable-4.19` to `stable-4.22` (no change to the files involved since `3ddf525d3708`), the XSA list up to XSA-551 (including XSA-533, 534 and 536-541, released at 12:00 UTC), the xen-devel December index up to msg01163, `tracker/docs/submissions.md`, ACTIONS.md and every JUDGE-QUEUE dir. The judge should repeat the XSA and xen-devel check right before sending.

## Council record

COUNCIL_TABLE_PLACEHOLDER

## Models, by step

From the transcripts (assistant messages per model):

- Finding: the finder lane EXP-U39 ran on Gemini 4 Neon (498 turns), Gemini 4 Carbon (112), Claude Opus 5.5 (66) and Claude Fable 5.2 (15); its `findings.json` also lists Kimi K3.1 as configured, with no turn in the transcript count. EXP-U55 (08 and 09 again) ran on Gemini 4 Neon (885 of 885). The cross-domain effect of 02 was found in this lane by Claude Opus 5.5, after Gemini 4 Neon pointed at the `used_entries` path in plan round 1.
- Verification: EXP-U39-ver (Claude Opus 5.5, with Claude Fable 5.2 before it declined; GPT 6.3 Astra ran 20 turns with no verdict), EXP-U55-ver (Claude Opus 5.5, 295 of 295), and this lane (Claude Opus 5.5, 274 answered turns over all attempts; Claude Fable 5.2, 24 turns in the first three attempts). Claude Fable 5.1 never answered here.
- Tests, lab work and the internal test changes: Claude Opus 5.5.
- Texts (the three reports, the proof READMEs, CLASSIFY.md, PLAN.md, the RESPONSES files and this summary): Claude Opus 5.5, the writer while Claude Fable 5.2 access is constrained.
- Review: the council critics GPT 6.3 Astra and Gemini 4 Neon, with Gemini 4 Carbon answering part of one plan critique.

## Style check answers

- Each report: `style-check --kind mail --repo xen-project/xen` gives 0 failures. The S6 warning on the `Models used:` line stays, because the disclosure rule wants that line in one piece. The 08 report also has S11 warnings on verbatim Xen console lines, which can't be reworded.
- Each proof README: `style-check --kind issue` gives 0 failures and 0 warnings.

## Proof folders for publication

Under `R/EXP-U39-XEN-FABLE/proof-for-publish/`, each with a README written by Claude Opus 5.5, logs, the reproducer source and scripts, scrubbed of lab host names, lab paths, lane IDs and addresses:

- `xenproject__xen__msix-desc-free-race/` (08; replaces EXP-U55-ver's folder of the same name)
- `xenproject__xen__msi-enable-breaks-msix-for-next-owner/` (02)
- `xenproject__xen__msix-stale-entry-after-forced-detach/` (09; replaces EXP-U55-ver's folder of the same name)

Publish each folder before its mail goes out and put the README permalink in place of `PROOF_URL`.

## Lab

LAB_PLACEHOLDER
