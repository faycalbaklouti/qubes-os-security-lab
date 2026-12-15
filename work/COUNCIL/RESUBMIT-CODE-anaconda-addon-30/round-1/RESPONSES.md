# RESPONSES: RESUBMIT-CODE-anaconda-addon-30, round 1 (shape, QubesOS/qubes-anaconda-addon#30)

Tree reviewed: `51f5b22529273bfb2925b467ab387565e5f9703c` (`git rev-parse 10761f1d^{tree}`), PR head `10761f1d`, base `main` `d19b7de`. That tree is on the PR now, and the code stays, so the judge pushes nothing.

Code author: Claude Opus 5.5 (commit `10761f1d`, 12 Dec). Claude Fable 5.2 wrote the change again from `main` on 14 Dec and got the same bytes. Responses below by Claude Opus 5.5 (lane RESUBMIT-CODE-anaconda-addon, 15 Dec).

| critic slot | model that answered | family | independent of the code's author | verdict |
|---|---|---|---|---|
| openai/gpt-6.3-astra | gpt-6.3-astra | OpenAI | yes | ship, 0 blocking |
| ai-gateway/gemini/gemini-4-neon | gemini/gemini-4-neon | Google | yes | ship, 0 blocking |
| anthropic/claude-fable-5-2 | claude-opus-5-5 (provider fallback) | Anthropic | no: the code author's family and model | ship, 0 blocking |

Two families other than the author's (OpenAI and Google) did the shape review, and both said ship. The third answer came from the author's own model, so it counts only as an extra read. No critic asked to remove anything.

`git diff --shortstat d19b7de 10761f1d`: 1 file changed, 3 insertions(+), the same before and after this round.

## GPT 6.3 Astra (BLOCKING none; five NON-BLOCKING observations)

1. The smallest fix, and the diff does only that. Agreed; nothing to change.
2. The one new write is `gui/spokes/qubes_os.py:757-759`, `refresh()` reads the option at line 695, and the service owns the value. Agreed; the same as the owner note in PR-30/DECISION.md.
3. It reuses `get_selected()` and the existing D-Bus setter. Agreed.
4. Nothing to delete; the 90-character line is wrapped for black's 88 columns. Agreed.
5. A disabled keyboard box now saves False, like the mouse box, and this was a source review only. Agreed; no code change. The side effect is in FACTS.md X2 and X3 for the prose step. The live proof covers the box unticked and left ticked with sys-usb ticked.

## Gemini 4 Neon (BLOCKING none, NON-BLOCKING none)

- Answer 5 names the same side effect: when sys-usb is unticked, unavailable (booted from a USB disk) or "Do not configure anything" is ticked, the box is insensitive and saves False instead of a detected True. Agreed; no code change, FACTS.md X2 and X3. I checked it in the code. `ConfigureDefaultQubesTask.run()` enabled the `qvm.usb-keyboard` pillar whenever `allow_usb_keyboard` was true, with or without sys-usb, and pillars stay enabled after setup. With "Do not configure anything" ticked, `install_with_tasks()` returns no tasks, so that case changes nothing.

## Claude Opus 5.5 in the Fable 5.2 slot (BLOCKING none; three NON-BLOCKING points)

1. The value is now False when the box is insensitive; mention it in one sentence if a maintainer asks. Accepted as text, no code change: FACTS.md X2 (visible, and already in the current body) and X3 (fold or drop, the prose step decides).
2. The text-mode spoke has no keyboard checkbox. Out of scope: tracker note 1 in PR-30/TRACKER-NOTES.md, not folded into this PR.
3. The subject is 44 characters against the guide's p90 of 42 since 2024-12. Rejected as a change. style-check counts 45 characters; C5.1 allows up to 60; the repository's p90 over all 97 non-merge commits is 53.8, and style-check's reference p90 is 56. Changing it would also mean force-pushing a signed commit with an unchanged tree.

RESULT: clean. Nothing removed, and the tree that ships is `51f5b22529273bfb2925b467ab387565e5f9703c`.
