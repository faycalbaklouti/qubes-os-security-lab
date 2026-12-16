# FINDINGS-EXP-U55 council round 2: responses

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 blocking points.

## Cuts

58 of the 61 cuts were applied as given. Each was checked against the raw logs, and none of the applied ones makes a claim wrong. Three were changed or not applied, because they removed or distorted a required fact:

- Cut 25 ("Xen classifies both as security issues."): rejected as worded. The reports aren't sent, so Xen hasn't classified anything; the reader raised the same point in answer 5. The sentence is now "The security rules of the Xen Project count both as security issues." The second half of the cut ("Both Xen reports are written without patches and remain unsent.") was applied.
- Cut 49 (delete the first sentence of the stale-entry proof README): rejected. It is the lead of the page and the claim the proof makes. Without it the page opens with a command and an undefined "the guest", and style-check warns about the lead.
- Cut 50 ("Xen treats interference with another domain's interrupts as a security issue."): rejected, for the same reason as cut 25. The original sentence, "Under the security rules of the Xen Project this is a guest acting on the interrupts of another domain.", stays.

Two facts that applied cuts had weakened were restored:

- Cut 23 dropped "With it" from the fix result in advisory 86, so the sentence no longer said that the result was with the prototype fix. It now reads "With this fix, the second guest was unaffected in both debug and release builds."
- Cut 20 dropped "In the test," from the Impact section of advisory 86, after cut 19 had deleted the sentence before it. Without it, the tablet observation reads like a general claim. "In the test," is back.

Two follow-on fixes for style-check warnings that the cuts caused:

- Deleting "These are the first-pass runs." left the stale-entry source-build README opening with `xl pci-detach -f` (lead warning). The lead now says "after a forced detach", and the command stays in the Results paragraph.
- Cut 47 merged the log notes into a sentence with three identifiers (W11). It is now split into two sentences.

## Reader, answer 5

1. Release builds with the prototype fix completed only 2 of 3 and 1 of 3 boot cycles, with no baseline. Already in the text since round 1: "No build without the fix ran this check." The tables say exactly what the logs show for the failed cycles (no guest output, or no ping result within 60 seconds), and the pages give no cause.
2. Does the stale-entry prototype do everything the proof says a fix must do? No, and the text now says so. The prototype patch (`0010`) only drops the table entries on deassign and adds the owner check to the lookup. It leaves the old owner's vectors on the device. Both the source-build README and advisory 86 now say "It leaves the vectors of the old owner on the device." The proof README also overstated what a fix must do ("has to tear down the vectors"). It now follows the verifier's wording: Xen "shouldn't leave the vectors of the old owner on the device. It could refuse the deassignment while vectors are bound, or tear them down."
3. "Xen classifies both as security issues" could be read as an upstream decision. Fixed; see cut 25.

## Reader, answer 6 (sentences skimmed)

Deleted:

- "Qubes OS will get the fix through a Xen update." (advisory 85)
- "Both reproduced on source builds before verification on the shipped hypervisor." (audit notes)
- "Its toolstack, dom0, device model and guest differed." and "The verification ran the shipped binary in a Qubes OS dom0." (audit notes; the How table gives both facts)
- "These are the first-pass runs." / "These runs come from the first pass of the audit." (both source-build READMEs; the titles say "runs on Xen built from source")
- "The suffixes `dbg` and `rel` mean debug and release." (both source-build READMEs)
- "Xen reports describe the fix in words." (both source-build READMEs), and "The patch is unpublished." in the descriptor-race README, whose "Not published" section already lists the patches
- "The Xen hashes in the logs (`xen_sha256`) are those of the lab builds." (both source-build READMEs)

Kept, with the reason:

- "See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes]." (both advisories): it is the only link from the advisories to the audit notes, which hold the corrected claims and the clean results.
- "The first pass mislabeled source builds as shipped." (audit notes): the brief requires the page to say where the verification corrected the first pass, and this bullet is that correction. Its two follow-up sentences were deleted.
- "The patch is unpublished." (stale-entry source-build README): the only place on that page that says so. The round-1 reader asked whether readers can reproduce the prototype results.
- The log notes ("The logs use `<lab>` ..." and "The test guest got a plain name ..."): the published logs differ from the raw logs by these replacements, and a proof page has to say so. The existing proof READMEs of the tracker have the same notes.
- "Written with AI assistance." on every page: required.

## Reader, answer 7

No "Testing and verification" fold: these are tracker pages, not PR descriptions. The tracker's advisories and proof READMEs don't use that fold, and the normal-use results and the split between shipped and source builds are in visible tables and sections of each page.
