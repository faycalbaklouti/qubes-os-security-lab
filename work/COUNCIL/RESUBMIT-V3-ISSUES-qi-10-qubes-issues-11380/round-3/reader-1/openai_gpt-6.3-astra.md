1. Qubes Video Companion streams from `/dev/video0` even when a qube requests an unsupported webcam port. The sender reports the error but continues streaming. Normal webcam sharing is unaffected.

2. A receiving qube allowed to make the webcam call gets video from the supported camera when it requests an unsupported port. It should receive no video.

3. QubesOS/qubes-video-companion#48 makes the sender exit after reporting an unsupported port.

4. The sender already detects unsupported ports. Exiting there prevents it from continuing to stream from `/dev/video0`.

5. I'd check that an unsupported request returns a failure status and sends zero bytes, and that a valid request still streams. I'd also check whether the default policy permits unsupported ports or whether this requires a custom policy.

6. “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.”

7. There's no “Testing and verification” section. I'd open “Decisive lines from the run” to check the fixed call's exit status and byte count against the original result.
