1. This is an investigation into an intermittent Tor Browser startup freeze in preloaded Whonix disposables. Two machines failed to reproduce it, so the report provides a way for the affected user to capture the missing evidence and records three separate reliability problems.

2. A Qubes-Whonix user sometimes gets a Tor Browser 16.0.4 window that ignores input and stops repainting while its main thread consumes CPU. They have to power off the disposable and start another.

3. It publishes the test results and a script that captures the browser's main-thread stacks without root or ptrace. It also documents an unverified workaround and three tracker findings. There is no fix for the reported freeze.

4. The cause is unknown, and Whonix blocks the usual debugger attachment. Gecko's built-in profiler can collect stacks even when the main thread is stuck, so the reporter can capture evidence that the lab couldn't obtain.

5. I'd check the capture kit's privacy guarantees, particularly whether a late profile write can leave sensitive data behind. I'd also ask whether the freeze-rate estimates account for the single observation per start and the six CPU-capped runs where the detector couldn't meet its CPU threshold. Can the next experiment reproduce the reported clock step **before** launch?

6. I would have skimmed these sentences:

   > Both `bug:low` tags are proposals without separate priority review because the notes stay here.

   > The script generates [`rates.md`][rates] from the logs, one row per batch.

   > A second model family confirmed zero freezes in the 116 logged starts and ran 20 more on the second machine.

   > Its [two verdicts][work] requested and confirmed the corrections below, now reflected here and in the proof folders.

   > Written with AI assistance: Claude Opus 5.5 ran the tests, wrote the scripts, the capture kit and this page, and recounted its numbers from the logs, Gemini 4 Neon checked the records, repeated the test on the second machine and reviewed the final kit, GPT 6.3 Astra reviewed the earlier kit versions and this page, and no person re-ran the tests.

7. There is no collapsed “Testing and verification” section in the rendered text. I'd open the linked detector and capture-kit checks because the negative result depends on what the detector can catch, and the reporter needs to know what is safe to share.
