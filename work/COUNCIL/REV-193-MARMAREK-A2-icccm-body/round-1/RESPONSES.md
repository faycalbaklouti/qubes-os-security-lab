# Responses, REV-193-MARMAREK-A2-icccm-body round 1 (cut-only with a reader test; critic GPT 6.3 Astra)

Author of the input: Claude Fable 5.1 through prose_writer.py (the writer gate's first choice today; the round was started with --author anthropic/claude-opus-5-5 before the writer log was read, so the record names the wrong author model; the critic is from another family either way). Placement fixes made before the round by Claude Opus 5.5: the disclosure sentence in its exact form, "as requested in review" instead of "as you asked", the "shown" clause of the security grounds ("I reproduced this ..."), and one line in the first fold saying the build tags come from the log's section headers.

All 18 cuts taken. One restoration, a required fact: the cut turned "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 ..." into "On the default xfwm4 desktop ..., the qube needs no user action", which drops the "what was shown" ground of a sec item (style-check pr-body: FAIL security-grounds); the clause is restored as "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: the qube minimizes its window or times its map and unmap messages". One whitespace fix: a leading space before the third paragraph. The reader's 7 answers raised no open point. Title: no cut, reader clean.

## Correction, 16 Dec 2026 ~15:05Z (Claude Opus 5.5, session 01a27f47, after the pre-judge's hold)

The paragraphs above were written in session 01a27ef5. That session named itself Claude Opus 5.5, but its session file has all 173 assistant messages on anthropic/claude-fable-5-1. So the placement fixes, the restoration and this record were by Claude Fable 5.1, and SUMMARY.md's author field (anthropic/claude-opus-5-5) is wrong. The input text itself is by Claude Fable 5.1 through prose_writer.py.

The sentence "the reader quoted no sentence to delete" was wrong: reader-1, answer 6, quoted five sentences. Dispositions, carried out in round 2 (inputs per PLAN-holdfix-icccm.md, plan rounds REV-193-MARMAREK-A2-icccm-holdfix 1-3):

1. "A malicious qube controls every GUI message its agent sends to qubes-guid." Kept. It is a required fact of a sec item: who the attacker is and what they control (style-check pr-body security grounds).
2. "The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow()." Rewritten, because it is the behaviour change of the revision but only listed identifiers. It is now "The new handle_unmap() sends that event with XWithdrawWindow().", after the ICCCM sentence, so it says what the call does.
3. "XWithdrawWindow() does both." Deleted. The rewritten sentence carries it, and so does the commit message of b128b31c.
4. "xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState." Deleted. The taskbar change stays in the next paragraph, and the parent, WM_STATE and client-list observations stay in the trace fold.
5. The disclosure sentence. Kept, as it always stays.

The paragraph's ICCCM sentence and the taskbar sentence were reworded too (plan round 2-3). The body went through prose round 2 before it was queued again.

Final: body-icccm.md, style-check pr-body 0 failures, 2 warnings (S6 on the security-grounds sentence and on the required one-sentence disclosure), 378 visible words.
