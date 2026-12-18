# DOCS-PROOFS-06-A2, council round 3: responses

Round 3 (prose, the exact `docs.patch` after the round-2 edits, sha256 `e8627ad790d14b2e00f281322e83ded91d70726d31624bc22df59911b3482186`, author Claude Opus 5.5) was clean. GPT 6.3 Astra made 44 cuts, 43 of which the script placed, and its reader test restated the lead with 0 open points.

This was the last round the brief allows. Any edit after it would go out without a review by another model family, so the delivered `docs.patch` is byte-identical to the round-3 input. I applied a round-3 point only if it showed a factual error or something that would mislead a reader, and none did. The cuts are optional wording changes and stay unapplied. The answers below cover the points that touch facts. The DOCS-REFRESH lane can take up the rest.

## Cuts that touch a fact

- gentoo #41 lead. The critic said "The eclass change of this version made the tag check of the overlay refuse tags that point at an older signed release, and the stock check accepted such a tag" could be read as claiming a stock run of the moved signed tag. The sentence is accurate. "Such a tag" is singular, and the stock check did accept one: case B, the unsigned tag `v4.99.0` on the signed `v4.2.26` commit, `rc=0` in the Part 1 log. The next paragraph says that the moved tag ran on stock only in the later record, and the table row for case C says "not in the log for stock". Kept.
- device rules, "The commits in `patches/` fix the cases above." The critic offered a version without the claim. The claim is checked: five commits fix the seven table rows, with `0001` fixing the first two rows and `0002` the two read-only rows (the patch subjects). Kept.
- vchan #49, "The audit already had a kernel patch for this ioctl" (the critic's version: "A second kernel patch ... was written"). The critic's wording would change the fact, so it was not taken.
- r43 LVM, delete "A default install is not affected.". It states the precondition in the record's own words, so it stays.

## Reader points

- Question 5, the #366 title ("describes the PR generally, although this run covered the menu change before the notification fixes were added"). The titles follow one rule. A page whose PR now holds a different change carries a label: "earlier version" on qubesdb #89 and vchan #49, "earlier three-commit version" on gentoo #41, "first head" on Wayland #1, "first commit" on gui-daemon #190. A page whose later revisions keep the same fix says "with the PR". #366 is in the second group. `366-r2/README.md` says "The production code is the same as in the PR's first version", and head `950cf747` adds the notification escaping on top. So "with the PR, a USB device name no longer restyles the devices menu" holds for the current head too, and the second paragraph names the covered head and links `366-r4` for the notifications. Kept.
- Question 5, check that revision links resolve and commits match. `render_md.py --check` reports 0 broken links or anchors on all 26 pages. Every head in the pages matches the GitHub snapshot of 18 Dec 04:40 UTC, and #363 matches the GitHub API (merged on 17 Dec).
- Answer 6, the skimmed sentences. They repeat across pages because each page stands alone: readers arrive at one page from an upstream link. They carry facts each page needs. One is the KSM state, which every proof must state under the workspace rules. Others are the unit-test counts, the lint result and the trees the tests ran on. "Written with AI assistance." always stays. Kept.
- Answer 7. These are proof pages, not PR bodies, so the "Testing and verification" spoiler rule doesn't apply to them.
