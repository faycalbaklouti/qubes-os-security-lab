# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 35 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a qube asks the webcam qube for another port, such as `qvc.Webcam+dev-video1`, the webcam qube doesn't refuse it. It streams `/dev/video0` to the caller anyway." WITH "If a qube requests another port, such as `qvc.Webcam+dev-video1`, it still receives the stream from `/dev/video0`."
- REPLACE "Create two qubes. The first is `webcam-qube`, with `qubes-video-companion` installed and a webcam at `/dev/video0`. The second is `receiver`." WITH "Create two qubes: `receiver` and `webcam-qube`. In `webcam-qube`, install `qubes-video-companion` and provide a webcam at `/dev/video0`."
- REPLACE "In dom0, allow the calls for the test by writing these lines to `/etc/qubes/policy.d/29-test.policy`:" WITH "In dom0, allow the test calls in `/etc/qubes/policy.d/29-test.policy`:"
- REPLACE "but doesn't exit, so the stream starts anyway:" WITH "but doesn't exit:"
- REPLACE "With the fix, the call ends with exit status 1 and sends 0 bytes, and the normal share still streams." WITH "With the fix, the call exits with status 1 and sends 0 bytes. The normal share still streams."
- REPLACE "I tested only with the `vivid` virtual webcam, not a physical one." WITH "I tested only with the `vivid` virtual webcam."

### Reader

1. Qubes Video Companion streams video from `/dev/video0` even when a qube requests an unsupported webcam port. The sender reports an error but continues streaming.

2. A receiving qube allowed to make the request gets video from a camera it didn't request. Users sharing the supported `dev-video0` port normally aren't affected.

3. The linked PR adds the missing exit after the error message. Unsupported requests return status 1 and receive no video.

4. The sender already detects unsupported ports. Exiting at that point enforces the existing restriction without changing normal webcam sharing.

5. I'd check whether the default policy permits unsupported port requests or whether this requires a custom policy. I'd also check that the supported port still works and that rejected requests leave no webcam session running.

6. “The normal share still streams.” I skimmed this because the summary already distinguishes normal sharing from the failing case.

7. There is no “Testing and verification” section. I'd open “Decisive lines from the run” to check the before and after exit statuses, byte counts and successful normal share.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Qubes Video Companion streams video even when given an unsupported webcam port. The report flags this as a low-priority bug.

2. Video streams when the requested port is unsupported. Who is affected and what they see are not stated.

3. Not stated.

4. Not stated.

5. What makes a port unsupported? Which webcam supplies the video in that case? Should the request fail, and do supported ports still work after the fix?

6. None. I read the whole title.

7. Yes. I’d want to see which port was requested and which camera actually streamed. No testing section is visible here.
