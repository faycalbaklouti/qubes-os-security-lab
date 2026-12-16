# Council RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-body, round 1 (prose, v4l2loopback/v4l2loopback), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 32 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-body/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A program writing to a v4l2loopback device can queue a frame that claims to be much larger than its buffer." WITH "A v4l2loopback writer can queue a frame whose reported size far exceeds its buffer."
- REPLACE "The next process that reads from the device then hits a kernel BUG and is killed." WITH "The next reader hits a kernel BUG and is killed."
- REPLACE "This happens with formats that have no fixed image size, such as MJPEG, or the default format before the first S_FMT." WITH "This affects variable-size formats such as MJPEG and the default format before the first S_FMT."
- REPLACE "For these formats, `vidioc_qbuf()` stores the writer's `bytesused` unchanged, while the other branch clamps it to `sizeimage`." WITH "Here `vidioc_qbuf()` stores `bytesused` unchanged. The other branch clamps it to `sizeimage`."
- REPLACE "This change clamps `bytesused` to the buffer length, which is the same bound `write()` already uses. The stored value is clamped, so QUERYBUF reports the clamped size too." WITH "Clamp the stored `bytesused` to the buffer length, as `write()` does. QUERYBUF then reports the clamped size too."
- REPLACE "I didn't test a kernel built without hardened usercopy, and the reproducer and full logs are on the" WITH "I didn't test without hardened usercopy. The reproducer and full logs are on the"

### Reader

1. A writer can queue a frame that claims to contain more data than its buffer holds. The patch limits the recorded frame size so a reader can safely copy it.

2. The next process to read the frame hits a kernel BUG and is killed. This affects variable-size formats such as MJPEG and the default format before the first `S_FMT`.

3. `vidioc_qbuf()` caps `bytesused` at the buffer length. Both `read()` and `QUERYBUF` then use the capped value.

4. This matches what `write()` already does and corrects the size where it's stored, so both consumers see the same value.

5. I'd check why the buffer length is the right bound here rather than `sizeimage`, which the other branch uses. I'd also ask whether the default format was retested after the fix. The visible after-test summary mentions only MJPEG.

6. I skimmed “The other branch clamps it to `sizeimage`.” I also skimmed the long ffmpeg command in the normal-use summary.

7. Yes. I'd want to see the before and after results for both affected cases, and whether valid MJPEG frames retain their actual sizes.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-body/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Clamp bytesused of queued output buffers to buffer length" WITH "Cap bytesused at buffer length when queuing output"

### Reader

1. This is about the size of the video payload reported when queuing an output buffer. The driver should cap that size at the buffer’s capacity.

2. The title implies that `bytesused` can exceed the buffer length. The consequences and who is affected are not stated.

3. It caps `bytesused` at the buffer length when queuing output.

4. Not stated.

5. Why clamp an oversized value rather than reject the buffer? I’d check that valid payload sizes pass through unchanged and that capture clients receive the corrected size.

6. None.

7. Yes. I’d want to see the behavior before and after the fix, including a normal streaming test. No such section is visible in the supplied text.
