# Round 4: responses (author Claude Opus 5.5)

Round 4 judged the combined docs.patch (712 KB) of all 22 pages. GPT 6.3 Astra returned a full critique with 11 blocking and 16 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon both timed out at the tool's 900-second limit without a critique (Neon wrote 1 byte, Carbon only its opening line), so the round is incomplete. Each critic was given about 2.7 MB to read, including a 427 KB copy of the new pages. From round 5 the prose rounds run per batch of pages, each with only that batch's patch, as council items `DOCS-ADV-02-2-A` to `DOCS-ADV-02-2-F`.

`git diff --shortstat` before round 4: 22 files changed, 3668 insertions(+), 828 deletions(-). After the fixes below: see the batch rounds. The diff grew by a few lines only, from restored qualifiers, one new table row and four folds.

Every point was checked against the old page (the - side) and the sources before it was answered.

## Blocking

1. Page 30, "before any guest code can use it". Fixed. The old page says "before userspace runs", and the lead now says that.
2. Page 34, lead conflates the Bisq effect with the other profiles. Fixed. The old page and the 5 December update say that only `40_bisq` leaves `SETCONF DisableNetwork=1` open, while the `.onion` lookups leak with Bisq, Cwtch, Haveno and OnionShare. The lead and Findings row 1 now say so.
3. Page 36, "a rating made before that test". Fixed. No reassessment is recorded after the live test of 14 December (no priority re-judge item for qubes-manager in the judge queue of 15 December). The page now says the tracker has not reassessed the finding, so LOW is still the rating from before the test.
4. Page 37, Records repeat the placement claim without its date, and the lead says "a live system". Fixed. The Fable 5.2 review is of 6 December, and Trace 48 is dated 10 December (header "Date: 2026-12-10", commit `403b958e`). The Records sentence now says the review came before Trace 48, and that Trace 48 ran on upstream Xen under QEMU, not on Qubes OS. The lead now says "a demonstration on a running Qubes OS system".
5. Page 39, "five other Xen driver bugs". Fixed. Patches `0003` to `0007` cover five drivers, and some had two bugs (`gntalloc`, `xen-blkback`). The lead and Findings row 4 now say "bugs in five more Xen drivers". The section heading "Five other Xen driver fixes" stays: there are five patches, and the heading is a link target.
6. Page 41, NitroKey3 sentence reads as an observed unlock. Fixed. The old page has the same claim with the case name `T8b`, one of the `pamtester` cases. The sentence now says the check passed in that case, and that it was a `pamtester` case, not a run of the screen locker.
7. Page 41, LOW-MEDIUM rating of the IPC and app hardening dropped. Fixed. The old classification row says "LOW-MEDIUM IPC/app hardening". The status paragraph and Findings rows 3 and 5 now carry "LOW to MEDIUM".
8. Page 45, `0019` in a row that claims out-of-bounds access. Fixed. `0019` now has its own row: undefined shifts, no out-of-bounds access, no guest reaches it.
9. Page 45, "on qubes without passthrough" dropped from `0014`. Fixed, restored from the old page.
10. Page 45, upstream state dated 15 December for checks of 12 December. Fixed. The three cells now say "Unfixed in upstream `staging` on 12 December". The Qubes package state and the XSA-549 verdict were checked on 15 December and keep that date.
11. Page 27, three checker failures inside a preserved trace. Rejected. The brief for this lane says "fix every FAIL (verbatim blocks are exempt; say so where the checker flags one)", and "every verbatim trace or log block byte for byte (you may fold or move a block, never edit its inside)". The block is the recorded output of the setuid test and the full trace is linked; changing `[M2-01]` would alter evidence. The exemption is stated in CHECKS.md and will be stated in SUMMARY.md, where the judge reads it.

## Non-blocking

1. Page 24, "Such a rule drops UDP packets". Fixed: "UDP packets that carry the header miss such a rule and reach the final drop rule." The old page's own whitelist sentence ("failing to match accept falls through to drop") supports it.
2. Page 25, opening describes the document. Fixed. The lead now opens with the three effects, then says what the page collects.
3. Page 25, "The fixes are patches for upstream." Fixed: "The Findings table lists which fixes were sent upstream and which findings still lack a fix." Finding 3 has no fix (row 3).
4. Page 25, "The records don't say what the restore does after the deletion." Fixed: "The records don't establish the final outcome of the restore." The fold describes the queue draining, not the final outcome.
5. Page 28, exact kernel name. Fixed: `6.18.65-patched` restored.
6. Page 30, log names. Fixed: `guest-sys-net.log` and `guest-sys-usb.log` restored in the verification section, where the sentence is.
7. Page 32, "Three unrelated defects are on this page." Fixed, deleted.
8. Page 36, table cell joins a clause to a noun phrase. Fixed: "In that test dom0 decoded an image from the qube, and one image crashed the Template Manager."
9. Page 37, "Two findings stand out on this page." Fixed, deleted.
10. Page 39, coverage figures in the status paragraph. Fixed. They moved to How it was verified, and the status sentence now gives the reason directly.
11. Page 40, title too long on a phone. Fixed in part. The title drops "through OpenURL and OpenInVM", which the lead names. It keeps the three symptoms, because the plan (version 3) asks for titles that name what is wrong, and "program launches, local privileges and driver bugs" names categories, not effects.
12. Page 40, "worth having" sentence broader than the fixes. Fixed. It now names the three effects the fixes stop: a link or file from another qube starting a program of its choice, a standard account running commands as `SYSTEM` through the tools, and PV drivers that don't check what their backends send.
13. Page 43, "These are fixes for the dom0 desktop." Fixed, deleted. The title says "dom0 desktop".
14. Page 45, "The fixes are still worth having." Fixed by merging it with its reason: "The fixes are still worth having, because a qube that Qubes treats as untrusted ... can stop the whole machine." The brief asks each page to say why it is worth fixing, so the clause stays.
15. Pages 24, 25, 31, 34, 36 and 45, fragment targets replaced by page links. Out of scope for this round, recorded as a follow-up in SUMMARY.md. The target pages (advisory 49, the not-sent accounting, WORKAROUNDS.md) are being rewritten by other lanes, and their anchors will change. A fragment link now would break; the section is named in words instead.
16. Pages 31, 32, 41 and 42, shared reproduce blocks outside the folds. Fixed. On each page, the shared paragraph and command block are now in one fold, "Shared records of both reviews, and how to reproduce them" (or "of the three proofs" and "of both proofs"). The command blocks are byte for byte unchanged (script check).

## Choice

GPT chose option B of the plan, the one the pages follow.
