# Responses, round 2 (cut by GPT 6.3 Astra, reader GPT 6.3 Astra; RESULT clean)

Both readers restated what each page is about, so the round is clean and the council ends here. The cut texts are
the published pages, with only the restorations and deletions the council's next step allows, listed below.

## Audit notes (15 cuts applied)

Accepted: 14 of 15. Restored: "Not shown." at the start of the correction-table row on offset wrapping. It is the
verdict on a downgraded claim, which the page exists to state.

Scope kept within the evidence: the lead's "The kernel on `main`, 6.18.62, answered them too" now reads "Linux
6.18.62, the kernel of `main`, answered them too in an R4.3 test build". The reader asked (answer 5) for the lead to
tell testing that kernel version apart from testing the `main` package.

Wording repairs from the cuts: "it is at" got its noun back ("the repository is at"); "The source confirms no limit"
reads "The source has no limit" (the cut wording can be read as the opposite); one sentence that joined what the
commit message says with what the XSA table and qubes-linux-kernel show is split in two, so each fact has its own
source. Line wraps that the cuts left were tidied, with no change to the rendered text.

Reader answer 6, deleted: the CVE-2024-43883 note in finding 2 (the kernel section names it as reachable and
unexamined); "The parameter came with the update to Linux 6.18.62, commit `75aa467`" (the README keeps it); the
memory sizes of the stubdomains, with the now unused `[bm]` link; "Later source checks confirmed some of the items,
as noted" (each subsection says which items).

Reader answer 6, kept: "Later source checks identified the remaining versions and commits" (the How list names every
check); "The test did show that the net qube can make the stubdomain strip more than eight tags" (what the test
showed); the full-kernel counts (used by the next item); the first-pass coverage limit on the 99 fixes without a
CVE; the model line.

Reader answer 5, "whether the USB detach problem occurs with the shipped kernel": added to Not assessed, "USB attach
and detach with the shipped package. The regression checks ran only with the 6.6.164 build." This is the case a
reader would assume was tested.

## Proof README (20 cuts applied)

Accepted: all 20. Wording repairs: "These are single-run times" reads "The times in these logs are from single runs"
(the cut left "These" without an antecedent); "The exact time is unknown" reads "When the device went away is
unknown"; the commit-message sentence is split like the one in the audit notes.

Reader answer 6, deleted: "The other bare-metal results come from before the error." Kept: the link to the audit
notes (the verdicts); the replacement and "as recorded" sentences (the byte-identity claim of the proof folder rests
on them); "When the device went away is unknown" (the limit of the boot-window observation); "Hashes identify
upstream commits" (round 3 of FINDINGS-EXP-U31 asked to tell upstream and stable IDs apart); the model line and the
disclosure.

Reader answer 5: USB detach with the shipped package is added to Not tested, as above. The privcmd question is
answered by the sentence added in round 1. The 41-minute delay stays listed as unexplained.
