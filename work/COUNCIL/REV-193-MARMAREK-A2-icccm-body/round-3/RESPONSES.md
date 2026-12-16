# RESPONSES, REV-193-MARMAREK-A2-icccm-body round 3 (author Claude Opus 5.5, session 01a27ff6, 16 Dec 2026)

This round judged the body after one change: the closing disclosure sentence, rewritten for the pre-judge's hold of 16 Dec. The hold asks to "rewrite only the disclosure sentence ... and requeue with the same tree and bundle". Plan: COUNCIL/REV-193-MARMAREK-A2-icccm-disclosure rounds 1-3 (clean in round 3).

## Cuts

- The disclosure sentence: the cutter left it unchanged. It stays as written.
- The seven cuts to paragraphs 1-4 and the testing fold, and the "Full logs, test kit" cut: **not taken.** They rewrite sentences that passed icccm-body rounds 1-2 and the pre-judge, who raised only the disclosure. Taking them would change text this hold doesn't cover. They are listed in the item's notes for the orchestrator. The first one ("On Qubes OS 4.3.2's default xfwm4 desktop, the qube did this without user action ...") also answers the plan reviewer's point about trial counts in line 1.
- Title cut "preserve override-redirect on managed windows": **not taken.** It changes the meaning: the fix refuses a change of override-redirect, it doesn't preserve an attribute that would otherwise be lost. The title reader in this round misread it the same way ("When does xside currently lose the attribute?"). The same cut was declined in round 2.

## Reader, answer 6

- "A malicious qube controls every GUI message its agent sends to qubes-guid.": **kept.** It holds a required fact, the security grounds: who the attacker is and what they control (the 14 Dec rule for `sec` items).
- The disclosure sentence: kept. The disclosure always stays, and the 16 Dec rule requires its model names on a PR.

## Reader, answers 5 and 7

The reader asked whether the pending map can get stuck and where the race evidence is. The testing fold already says that the race reproducer ran 88/105 on `main` and 0/105 on this branch, and the summary fold shows `race: framed+override-redirect (BAD) 0/105`. The proof page has the reuse case. No change.

style-check --kind pr-body on the final body: 0 FAIL, 7 WARN. Six of them are S6 on the disclosure line (long sentence and five semicolons), because the rule asks for one sentence naming every writer and reviewer. One is S6 on line 1, unchanged since rounds 1-2 (left for the orchestrator, see above).
