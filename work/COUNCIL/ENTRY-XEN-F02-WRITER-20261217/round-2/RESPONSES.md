# ENTRY-XEN-F02-WRITER-20261217, round 2 (prose: tracker note and proof page): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra for both cut passes and both reader tests. Result: clean (0 open reader points). Each cut is accepted or rejected below. Rejected cuts keep the round-2 input text. The new edits (the watch-quota sentences, "other qubes" in both leads, the limitation bullet, the critic row of the model table, one double space) go through round 3, so the final texts are a reviewed round's artifacts.

## Tracker note: cuts

1. Lead, "A qube learns both the shutdown time and the domid." Rejected. It drops who (any qube), whom (the other qubes) and where (R4.4 development builds), and a disposable isn't shut down: dom0 kills it (`DispVM.cleanup()` calls `self.kill()`). Kept the input lead, narrowed in round 3 from "each other qube" to "other qubes" (reader point 5 of the proof page).
2. "This is a privacy and design question for R4.4 (`bug:low`). No security impact was shown." Accepted.
3. "It stays in this tracker. Nothing was sent to Xen or Qubes OS." Accepted, then the first sentence deleted (reader answer 6).
4. "received shutdown events naming each domid". Rejected: the disposable's event came at destruction, not shutdown (`logs/r44-live-run.log`: one `@releaseDomain/6` event; dom0 kills disposables).
5. "The nested VM ran 4.4.1 (Rdevel)." Rejected together with 4: after the input sentence "On a live R4.4 system", "The nested VM" has no antecedent.
6. Cover-letter sentence merged. Accepted.
7. Delete "The data is lifecycle metadata." Rejected: the next sentence says "Xen called it", and "it" refers to the data.
8. "If reclassified as `sec`, report it to QubesOS/qubes-issues, not the Xen security team. Qubes maintainers decide ...". Accepted.
9. "That problem requires domid reuse, which patch 1011 prevents." Accepted.
10. "With `n0`, those watches get no events, as on R4.3." Accepted.
11. Evidence sentence merged. Accepted, with the two possessives ("each step's", "both runs' ") written as "of" phrases (W12), reviewed in round 3.

## Tracker note: reader

- Answer 6, sentences to skip. Deleted: "It stays in this tracker." and "A search on 17 December 2026 found no XSA ...": the lane's duplicate-check log holds that, and any later submission must check again. Kept, because each holds a fact the note needs: "Nothing was sent to Xen or Qubes OS." (the submission status); "The nested VM ran 4.4.1 (Rdevel)." and the package sentence (the build tested and the nested limit; now "The system ran 4.4.1 (Rdevel) in a nested VM."); the depth-feature quote (the evidence that upstream meant per-domain death events, which refutes the routing judge's premise); "That lowers the priority, not the kind." (without it, the release status would read as a reason for the kind, which the title-suffix rule rules out); "If reclassified as `sec`, report it to QubesOS/qubes-issues ..." (the venue, after the routing judge's mail proposal).
- Answer 5, whether libvchan and the stubdomain proxy still handle peer shutdown without the events: on R4.3 those watches never received events either, and both work there; the note says `n0` brings back that behaviour and that only qrexec was checked at run time. No change.
- Answer 7, no Testing and verification section: the note isn't a PR; its Evidence section names the proof page, which holds the runs. No change.

## Proof page: cuts

1. Lead, "Without root, a qube can learn the domain ID (domid) and shutdown time of every other qube, including disposables, from xenstore watch events." Rejected: it drops the release scope (R4.4 development builds), "every other qube" overstates a watch range (the reader's own answer 5), and the disposable wasn't shut down. Kept the input lead, narrowed to "other qubes" in round 3.
2. "Upstream Xen 4.22 deliberately lets every domain read `@releaseDomain` and receive its watch events." Accepted.
3. "Qubes OS maintainers must decide ...". Rejected: our page can't oblige the maintainers; the input sentence states whose decision it is.
4. Column "Events on other qubes' shutdown". Rejected: the disposable's event came at destruction.
5. "`r32757` grants read access to `DOMID_ANY` (32757)." Accepted.
6. "The watcher ran as `user` in `untrusted` (domid 10) ([logs/...])". Rejected: two parentheticals in one sentence (S11).
7. "The watcher and dom0 use separate clocks." Accepted.
8. "When domid 416 shut down, the watcher got no event." Accepted.
9. Delete "It doesn't need it." Accepted (the double space it left is removed in round 3).
10. "The series' cover letter," Rejected: the section never named the series, and "that made the change" ties it to the behaviour.
11. "Xen 4.22.0 still documents these events as restricted ...". Accepted.
12. "KSM doesn't affect which domains receive watch events." Accepted.
13. Delete "Any data other than domids and times." Accepted: the second paragraph says it.
14. "A rebuilt package. dom0 changed the permission at run time." Accepted.
15. "What someone can infer from the times in practice." Accepted.
16. "Counts come from completed assistant messages in the session transcripts." Accepted.

## Proof page: reader

- Answer 6, sentences to skip. All kept, each holds a needed fact: the commit sentence (the cause pointer), the KSM sentence (the user's rule that every proof states the KSM state; it also covers the host of the nested VM, whose KSM state the log doesn't record), the three sentences on the two edits to the copied logs (provenance of the evidence), and the count method (the re-verification's own summary counted its messages differently).
- Answer 5, "every other qube" and the watch range: accepted. Round 3 narrows both leads to "other qubes", adds that xenstored allows 128 watches per domain by default (`tools/xenstored/domain.c` line 97 in 4.22.0) and that the qube's kernel holds some of them, and adds a limitation bullet for a watcher that moves its range forward. Receipt time versus shutdown time: the page already says the watcher and dom0 use separate clocks, and the times are those the watcher logged.
- Answer 4, whether Qubes gives up a function by restoring `n0`: that function needs domid reuse, which patch 1011 prevents (tracker note). No change to the proof page.
- Answer 7, no Testing and verification fold: the proof page is the testing record. No change.

Visible words (style-check): the note had 682 before this round and 636 after the accepted cuts, the deletions and the round-3 edits; the proof page 1,536 and 1,509.
