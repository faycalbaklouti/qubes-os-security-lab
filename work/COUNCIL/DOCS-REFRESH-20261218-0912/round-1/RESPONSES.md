# DOCS-REFRESH-20261218-0912, round 1: responses

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. `git diff --shortstat` before and after this round: 42 files changed, 244 insertions(+), 106 deletions(-), both times; the edits replace words inside changed lines.

Rule used for every cut: a sentence this patch doesn't change keeps the wording that earlier councils cleared (the delta rule of the earlier status lanes). A cut is taken when it shortens a changed sentence without losing a fact, an agent, an antecedent or a source, and without making a fragment or a stack of four nouns (D0 S10).

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "Qubes security bulletins fixed ranks 3, 4, 9 and 10." | Rejected. The sentence shape is the existing one, and only its numbers changed. The cut makes the bulletins the fixer instead of Qubes. |
| 2 | "the vCPU time area race fixed by patch `11327-02`" (README) | Rejected: a stack of four nouns (S10), and it drops "of this repository", which says whose patch it is. |
| 3 | Split the XSA-552 sentence | Accepted with a change: split into two sentences, keeping "about the race" so the reader knows which claim stays retracted. Applied in SECURITY.md too. |
| 4 | Drop "as the bulletins explain" | Rejected: it names the source of the statement, as the sentence did before ("as QSB-127 and QSB-128 explain"). |
| 5 | Coverage-page sentence rewritten | Rejected: unchanged sentence. |
| 6 | "Dom0 now verifies updates using only enabled repositories' keys." | Rejected: unchanged sentence. |
| 7 | "... and is considering an R4.3 backport after more testing in `main`." | Accepted. It matches marmarek's "I consider backporting this commit to R4.3 too at some point". |
| 8 | "the vCPU time area race fixed by patch `11327-02`" (SECURITY.md) | Rejected, as 2. |
| 9 | "Filed on 12 December with a link to the patch." | Rejected: a fragment, and "as an issue" sets it apart from the pull request in the next sentence. |
| 10 | "as PR" | Rejected: the page spells out "pull request". |
| 11 | "Neither had a maintainer reply as of 18 December 2026." | Rejected: "Neither" would point back over a sentence about the test runs (W7), so the nouns stay. |
| 12 | "Reported to the Xen security team on 17 December 2026. No reply yet." | Rejected: fragments, and the next sentence's "It" needs "The bug report" as its subject. |
| 13 | "with no reply yet." | Rejected: the same phrase ends the report sentence on seven community pages, and they stay consistent. |
| 14 | "Reviewers lowered the rating ..." | Rejected: "A priority review" names the step that lowered it. |
| 15 | "Fix status checked 18 December 2026." | Rejected: a fragment; the page's sentence kept its form, with only the date changed. |
| 16 | "All 66 older reports link to checks ..." | Rejected: unchanged sentence. |
| 17 | "On 18 December 2026 the default dom0 repository, `current`, had" | Accepted. |
| 18 | "You can't safely test the memory bug ..." | Rejected: unchanged sentence. |
| 19 | "refuses the option in both the backend and client. No review yet." | Accepted with a change: "refuses the option in both the backend and the client. It has no review yet." (no fragment). |
| 20 | "The package is in R4.4 development testing. No R4.3 package yet." | Rejected: a fragment; the wording follows the status page. |
| 21 | "Only a thin band of the qube's color remains at the top." | Rejected: unchanged sentence. |
| 22 | "The block prints dom0's default. Dom0 is the default interface qube." | Rejected: unchanged sentence, and the cut loses "unless you use another one". |
| 23 | Delete "Version 4.3.20 doesn't have the fix." | Accepted: the section's first paragraph already says that 4.3.20 doesn't fix it. |
| 24 | "Then restore the original values in dom0 using the check's output." | Rejected: unchanged sentence. |
| 25 | "The same test plan ran on ... a virtualized R4.4 development build." | Accepted with a change: "a virtualized R4.4 development build" taken; "A fixed test plan" stays, because the plan's rules were fixed before the runs, which matters for the verdicts. |
| 26 | "The qubes-mcp 1.2.0 audit found three low-rated security issues ..." | Rejected: unchanged sentence. |
| 27 | Delete the fwupd sentences of the exp-u48 intro | Accepted with a change: the intro keeps one sentence with the pull request, "The fwupd fix went out as the pull request fwupd/fwupd#11617 on 17 December 2026." The reason for filing no issue stays in the table row. |
| 28 | "Xen classifies both as security issues." | Rejected: unchanged sentence. |
| 29 | "Both reports went to Xen's security team ..." | Accepted with a change: "Both reports went to the Xen security team ..." (no possessive on the project). |
| 30 | "At review time, its cost was unknown on AMD ..." | Rejected: "unmeasured" is the exact word; the AMD cost record uses it too. |

## Reader

| Answer | Outcome |
|---|---|
| 1 to 4 | Summaries; they match the intent of the patch. No change. |
| 5, QSB-132 and a separate GUI domain | Checked against the bulletin: QSB-132's Patching section lists only "For Qubes 4.3, in dom0: qubes-gui-daemon package, version 4.3.21". The README says "QSB-132 names `qubes-gui-daemon` 4.3.21 for dom0", and WORKAROUNDS "4.3.21 in dom0". No change. |
| 5, which fix the HVM proof tested | Accepted: the 1c row now ends "On 16 December marmarek asked for a fix in libxl and the stubdomain instead of this one", so "it" in the proof sentence is the tested first fix. |
| 5, gRPC finding needs a non-default setup; SSH test stopped at the transport | Accepted for gRPC: the folder 04 row now starts "In a non-default setup, a listed RemoteVM caller can ...", from advisory 06 ("The defaults have neither"). The SSH row already says "up to the transport". |
| 6, skimmed sentences | The three sentences on the 13 findings became one: "That day the audit reported 12 more findings to community projects, the Xen and SecureDrop security teams, the SeaBIOS list and the igb maintainers" (the thirteenth is the #6768 comment in the table row above). Kept, with reasons: the 18 December intro sentence (the 15 and 16 December entries open the same way, and it says 77 isn't new); the "nine more reports" sentence (it corrects the 16 December count); "Three of the pages are about qubes-mcp, version 1.2.0" (the only place that names the audited version); the 15 December qubes-mcp state sentence (unchanged); the second-model sentence of exp-u36 (it gives the evidence tier of the verdicts). |
| 7, no Testing and verification section | Not applicable: these are tracker pages, not a pull request. |
