# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11351

Result of the round: clean (Claude Opus 5.5 and Gemini 4 Carbon "ready after the non-blocking changes"; 0 blocking points). GPT 6.3 Astra and Gemini 4 Neon stopped within 17 s without a critique and aren't counted for this round (both reviewed this issue in rounds 1 and 2). Plan decision 14 changes a text after a clean round only for a factual error or an incomplete model line. The model line was incomplete, so the round-4 body changes that line and nothing else (Claude Opus 5.5 made the edit; the prose is Claude Fable 5.2's text as reviewed in round 3), and round 4 checks it.

New since round 3: marmarek reviewed QubesOS/qubes-gui-daemon#193 on 15 Dec 11:53 UTC with one inline question ("Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"). It is a design question about the fix, not a dispute of the finding, so the issue stays in this rewrite. The body names #193 only as "the proposed fix" and says what its test does, so it stays correct whichever way the PR goes. The answer belongs to the PR's own lane, not to this issue.

## Gemini 4 Carbon

- NB1 the review list lacks Gemini 4 Carbon: accepted. "review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon".
- NB2 workaround narration and when the feature takes effect: kept. The sentence says the run set the feature first and then started the daemon through `qvm-start-daemon`, which is the order a user needs; "takes effect at the next start" isn't tested here.
- NB3 eight-word subject "A malicious qube that controls its GUI agent": kept, the project's QSB form for the attacker (description-quality D4.1).
- NB4 step 1 shifts its subject to xfwm4: kept. The second sentence is what the user sees after step 1, and it explains why step 3 works on a framed window.
- NB5 "4.3.20 fixes QSB-128": kept. The release line names the package two lines up.
- NB6 two untested-scope sentences: kept. One is part of the security grounds (no fake title bar drawn, no stock agent), the other is the desktop limit; both change how a maintainer reads the result.
- NB7 the 4.3.20 binary came from the extracted package: kept; the Brief summary says the daemon was started by hand, and the fold shows the path.
- NB8-NB12 decisions to keep: kept.

## Claude Opus 5.5

- NB1 add the PR test's result ("5 of 5 tries with `main` and in none with the fix") and the PR's verifier: rejected for now. marmarek's review asks for a smaller change, so #193 is likely to get a new revision and a new test, and the issue would then quote numbers of an older version. The issue keeps the stable fact that the PR's test starts the daemon through `qvm-start-daemon` and compares `main` with the fix.
- NB2 one cause sentence with a permalink to `handle_map()`: rejected. It would need a check against the code that this lane can't do before the PR's design question is settled, and #193 is the place for the cause.
- NB3 "an unmodified application behind the stock agent": kept. It states the one limit of the demonstration in the security grounds (D4.1, "what was shown").
- NB4 workaround timing and its effect on menus: kept; neither was tested here (Carbon NB2).
- NB5 "This works" to "This happens": kept; plain wording, no D0 rule broken.
- NB6 "4.3.20 fixes QSB-128": kept (Carbon NB5).
- NB7 protocol message names in the steps: kept. The steps describe what the test program sends in words; the program and its README in the linked reproducer carry the names.
- NB8 Expected as a state: kept. "The qube name and the colored frame stay visible" is the observable a user checks.
- NB9 facts checked and found correct: noted.

Visible words unchanged from round 3.
