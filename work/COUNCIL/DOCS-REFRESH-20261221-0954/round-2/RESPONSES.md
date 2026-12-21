# DOCS-REFRESH-20261221-0954, round 2: answers

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. `git diff --shortstat`: round 2 artifact 10 files, 74 insertions, 33 deletions; round 3 artifact in round-3/.

## Cuts

1. README lead, "The audit filed seven Qubes issues for bugs in Xen and the Linux disk frontend.": accepted.
2. README #11435 row, "The path differs from rank 1.": accepted.
3. README #11437 row, "The host crashed on upstream Xen. Qubes OS wasn't tested.": accepted.
4. README #11433 row, "Denial of service shown on an upstream Xen release build under KVM.": accepted with one word, "Denial of service only, shown on ...", so the fragment can't read as "denial of service was shown".
5. README, "The team hadn't answered the 2 December report or the 10 December follow-up.": accepted.
6. README, Windows driver sentences: accepted for the first ("The driver in 4.3.0-1 (`current-testing`) leaked memory in the test."). In the second I kept "has the same flaw in its source" instead of "the same source flaw", which stacks three nouns and reads as a flaw in the source package.
7. Advisory 37 Upstream table, "Filed on 21 December: [QubesOS/qubes-issues#11437][i11437] (`sec:mid`), with a [proof page][proof-qi4].": accepted.
8. Advisory 77, "Our [comment][c] has the Intel results.": accepted.
9. Advisory 77, "the audit added the AMD results and proposal to the issue description": accepted with "that proposal" kept, because the previous sentence names the proposal and the bare noun loses the link.
10. UPSTREAM-STATUS ioreq row, "We reported it to the Xen security team on 2 December, followed up on 10 December and asked on 21 December if an advisory was planned.": accepted.
11. UPSTREAM-STATUS gnttab row, "On 21 December we opened a Qubes issue (`bug:low`).": accepted.

## Reader

- Answers 1 to 4 match the intent. No edit.
- Answer 5, advisory 37's "State on 17 December 2026" heading: changed to "State on 21 December 2026", and the page's Status row from 18 to 21 December. Every row of both tables was re-checked: #11354 and qubes-vmm-xen#226 are open and unchanged since 16 December (snapshot 09:48 UTC, and neither appears in the GitHub searches since 04:10 UTC). The interrupt bug had no reply on either channel by 21 December (the #11437 body), and the GRUB and "the rest" rows claim no state that changed.
- Answer 5, the two ioreq rows: accepted. The Not rated row of #11435 now says "It takes a different path from the High ioreq row above, and the patch for that one doesn't fix it." Source: the proof page proofs/xenproject__xen__ioreq-alloc-pages-free-gfn ("This path is independent of QubesOS/qubes-issues#11325 ... and remains unfixed even with the #11325 patch applied").
- Answer 5, dates, links and version claims: every date, issue number and upstream state comes from the posted texts (their sha256 match the done notes) and the sources in NOTES.md. No edit.
- Answer 5, the unchanged total of 104: intentional. The seven issues add Qubes reports to findings the page already counts (four rows), or concern bugs that aren't security findings and have no row (#11434 and #11436, both `bug:low`, neither a Xen security report). No edit.
- Answer 6, skimmed sentences:
  - "Eleven more GitHub checks followed, the last on 21 December at 10:30 UTC.": kept. It tells the reader how current the page is, which the previous sentence's 18 December date alone would understate.
  - "The team had answered neither earlier mail." (00a history): kept. It is the one fact of the 21 December mail a reader needs.
  - "A source check found no fix in Xen." (00a history): deleted. The "What to do" paragraph and the status row already give the 21 December source check.
  - "The team hadn't answered the first two when the third went out." (folder 01 index): kept, for the same reason as the 00a line.
  - The model lines on advisories 37, 48 and 77: kept, because each page names the models of each of its steps (AGENTS.md model disclosure).
- Answer 7: not applicable to tracker pages; the checks are in the lane's SUMMARY.md.
