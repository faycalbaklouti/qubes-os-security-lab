# Council RESUBMIT-V3-video-companion-PR-48-body, round 1 (prose, QubesOS/qubes-video-companion), author Claude Fable 5.1 (prose_writer.py), arranged by Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 40 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-video-companion-PR-48-body/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube that calls `qvc.Webcam+dev-video1` gets "Unsupported webcam port (dev-video1), only 'dev-video0' supported" on the sender side and then a stream from `dev-video0` anyway." WITH "For example, `qvc.Webcam+dev-video1` streams `dev-video0`."
- REPLACE "With this change the sender exits with status 1 after the message, as the other invalid-argument checks in the same function do." WITH "The sender now exits with status 1 after the message, like the function's other invalid-argument checks."
- REPLACE "Commit 4dcf565 says only dev-video0 is supported and others refused." WITH "Commit 4dcf565 says to reject ports other than `dev-video0`."
- REPLACE "The normal `qubes-video-companion webcam <qube>` share uses the default port and isn't affected." WITH "The normal share uses the default port."
- REPLACE "with the sender RPM built from `release4.3` and from `release4.3` plus this change" WITH "with sender RPMs built from `release4.3` with and without this change"
- REPLACE "With the stock sender, `qrexec-client-vm <webcam qube> qvc.Webcam+dev-video1` was still streaming when `timeout 10` stopped it and had sent about 1 GB of video." WITH "The stock sender streamed about 1 GB for `qvc.Webcam+dev-video1` before the 10-second timeout stopped it."
- REPLACE "With this change, the same call exits with status 1, sends 0 bytes, and the sender logs the unsupported-port message." WITH "The patched sender logs the unsupported-port message and exits with status 1 without sending any video."

### Reader

1. The webcam sender reports an unsupported port but continues streaming from the default camera. This PR makes it stop instead.

2. Someone requesting `dev-video1` gets video from `dev-video0` despite the error message. They may share a camera they didn't intend to use.

3. The sender exits with status 1 immediately after reporting the unsupported port. Normal sharing still uses the default camera.

4. Commit `4dcf565` establishes that only `dev-video0` should be accepted. Exiting with status 1 matches the other argument checks in the same function.

5. I'd check that an unsupported port fails before the sender opens the camera, and that both an omitted port and an explicit `dev-video0` still work.

6. “Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I'd want to see that the receiver actually got video from the wrong camera before the fix, received none afterward, and could still use normal sharing.
