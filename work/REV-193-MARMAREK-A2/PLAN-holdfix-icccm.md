# REV-193-MARMAREK-A2: plan for the hold on REV-193-MARMAREK-A2-revision-icccm (16 Dec, from 14:35Z)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5), session 01a27f47 on aws2.

## The hold

The pre-judge held the item on two record points. The code is unchanged: tree 04b30a80, matching its clean shape round.

1. Model record. The session that wrote the two commits, their messages, the test kit changes, the run scripts, the proof page, FACTS.md and the placement fixes of the texts is 01a27ef5 (13:05:42Z-14:12:56Z). Every one of its 173 assistant messages is `anthropic/claude-fable-5-1`, and its only model_change event sets claude-fable-5-1. I checked this myself in its session file. That session named itself Claude Opus 5.5 throughout. So the item's `written_by` and `models`, DECISION.md, the proof page's model list and RESPONSES.md credit Opus 5.5 for work Fable 5.1 did. The reply also says "patches and tests by Claude Opus 5.5", and FACTS-reply-icccm.md gave it that wording. The earlier sessions of this lane are correctly recorded: 01a27b98, 01a27c26, 01a27c75, 01a27cc4 (first commit c56d250f, tree acc76afa) and 01a27db7 all ran on claude-opus-5-5. 01a27b98 also had 7 GPT 6.3 Astra fallback turns at 23:59Z, which an earlier resume already redid.
2. Body round RESPONSES.md. It says "the reader quoted no sentence to delete", but reader-1 answer 6 quoted five sentences.

## What I change

Options for paragraph 4 of the body, where three of the four reader-quoted sentences sit:
- A, keep it as it is and justify each sentence. Cost: the reader skimmed three of its six sentences. "XWithdrawWindow() does both." repeats the commit message, and the xfwm4 sentence repeats the trace fold. It fails the hold.
- B, delete only "XWithdrawWindow() does both." and the xfwm4 sentence. Cost: the body then names XWithdrawWindow() but never says it sends the event the previous sentence requires. The link between the spec and the call is gone, and that link is the point of marmarek's request.
- C, delete both sentences and reorder the rest so that the spec's reason comes first, then the call that meets it: "Unmapping a minimized window has no effect because the window manager has already unmapped it. For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap. The new handle_unmap() sends it by calling XWithdrawWindow() instead of XUnmapWindow()." Cost: one sentence is reworded, so a prose round is needed.
Choice: C, with the call sentence shortened to "The new handle_unmap() sends it with XWithdrawWindow()." and the ICCCM sentence worded as the commit message states the requirement (plan round 2). It explains the mechanism with the reason first and the code last, as the merged PR #172 does, keeps the paragraph at four sentences, and adds no fact. PR #177 is a merged description of the same size, and in it the commit message carries the details.

Texts (the only text changes):
- body-icccm.md:
  - Paragraph 4 becomes: "Unmapping a minimized window has no effect because the window manager has already unmapped it. To withdraw a window, ICCCM 4.1.4 requires the client to send a synthetic UnmapNotify to the root window after unmapping it. The new handle_unmap() sends it with XWithdrawWindow(). The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists." The reader-quoted sentences "XWithdrawWindow() does both." and the xfwm4 reparent sentence are deleted, and the quoted handle_unmap() sentence is rewritten as the third sentence. The parent, WM_STATE and client-list observations stay in the trace fold.
  - Paragraph 5 becomes "A minimized window's taskbar entry now disappears when the qube unmaps it and returns on the next map." The before state is in the trace and the screenshot link.
  - Keep "A malicious qube controls every GUI message its agent sends to qubes-guid." It is the security ground of a sec item: who the attacker is and what they control. Paragraph 1 names the boundary, the precondition and what was shown.
  - Keep the disclosure sentence, which always stays.
  - The three tracker links go back to the `TRACKER_SHA` placeholder (see Publishing).
  - Then a cut-only prose round 2 with a reader test, under REV-193-MARMAREK-A2-icccm-body, with the unchanged title, and style-check pr-body with --title.
- reply-icccm.md: the disclosure becomes "Written with AI assistance (patches, tests and this reply by Claude Fable 5.1, edits by Claude Opus 5.5, reviews by GPT 6.3 Astra and Gemini 4 Neon)." The proof link goes back to `TRACKER_SHA`. Nothing else changes. Then reply round 2 under REV-193-MARMAREK-A2-icccm-reply and style-check reply.
- Proof page (proof-for-publish/QubesOS__qubes-gui-daemon__193-r4/README.md): only the `Models used:` line changes. The third version (handle_unmap() and the withdraw), its tests, test programs, run 7 and this page are by Claude Fable 5.1. The proof pages of the earlier versions stay by Claude Opus 5.5, as does the code of the second version. The texts of this revision were drafted by Claude Fable 5.1 (prose_writer.py), with its placement fixes. Claude Opus 5.5 revised paragraphs 4 and 5 of the description, corrected the reply's credits, and made the record corrections. Then style-check --kind issue on the page.

Records (not submitted):
- COUNCIL/REV-193-MARMAREK-A2-icccm-body/round-1/RESPONSES.md: correct the author line, list the five quoted sentences, and say for each one whether it was deleted or why it stays. Fix it on aws2 (/srv/lanes/council) and on aws (COUNCIL).
- Plan, patch, shape and reply RESPONSES.md of the icccm rounds: add one dated correction line under the heading. It says the author was Claude Fable 5.1 (session 01a27ef5), not Opus 5.5, and that council.py's SUMMARY.md keeps the wrong --author it was started with.
- DECISION.md: correct the heading of the ICCCM section and add a short hold-fix section.
- Both queue items, updated in place:
  - written_by, and models with one key per step (code, commit_messages, tests_and_live_run, proof_page, facts, plan, body, body_placement_fixes, reply, record_fix, each review);
  - planned_sha256 recomputed;
  - proof_placeholders restored and the old proof_placeholders_replaced entries removed;
  - notes saying what changed and asking for the republish;
  - the tree, head and bundle unchanged.
- FACTS-reply-icccm.md: correct the disclosure fact. NOTES.md and SUMMARY.md: a dated section listing every file rewritten here. My memory note: correct the model of session 01a27ef5.

## Publishing (needs the executor)

The tracker is read-only for this lane, and the proof page at badb581a carries the wrong model list. The item therefore asks the executor to publish proof-for-publish/QubesOS__qubes-gui-daemon__193-r4 again over proofs/QubesOS__qubes-gui-daemon__193-r4. Only README.md differs. The executor then puts the new tracker commit into the TRACKER_SHA placeholders of the body (three URLs) and the reply (one URL), as it did at 14:21Z with badb581a. The two screenshots are unchanged, so their old permalinks would still work; I use the placeholder for all three URLs anyway, so they name one commit.

## Not changed

The code, the commits, the bundle, the tree 04b30a80, the title, the patch and shape rounds' content, and the live-test results. No post, push or Matrix note. The author of this fix is the model my session file shows: claude-opus-5-5 for session 01a27f47, checked again before queuing.
