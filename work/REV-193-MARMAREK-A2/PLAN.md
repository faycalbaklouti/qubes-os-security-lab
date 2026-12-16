# REV-193-MARMAREK-A2 plan: finish the answer to marmarek on QubesOS/qubes-gui-daemon#193

Problem: a malicious qube can cover the title bar with the qube name and the colored frame of its own window, because qubes-guid lets it turn on override-redirect for a window that the window manager still holds in a frame or is about to frame. marmarek asked on the reviewed head 63761e0a (inline comment 4928925920, 15 Dec 11:53 UTC): "Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"

Carried over from lane REV-193-MARMAREK (moved here when its host became unreachable): his condition in `validate_override_redirect()` with the pending flag and its request serial, nothing else (council REV-193-MARMAREK round 1 plan, rounds 2-3 patch, round 4 shape: `ship` from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon on tree 1310f3d9, +27/-5 in 2 files); three live runs on bare-metal Qubes OS 4.3.2. Not finished there: the must-keep list on the tree that ships with an awake screen (runs 2 and 3 hit the lock screen), the PR text, a reply that passes review (round 5 blocked on six wording points), the proof folder, the bundle and the queue items.

## Code
A. Ship tree 1310f3d9 as it is.
B. Also drop the one-line comment above the serial check (GPT 6.3 Astra, round 4, non-blocking). One line less, but a new tree needs new builds, new runs and a new shape round; Gemini 4 Neon and Gemini 4 Carbon asked to keep the comments.
C. Avoid the stale pending flag after a redundant map by asking the X server whether the window is mapped before setting the flag. His proposed condition avoids that query.
Maintainers' preference: A. marmarek proposed exactly this condition; the repository guide names `validate_override_redirect()` as the helper to reuse and he added its mapped-window rule himself (fd57b24); he asks for small, clean changes (#178, #98).

## Live test still to run
perf2bm's dom0 lock has been held since about 16:24 UTC by another lane's leftover daemon, so the run goes to perf3bm (bare-metal Qubes OS 4.3.2, KSM off) with the same RPMs (sha256 identical; the debugsource `xside.c` and `xside.h` are byte-identical to the tree). xfwm4 with stock 4.3.20, `main` and tree 1310f3d9: 5 minimized tries, 105 race tries, 5 reuse tries, each now followed by the next remap with override-redirect (does the managed fallback happen once?); the must-keep list on `main` and on 1310f3d9 with the screensaver and DPMS off; stock restored with `rpm -V` clean; then stock again (5 minimized, 30 race tries). i3 evidence stays runs 1 and 2 on perf2bm (`main` 90 of 105, 1310f3d9 0 of 105).

## PR text
A. Write it again from the final diff and the proof, in the current form: short visible paragraphs for the package maintainer (what breaks and the security grounds; cause and change; the one behaviour change), then the bold "Testing and verification" spoiler (where it ran, results per window manager, must-keep list, untested scope, proof link, one before/after screenshot pair), then plain trace folds per run, then `Fixes`, `Models used:`, `Written with AI assistance.` Title: the commit subject plus `[sec:high]`.
B. Edit the live body (headings, verification as visible prose, facts of the old head). Ruled out: regenerate, don't append (D2.9), and marmarek's steer of 15 Dec that testing information must not be mixed into the description.
Preference: A (that steer; the guide: gui-daemon PRs are plain prose, median 21 words). The tag stays `[sec:high]`: the issue has the maintainers' `security` and `P: major` labels, and an issue and its fix PR share the tag.

## Reply in his thread
A. Two short paragraphs: yes, the condition is enough; what changed (his condition next to `is_mapped`; the attribute and parent queries and the reparent-time clearing are gone; the serial stays so that an older MapNotify can't clear a newer request); the live result per window manager; the one side effect with its exact precondition and its measured cost. No question.
B. As A, ending with a question whether he wants the attribute query back for that case.
C. One line ("Done").
Preference: A. Replies maintainers approve are short, but he asked a design question and the side effect is the one fact he has to weigh (D2.3). B pushes a decision on him that the evidence already shows is fail-safe; C hides the behaviour change.

## Order
The executor pushes the branch first, then posts the reply in his thread (`in_reply_to` 4928925920), so the reply refers to a pushed commit.

## Decision (after round 1, RESPONSES.md)
- Code: A, tree 1310f3d9 unchanged. Commit message reworded only ("a MapRequest from qubes-guid", the serial sentence without a possessive and with two identifiers, "For example," before the xfwm4 case); it keeps "VM" as marmarek's commits do (9a6c804). The message goes into the prose round with the PR text; the shape review of round 4 still covers the tree.
- Live: run A2-1 on perf3bm (stock, main, tree 1310f3d9 with xfwm4; stock again) stands. Run A2-2 aborted before any test (qvm-start-daemon could not open the display from its own UTS namespace) and is reported as such. Run A2-3 on a nested lab dom0 (unlocked screen, both perf hosts' locks were held by other lanes): main and 1310f3d9 with a role-named qube for the screenshot pair, the quick case with its next remap, the must-keep list, main again after the revision, and an i3 pair (105 race tries each).
- PR text: A, regenerated; both behaviour costs named, the quick case and the redundant-map case.
- Reply: A, short: yes; the condition sits next to `is_mapped`; changing override-redirect needs no extra X query; the serial stays so that an older MapNotify can't clear a newer request; the two costs as measured; the parenthesised disclosure. No question, no counts, no commit hash.
- Order: proof published, commit signed on tree 1310f3d9 and pushed with `--force-with-lease`, body and title updated, reply last.

## Hold fix (16 Dec, about 07:22Z, session 01a27db7, Claude Opus 5.5)

The pre-judge held REV-193-MARMAREK-A2-revision (automatic round 1) for two points. The code, the title and the reply are not in question.

1. COUNCIL/REV-193-MARMAREK-A2-code/round-1 and COUNCIL/REV-193-MARMAREK-A2-body-r3/round-1 have no RESPONSES.md, so the three edits the body makes to the cut text are unrecorded.
2. The body links the proof page and both screenshots at `blob/main` and `raw/main`, not at the published tracker commit 8abb59f5.

Options for point 2:
A. Replace `main` with `8abb59f5913f2e27279d0884cf280db6c7ec0003` in the three URLs (one proof link in the testing fold, two screenshot links in the log fold). Nothing else changes. At that commit the README is byte-identical to proof-for-publish/QubesOS__qubes-gui-daemon__193-r3/README.md (sha256 6bae2227), and the README and both PNGs answer 200 at those URLs.
B. Use a `TRACKER_SHA` token for the executor to fill. Ruled out: the proof is already published, so a token adds a step that can fail, and the judge asked for 8abb59f5.
C. Write the body again. Ruled out: the judge asked to change nothing else, and no fact in the body changed.
Preference: A. A commit permalink can't drift when the tracker's main moves on, and the item's `proof` field already points to 8abb59f5.

For point 1: write both RESPONSES.md files from the round records (the critic's and reader's files, the cut text, and `diff` of the cut text against body.md). They answer every point and record the edits made when each round ran. No new code or prose round, because neither round's result changes.

Then: one cut-only prose round isn't run on a three-URL change, because no wording changes. The style-check pr-body run on the new body must still show 0 FAIL. Update the queue item in place (planned_sha256 of body.md, notes), copy both RESPONSES.md files to aws COUNCIL, and add the files to SUMMARY.md and NOTES.md before writing STATUS done.

Decision (after council REV-193-MARMAREK-A2-holdfix round 1, RESPONSES.md): A, the three URLs pinned to 8abb59f5 and nothing else changed, as the pre-judge asked. The critic's three blocking points (security-grounds and 1 s sentences in the visible text, screenshots embedded and traces split by command, a fresh review of the edited body) would reopen the body against that instruction. They are left for the orchestrator and named in the queue item's notes.
