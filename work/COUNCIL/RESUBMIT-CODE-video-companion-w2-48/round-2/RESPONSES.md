# Responses, council RESUBMIT-CODE-video-companion-w2-48 round 2 (patch)

Author: Claude Opus 5.5. RESULT `blocking`: GPT 6.3 Astra had 2 blocking points, Gemini 4 Neon and Gemini 4 Carbon none (both `ready`).

`git diff --shortstat` against `main`: before the round `1 file changed, 1 insertion(+)`. After it, the same.
- The tree stays `2f7bda2e`.
- The commit is now `535f2e85`: Claude Opus 5.5 wrote the change again from `main` in its own edit, because the attribution record shows that Gemini 4 Neon wrote the PR's commit `63d4b5b8`. The result is the same tree.
- The message is the one revised in this round.

## GPT 6.3 Astra

BLOCKING
1. "No regression test covers the rejected port". Rejected, with the evidence.
   - Every commit under `tests/` is the maintainer's: `git log --format=%an -- tests/` gives 18 commits, all Marek Marczykowski-Górecki.
   - Merged contributor fixes in this repository carry no test. That includes an argument check of the same kind, `0b9d7a8` (heinrich5991, "Reject `--resolution` together with `screenshare`"), and also `6d8b3cd`, `2672a68`, `a9e61ba` and `100604b`.
   - The maintainer's own commits on this argument parser (`4dcf565`, `46c51db`, `69a1bcb`) add none either.
   - `tests/qvctests/integ.py` holds `qubes.tests.SystemTestCase` classes. They start their own qubesd and need the package in the template, so a new test can't be run in its three arms here, and an unrun test could turn openQA red.
   - qubes-code-quality C4.1 covers repositories without unit tests: build every target and test the installed package. Gemini 4 Carbon gave #39 and #42 as merged fixes without tests, and neither Gemini critic blocked on this.
2. "Verification remains planned". Fixed.
   - CI's two commands ran on `main` and on the branch: shellcheck exit 0 and pylint 10.00/10 on both (`logs/lint.txt` in the lane dir).
   - The live three-arm run is on Qubes OS 4.3.2. The packages are built from `main`, from tree `2f7bda2e` and from its revert (`main`'s tree), and each is installed in a throwaway backend qube with vivid. The calls come from a second qube.
   - The arms use an unsupported port with and without a resolution. Normal use with the PR's sender covers no argument, `dev-video0`, a bare resolution and `dev-video0` with a resolution.
   - Two earlier attempts in nested labs are void and say why: a 10-second window, and a lab without a GUI session, where `wait-for-session=1` holds every `qvc.Webcam` call. Their logs are kept. The run's results go into the context of the next round.

NON-BLOCKING
3. The check stays in `Webcam.__init__` with exit 1. Agreed.
4. The prefix warning: `webcam:` is kept (`69a1bcb`, `ce725b8`). This is recorded in the lane note.
5. S3, S6 "although 4dcf565 meant to refuse such ports". Fixed: "The sender prints an error for a port other than dev-video0 but still streams the default camera. Commit 4dcf565 says to refuse other ports."
6. Keep the subject, the symptom and `Fixes QubesOS/qubes-issues#11380`. Agreed.

## Gemini 4 Carbon

NON-BLOCKING
1. The `webcam:` prefix. Kept, as above.
2. The bare hash. Kept as "Commit 4dcf565", as advised.
3. Also test a bare resolution without a port prefix. Done: `qvc.Webcam+640+480+30` is in the normal-use calls.

## Gemini 4 Neon

NON-BLOCKING
1. Split the body sentence and drop "such ports". Fixed (see GPT 5).
2. Keep the prefix and record why. Done (lane note).
3. More argument forms, and no pidfile or QubesDB entry for a refused port. Mostly done.
   - The arms use `dev-video1+640+480+30`, the PR arm also plain `dev-video1`.
   - Normal use covers `dev-video0+640+480+30`, `640+480+30`, `dev-video0` and no argument.
   - Each call reads `/webcam-devices/dev-video0/connected-to` and `/webcam-devices/dev-video1/connected-to` 20 s in.
   - The pidfile isn't checked in this run. The QubesDB entry is the state the sender records next to the pidfile (`record_connect_state()`).
