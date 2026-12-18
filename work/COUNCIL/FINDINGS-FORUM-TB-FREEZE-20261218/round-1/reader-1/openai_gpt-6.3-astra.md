1. A Qubes-Whonix user reported intermittent Tor Browser freezes when opening preloaded disposables. The investigation couldn't reproduce the freeze on either test machine, so it provides a tool to capture the browser's stack when it happens to the reporter.

2. Tor Browser 16.0.4 sometimes opens with an unresponsive window that ignores input and stops repainting. Its main thread consumes about 60% CPU. The reporter has to shut down the disposable and open another. No other affected users were identified.

3. The change documents the investigation and adds a capture kit that uses Gecko's built-in profiler without root or ptrace. It also describes an unverified workaround and records three separate reliability problems. It doesn't fix the reported freeze.

4. Whonix blocks ptrace, and the investigators couldn't reproduce the freeze themselves. Gecko handles profiling requests on a background thread, which lets the reporter collect a stack even when the main thread is stuck.

5. I'd check whether the detector can distinguish a freeze when the disposable is capped at 25% of one core, given its 30% CPU threshold. I'd also ask whether the clock hypothesis was actually tested as stated: the hypothesis says *before* startup, but the observed clock adjustments came *after*. Finally, I'd check the capture kit's privacy guarantees, especially what happens if Gecko writes another raw profile after the 20-second cleanup window.

6. I would have skipped these sentences:

   > Both `bug:low` tags are proposals. Neither note goes upstream, so neither had a separate priority review.

   > The table script generates [`rates.md`][rates] from the logs, one row per batch.

   > The [two verdicts][work] requested corrections and then confirmed them in the published records. This page and the proof folders use the corrected counts.

   > The first machine ran 116 starts, the kit and the gdb checks; the second ran 20 starts.

   I also skimmed most of the correction table because the preceding sections already give the corrected figures.

7. There is no “Testing and verification” fold in the rendered text. I'd open the linked detector and capture-kit checks because the negative result depends on what the detector can catch, and the reporter needs to know what the kit might disclose.
