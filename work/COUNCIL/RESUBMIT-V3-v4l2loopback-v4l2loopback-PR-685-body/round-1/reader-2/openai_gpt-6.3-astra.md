1. This is about the size of the video payload reported when queuing an output buffer. The driver should cap that size at the buffer’s capacity.

2. The title implies that `bytesused` can exceed the buffer length. The consequences and who is affected are not stated.

3. It caps `bytesused` at the buffer length when queuing output.

4. Not stated.

5. Why clamp an oversized value rather than reject the buffer? I’d check that valid payload sizes pass through unchanged and that capture clients receive the corrected size.

6. None.

7. Yes. I’d want to see the behavior before and after the fix, including a normal streaming test. No such section is visible in the supplied text.
