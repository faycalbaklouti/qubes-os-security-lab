# Responses, REV-193-MARMAREK-A2-icccm-body round 2 (cut-only with a reader test; critic GPT 6.3 Astra; author of the input: Claude Fable 5.1 through prose_writer.py, paragraphs 4-5 revised by Claude Opus 5.5, session 01a27f47)

Input: body-icccm-r2-input.md, which is the round-1 final with the hold fix of PLAN-holdfix-icccm.md (plan rounds REV-193-MARMAREK-A2-icccm-holdfix 1-3) and the three links back on TRACKER_SHA.

Body: 7 of the 8 cuts taken as they are. One restoration: the cut of "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: ... (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered)." dropped the visible "what was shown" ground of a sec item and moved the numbers into the fold. The sentence is restored word for word, as in round 1. The fold keeps the cut's wording, which now also gives the main numbers next to this branch's.

Reader answer 6 quoted three sentences:
1. "A malicious qube controls every GUI message its agent sends to qubes-guid." Kept: who the attacker is and what they control (security grounds).
2. "The window manager has already unmapped a minimized window, so another unmap does nothing." Deleted. The ICCCM sentence and the commit message of b128b31c carry the reason, and it holds no required fact.
3. The disclosure. Kept, as it always stays.
Answers 1-5 and 7 raise no open point. Answer 7 asks for before/after of both ways and normal use, which the fold and the proof page give.

Title: the one cut is not taken. "do not change override-redirect of a managed window" -> "preserve override-redirect on managed windows" changes the meaning. The fix refuses to change the flag either way, while "preserve" reads as keeping the flag set, and the reader's answers 3 and 5 ("When is the flag currently lost?") show that reading. The title stays as it is on the PR.

Final: body-icccm.md, style-check pr-body with --title: 0 failures, 2 warnings. Both are S6. One is on the restored security-grounds sentence, which carries the attacker's precondition and the measured result. The other is on the one-sentence disclosure in its required form. 311 visible words.
