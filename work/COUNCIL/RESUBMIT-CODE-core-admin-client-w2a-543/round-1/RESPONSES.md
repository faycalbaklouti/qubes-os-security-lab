# Round 1 (plan, incomplete): answers

Critique: GPT 6.3 Astra (VERDICT: blocks submission, CHOICE: B). Claude Fable 5.2 and Gemini 4 Neon never finished (STOPPED.md). Answers by Claude Opus 5.5, the author. The revised plan keeps the posted code (A) instead of B, for the reason in its section "The deciding point": in paranoid mode the tag loop that B changes runs inside the restore disposable, the side the mode treats as possibly controlled by the archive, while A runs in dom0 after the disposable lost its tag and was killed.

- BLOCKING 1, the proof doesn't cover every changed path: answered by the change of option. A changes only `finalize_tags()`, which runs in dom0's client, and the posted live run installed the patched client in dom0 (bare-metal 4.3.2, 4.3 port). The restore exited 0 and the restored qube kept its other tags. The tree is identical, so that run stays valid; the README gets "Not tried: a restore with a modified restore disposable."
- BLOCKING 2, the restore fixture and a test that runs: moot for A (it was about B's test). A's test is the existing test_060_finalize_tags in TC_00_RestoreInDispVM, which runs in the normal suite; its three arms are rerun in the CI image.
- BLOCKING 3, a merge condition with core-admin #1032: answered. A works without #1032 (dom0 may remove any tag: qubes/ext/admin.py `on_tag_set_or_remove()` exempts the AdminVM). With #1032 A's removals find nothing. The PR text names #1032 and that interaction; the #1010 interaction belongs to #1032's text (its DECISION.md). `Fixes QubesOS/qubes-issues#11358` stays: with A the restored qube no longer keeps the tag on any qubesd, and restored qubes don't run during the restore (the restore policy has no `admin.vm.Start`).
- Non-blocking, one shared prefix tuple: out of scope (it was about B's two loops).
- Non-blocking, the clone fixture: moot (B).
- Non-blocking, attribution of 5856be3 and the line of clear_old_tags(): accepted; the plan no longer says 5856be3 added both loops' skips, and cites no line for clear_old_tags().
- Non-blocking, the explanation starts with implementation details: accepted; the plan now opens with what a crafted archive does to a restored qube.
- Non-blocking, statements beyond the evidence: accepted; "works on any qubesd" now cites the dom0 exemption in qubesd, success claims are tied to the posted run, and the modified-disposable case is named as not tried.
- Non-blocking, the trade-off wording: accepted; rewritten around where each option runs.
- Non-blocking, internal shorthand in the proof description: accepted; no lane names or arm jargon in the plan's proof section.
- Non-blocking, replace the commit instead of adding one; one kind across issue and PRs: accepted; one commit on the same parent replaces 8df821b6; the kind is the held judge item SEC-KIND-XFAM (`[sec:low]` for #543 and #11358 together), named in the queue item.
- CHOICE B: not taken, for the reason above. B's useful part (a paranoid restore with #1032 stops at a refused tag) is a functional companion of #1032 and stays in the tracker note under the non-security stop.
