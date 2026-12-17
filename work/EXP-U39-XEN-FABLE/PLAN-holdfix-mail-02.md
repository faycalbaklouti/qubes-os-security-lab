# Hold fix for EXP-U39-XEN-FABLE-mail-02 (17 Dec 2026)

## Problem

The pre-judge held the report only because of the 15 Dec pause on new submissions. The orchestrator released it on 17 Dec at 01:09 UTC (ORCHESTRATOR-DECISIONS.md) and asked for two checks before sending: the XSA list again, and the security call against the mail text. Both checks are done below. They found one wrong fact in the text: the `Models used:` line says Gemini 4 Neon and Gemini 4 Carbon reviewed the text and GPT 6.3 Astra the plan. But in the council record GPT 6.3 Astra also gave a valid review of the text (mail round 6), and Gemini 4 Neon one of the plan (plan round 1).

## Checks done on 17 Dec, 01:20 to 01:45 UTC

- XSA list: XSA-552 of 15 Dec (a vCPU time area race) is still the newest advisory, as in the judge's check of 16 Dec. The index table has 551 rows, and one of them is the header. None of the 550 advisories covers an MSI enable during MSI-X use.
- Duplicates: in the xen-devel December index, none of the 120 messages after msg01164 (our last check) reports MSI or MSI-X trouble. The nearest is msg01169, an AMD IOMMU patch for MSI remapping entries, which is unrelated. tracker docs/submissions.md has no Xen MSI item, and the judge queue holds only our own items plus EXP-U55-ver's items for 08 and 09.
- Code: staging is at bc0508cfb96d. msi.c and irq.c there are byte-identical to 217b999d4264, the commit the mail cites, so every line number in the mail still holds. stable-4.19 to stable-4.22 have no MSI commits since 14 Dec. AGENTS.md and SUPPORT.md haven't changed since 217b999d4264.
- Security call: sec:low stands. Under Xen's AGENTS.md 5.1 the attacker is the kernel of an unprivileged HVM guest acting through an emulated device (lines 297-300), and the effect is denial of service of another domain (342-344). The priority is low because the attack needs a passed-through device with both MSI and MSI-X, which then has to go to another HVM guest. dom0 as the next owner wasn't affected, and rebinding to pciback recovers the device. The first two paragraphs of the mail name the attacker and what it controls, the boundary ("one guest denied service to another domain") and the precondition. The third says what was shown, on which build. So the text and the tag agree.
- Claims against the proof page (tracker commit 61ee5d9cdb4b): every log line the mail quotes is in the published logs. The results, the setup and the code history the mail gives are all on the page.

## Options

A. Leave the text as it is and record the checks in the item. No new council round, but the disclosure keeps understating GPT 6.3 Astra's review of the text. That goes against the user's rule to disclose fully which models did each step.

B. Change only the review part of the model line to "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon". That is the wording of our 08 and 09 reports to the same list. It needs one prose round (cut-only, with the reader test) on the whole mail, with the title as its own artifact. Then `style-check --kind mail --repo xen-project/xen --title "<Subject>"` runs on the final file, and the item records its new SHA-256, since the pre-judge's hash no longer matches.

C. Replace the two disclosure lines with the one-sentence form and move the model list to the proof page. The proof page would then need republishing under a new permalink, and the mail's link would change. The one-sentence rule names issues and PRs, and the mail items queued on 16 Dec (EXP-U35-F07-MAIL, MAIL-STEFANO-XEN) keep the `Models used:` line.

## Trade-offs and preference

For reports like this one, the Xen side asked for bug reports "ideally with a short description and a reproducer" (Stefano Stabellini, msg01088). Xen's AGENTS.md and the repository guide cover AI attribution in patches, not how a bug report names models, so the line follows our own rule. B fixes the one wrong fact with the smallest change. It keeps the form of our other two Xen reports and doesn't touch the proof link or any fact. C changes more than the error needs, and A leaves the error in place. Choose B.

The cut pass of the prose round may propose cuts. A cut is taken only if it keeps the required facts and every qualification and test limit. The required facts are the security grounds, the reproducer asked for in msg01088, the proof link, the recipients and the disclosure lines. The qualifications and limits are words such as "By reading", "By reading only", "probably" and "I ran only 4.19.6", plus the nested-lab setup. A cut that drops one is reversed, with the reason in round 2's RESPONSES.md.

## Not in this plan

The route (xen-devel, with security@xenproject.org in Cc) and the recipients are the orchestrator's recorded decision of 15 Dec. They were confirmed again at the release on 17 Dec.

## Decision after round 1

Council EXP-U39-XEN-FABLE-mail-02-holdfix round 1 (GPT 6.3 Astra, 2 blocking points, choice B) is answered in its RESPONSES.md. Both blocking points are now in this plan: the final style check with the new SHA-256, and cuts that keep qualifications and test limits. Option B goes ahead. Round 2 is the prose round on the edited mail, with the title as its own artifact.
