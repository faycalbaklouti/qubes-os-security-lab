# Responses, REV-193-MARMAREK-A2-icccm-holdfix round 1 (plan; critic GPT 6.3 Astra; author Claude Opus 5.5, session 01a27f47)

## Blocking

1. No new prose round. Accepted. The body changes and goes through `--kind prose` round 2 under REV-193-MARMAREK-A2-icccm-body, with the unchanged title. The reply changes too (its disclosure) and goes through `--kind reply` round 2 under REV-193-MARMAREK-A2-icccm-reply. Each round gets a RESPONSES.md. The patch and shape rounds stay as they are, because the tree is unchanged.
2. Author of the correction not verified. Accepted and checked. Session 01a27f47 (this one) has 26 assistant messages so far, all `anthropic/claude-opus-5-5`, and one model_change event, at 14:35:21Z, to claude-opus-5-5. I check its session file again before queuing and name the model it shows in `record_fix` and in the text edits. Each reviewer comes from its round's SUMMARY.md "actual:" column.
3. The identifier sentence. Accepted in substance. The paragraph is reordered from its own sentences so that it says what the call does: "Unmapping a minimized window has no effect because the window manager has already unmapped it. For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap. The new handle_unmap() sends it by calling XWithdrawWindow() instead of XUnmapWindow()." "XWithdrawWindow() does both." and the xfwm4 reparent sentence are deleted. I don't take the critic's exact wording, because only Claude writes the submitted text. Mine keeps the spec's reason before the call, as PR #172 does.
4. Final checks. Accepted. style-check runs with `--kind pr-body --repo QubesOS/qubes-gui-daemon --title` on the body, `--kind reply` on the reply and `--kind issue` on the proof page. Each WARN gets one sentence in RESPONSES.md and the item notes. The body keeps the bold Testing and verification fold before the plain trace folds (checked: it does). The item notes ask the executor to check, after publishing, that the four links resolve, that the page shows the corrected model list, and that it recomputes the hashes of the two texts after filling TRACKER_SHA. planned_sha256 holds the placeholder versions, as the earlier items did.
5. No comparison of options. Accepted. The plan now has an options section (A keep, B delete only, C reorder with the call's effect stated) and the choice, with evidence.

## Non-blocking

- Delete "XWithdrawWindow() does both." and the xfwm4 sentence: done as in point 3.
- Attacker sentence: kept. Paragraph 1 names the boundary (the qube's pixels over the frame dom0 draws), the precondition (default xfwm4 desktop, no user action) and what was shown (5 of 5, 88 of 105, 70.8%).
- Taskbar sentence shortened to "When a qube unmaps a minimized window, its taskbar entry now disappears and returns on the next map.": taken. The before state is in the trace (KEPT, in_client_list=yes) and in the screenshot link.
- Disclosure placement and reply scope: unchanged, as advised.
- Historical records: the five quotations are answered one by one in the corrected body round-1 RESPONSES.md (both copies). council.py's generated SUMMARY.md files stay as they are, and a dated correction line in each RESPONSES.md supersedes their author field.
- Proof publication: one new tracker commit, with all three URLs on TRACKER_SHA, left to the executor.
- Code, commits, bundle, live results: unchanged.
