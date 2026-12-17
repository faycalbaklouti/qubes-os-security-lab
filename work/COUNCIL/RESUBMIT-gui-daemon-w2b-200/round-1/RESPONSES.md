# Responses, RESUBMIT-gui-daemon-w2b-200 round 1 (plan)

Author: Claude Opus 5.5 (this lane). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done. Choice after this round: B (two commits in the open PR); the judge may still withdraw.

## GPT 6.3 Astra

- B1 (withdraw under C0.2): rejected for the revision, the final call stays with the judge. The two valid critics disagree; Neon chose B with maintainer evidence. ben on qubes-devel (http://www.mail-archive.com/<email>/msg06014.html): "prefer PRs that were already submitted. This way, PRs do get merged, instead of accumulating". marmarek's msg06016 sets priorities for new work, and he labels low-priority PRs instead of closing them. The PR fixes an abort on input from a qube (marmarek on https://github.com/QubesOS/qubes-gui-daemon/pull/82: "No, abort() definitely is not warranted in this case.") and a memory growth a qube can drive in dom0. This lane's brief asks to revise or keep each PR. The queue item says the judge may withdraw instead.
- B2 (two problems in one PR): rejected with reason. Both fixes are in the cork handling of `vchan_rec_callback()` and both are already in this open PR. They stay as two separate commits (https://doc.qubes-os.org/en/latest/developer/code/source-code.html "Never mix different changes into one commit!"; ben-grande on https://github.com/QubesOS/qubes-core-admin/pull/905). Splitting them would open a second code-analysis PR, which C0.2 and the user's stop on new non-security submissions rule out. Your NB4 also prefers two commits.
- NB1 (local checks over D), NB2 (one helper for six callers), NB3 (reject A), NB4 (reject C): agreed.
- NB5 (verification): accepted. Base `4d8c2519` recorded; the exact CI `black` command; the Python tests once per tree; the merge build with #198's queued revision kept apart from the proof of this revision. The reconnect case is dropped from the claims (Neon B3).
- NB6 (subject 1): partly; the subject now says what the commit achieves, "pulse: avoid abort on cork commands without playback stream", and the body says the requested state is still stored.
- NB7 (opening), NB8 (leak wording): accepted for FACTS.md and the commit messages ("pacat-simple-vchan never drops it").
- NB9 (56 MB from an earlier run): accepted; only numbers from the new run go into texts.
- NB10 (Option C sentence): fixed in PLAN.md.
- NB11 (#11330): accepted; neither new commit references it, and FACTS.md drops it from the body.

## Gemini 4 Neon

- B1 (subject 1 says "ignore"): fixed, see GPT NB6.
- B2 (tests don't prove each abort; flood pacing; reconnect): accepted. (1) The post-drain case runs twice per arm, once sending only CORK after the close and once only UNCORK, so each abort shows on `main` (the test program gets a mode argument). (2) The flood becomes 5 rounds of 100,000 UNCORK with 4 s pauses, RSS sampled after each pause: growth per round on `main`, a plateau on the revision. (3) The reconnect case leaves the PR (B3). After a restart the agent sends its current playback state when the record vchan connects (`qubes-pw-module.c`, initial control commands), so the PR claims nothing about the stored value surviving a restart.
- B3 (sibling sites): accepted as analysis. In the reconnect window `play_stdio_event` stays registered and `vchan_play_callback()` passes NULL to `pa_stream_writable_size()`, so playback data aborts there too, and so does the record stream with the microphone attached. This PR doesn't fix that window, and commit 1 no longer mentions it; the owner fix is in `pulseaudio_reconnect()` (stop watching both vchans until the context is ready), a separate change for the tracker. `pa_context_drain()` leaks one operation per playback EOF, a bounded leak, also a tracker note; commit 2 stays on the cork operations a qube can trigger without bound.
- B4 (PR text plan; #187): accepted. FACTS.md gives the new title (no "coalesce"), the `[bug:mid]` tag for the judge to re-rate, the body order (symptom first, both fixes, folded traces, trailers, no #11330, no security claim). #187 is replaced by the reasons in GPT B2 above.
- NB1 (log line when there is no stream): kept for size. The combined condition logs "Stream already corked", which `main` already logs for a stream that isn't connected yet; a separate branch would add lines for a log message. #180 was about an error message for a separate error.
- NB2 (flood impact): accepted; the tracker note says a flood costs dom0 CPU time and one log line per command while the loop runs.
- NB3 (must-keep list, NULL return, CI details): accepted. With the qube's real agent: two playbacks with a pause (uncork, drain, cork, uncork), the microphone attached, recording and detached (START and STOP), and a restart of the qube's PipeWire (EOF, start over, playback again). The NULL return comes from libpulse `stream.c:2319` (`PA_CHECK_VALIDITY_RETURN_NULL` when the stream isn't READY) and `operation.c:67` asserts on NULL; it isn't observable from outside. No Python changes; the exact `black` command runs anyway. The package is `qubes-audio-daemon`; the installed set is recorded and restored.
- NB4 (D0 in PLAN.md): fixed.
