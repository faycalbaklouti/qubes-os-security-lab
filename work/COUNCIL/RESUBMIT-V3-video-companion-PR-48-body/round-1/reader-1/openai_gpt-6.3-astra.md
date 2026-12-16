1. The webcam sender reports an unsupported port but continues streaming from the default camera. This PR makes it stop instead.

2. Someone requesting `dev-video1` gets video from `dev-video0` despite the error message. They may share a camera they didn't intend to use.

3. The sender exits with status 1 immediately after reporting the unsupported port. Normal sharing still uses the default camera.

4. Commit `4dcf565` establishes that only `dev-video0` should be accepted. Exiting with status 1 matches the other argument checks in the same function.

5. I'd check that an unsupported port fails before the sender opens the camera, and that both an omitted port and an explicit `dev-video0` still work.

6. “Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I'd want to see that the receiver actually got video from the wrong camera before the fix, received none afterward, and could still use normal sharing.
