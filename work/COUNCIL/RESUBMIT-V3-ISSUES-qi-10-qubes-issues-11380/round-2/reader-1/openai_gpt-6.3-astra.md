1. Qubes Video Companion streams video from `/dev/video0` even when a qube requests an unsupported webcam port. The sender reports an error but continues streaming.

2. A receiving qube allowed to make the request gets video from a camera it didn't request. Users sharing the supported `dev-video0` port normally aren't affected.

3. The linked PR adds the missing exit after the error message. Unsupported requests return status 1 and receive no video.

4. The sender already detects unsupported ports. Exiting at that point enforces the existing restriction without changing normal webcam sharing.

5. I'd check whether the default policy permits unsupported port requests or whether this requires a custom policy. I'd also check that the supported port still works and that rejected requests leave no webcam session running.

6. “The normal share still streams.” I skimmed this because the summary already distinguishes normal sharing from the failing case.

7. There is no “Testing and verification” section. I'd open “Decisive lines from the run” to check the before and after exit statuses, byte counts and successful normal share.
