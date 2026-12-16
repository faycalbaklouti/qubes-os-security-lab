# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11380/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a qube requests another port, such as `qvc.Webcam+dev-video1`, it still receives the stream from `/dev/video0`." WITH "A qube that requests any other port still receives video from `/dev/video0`."
- REPLACE "If there's no real webcam, run this in `webcam-qube` as root:" WITH "Without a physical webcam, run as root in `webcam-qube`:"
- REPLACE "With the fix, the call exits with status 1 and sends 0 bytes. The normal share still streams." WITH "With the fix, the normal share still streams."

### Reader

1. Qubes Video Companion streams from `/dev/video0` even when a qube requests an unsupported webcam port. The sender reports the error but continues streaming. Normal webcam sharing is unaffected.

2. A receiving qube allowed to make the webcam call gets video from the supported camera when it requests an unsupported port. It should receive no video.

3. QubesOS/qubes-video-companion#48 makes the sender exit after reporting an unsupported port.

4. The sender already detects unsupported ports. Exiting there prevents it from continuing to stream from `/dev/video0`.

5. I'd check that an unsupported request returns a failure status and sends zero bytes, and that a valid request still streams. I'd also check whether the default policy permits unsupported ports or whether this requires a custom policy.

6. “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.”

7. There's no “Testing and verification” section. I'd open “Decisive lines from the run” to check the fixed call's exit status and byte count against the original result.
