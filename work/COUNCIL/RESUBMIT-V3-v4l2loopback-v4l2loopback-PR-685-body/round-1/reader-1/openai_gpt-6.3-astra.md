1. A writer can queue a frame that claims to contain more data than its buffer holds. The patch limits the recorded frame size so a reader can safely copy it.

2. The next process to read the frame hits a kernel BUG and is killed. This affects variable-size formats such as MJPEG and the default format before the first `S_FMT`.

3. `vidioc_qbuf()` caps `bytesused` at the buffer length. Both `read()` and `QUERYBUF` then use the capped value.

4. This matches what `write()` already does and corrects the size where it's stored, so both consumers see the same value.

5. I'd check why the buffer length is the right bound here rather than `sizeimage`, which the other branch uses. I'd also ask whether the default format was retested after the fix. The visible after-test summary mentions only MJPEG.

6. I skimmed “The other branch clamps it to `sizeimage`.” I also skimmed the long ffmpeg command in the normal-use summary.

7. Yes. I'd want to see the before and after results for both affected cases, and whether valid MJPEG frames retain their actual sizes.
