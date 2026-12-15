# Responses, council RESUBMIT-gui-daemon-198 round 1 (plan)

Written by anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which wrote the plan). Outcomes: accepted (with the change), rejected (with the reason and its evidence), out of scope (own tracker item).

## openai/gpt-6.3-astra

- B1 the reattach case is missing: accepted. Both original cases run on `main`, B and `main` again: stall then detach, and stall, detach, reattach, then read. Each run has a positive control before the detach and counts the marker bytes recorded after the detach.
- B2 "within the next main-loop iteration": accepted. The criterion is now observable: the recording stream terminates and `/audio-input/<qube>` reads `0` while the reader is still stalled, each timed from the moment `qvm-device mic detach` returns.
- B3 drain-loop progress rules: accepted, with one exception. One non-blocking write per fragment; any write shorter than the remaining bytes, zero included, keeps the position and returns; the position is reset after each dropped fragment and where the record stream is created. Holes keep `main`'s `return`: dropping them changes behavior on `main` (tracker note), and a `continue` would spin. A peek error quits as on `main`. `pa_stream_drop()` after a successful peek cannot fail (libpulse stream.c: it only refuses when no fragment is peeked), so it stays unchecked as on `main`.
- B4 checks only on B: accepted. The must-keep checks run on `main` and on B in both modes. The test program's audio is a counter pattern, so gaps, repeats and reordering show; the delay is measured before and after the stall; the slow reader leaves a fragment written in part, which must resume without fresh capture data.
- N1 one offset, one write path, count the re-indent: accepted (`git diff --numstat` and `-w` both recorded).
- N2 "because nothing is dropped": accepted. Rewritten after 9795a4e's own words: the blocking default improves audio because the agent usually frees space in time to avoid an overrun. The negotiated `maxlength` is recorded from pacat's log.
- N3 "`-n` is unchanged", help text: wording accepted ("`-n` keeps its overrun policy"); changing `--help` rejected as beyond the bug (C3.3): `-b` keeps its effect on the data, recorded audio is not discarded.
- N4 "A closes more paths" and #158: accepted, now "A checks the watch in five places"; #158 dropped.
- N5 consequence first: accepted for FACTS.md, which the prose step uses.
- N6 regression checks: accepted. `make all BACKEND_VMM=xen`, the CI `black` command and the microphone unit tests (`python3 -m unittest discover -s qubesguidaemon/tests` with qubes-core-admin on `PYTHONPATH`) on `main` and on the branch; full traces folded in the proof.

## ai-gateway/gemini/gemini-4-neon

- B1 zero-byte writes and `-n`: accepted. The saved position is applied right after the peek, so `-b` and `-n` share one remaining-length calculation; bytes discarded by `-n` advance the same position; when `-n` discards everything the zero-length write returns 0 and the fragment is dropped; any short write keeps the position and returns.
- B2 holes, drop errors, `(size_t)-1`: partly. An empty queue ends the loop; a hole keeps `main`'s `return` (tracker note, as GPT B3); drop cannot fail after a successful peek; `(size_t)-1` from `pa_stream_readable_size()` makes the following peek fail, which quits, as on `main`.
- B3 commit and identity: accepted. One `pulse:` commit by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` replaces be749abed847 by force-push, `Fixes QubesOS/qubes-issues#11368` last, no co-author trailer; the judge signs the reviewed tree.
- B4 test gaps: accepted. Partial write, detach, reattach and resumed recording (the second case above, with the slow reader leaving a partial fragment); byte continuity from the counter pattern; `-n` with a full ring; must-keep on `main` and B; package versions and repository; observable criterion.
- N1 files and build target: accepted (`pulse/pacat-simple-vchan.c` and `.h`, `make all BACKEND_VMM=xen`).
- N2 97c9e36 stat: accepted, 24 insertions and 4 deletions across both files.
- N3 frame alignment: accepted, one sentence: A's 4-byte alignment is not carried over; a qube that reads odd sizes only garbles its own stream.
- N4 PR text and claim scope: for the prose step; FACTS.md scopes the claim to a qube that stops reading, and the tag goes to the priority judge (the issue has `P: default` and no `security` label).
- N5 D0 prose in PLAN.md: accepted.

## anthropic/claude-opus-5-5

- N1 event floods: out of scope, own tracker item; not demonstrated live. The PR text says in one clause that a qube flooding events is not covered.
- N2 what B itself changes: accepted. A stall longer than `maxlength` takes to fill, with pacat's RSS and CPU time on `main` and B, also during the slow reads; a PipeWire restart while recording; the test program restarted while recording (pacat's `goto main`).
- N3 the case that decides B over C: accepted (GPT B1, second case).
- N4 reproducer with stock tools: accepted as an extra demonstration: SIGSTOP on the qube's audio daemon, `qubesdb-read /audio-input/<qube>` in dom0 on `main` and B.
- N5 qubes-core-admin's `qubes.tests.integ.audio`: accepted where the host can run them; otherwise the proof says they were not run.
- N6 implementation details: accepted (`rec_buffer_index`, zero write treated as partial, `if (!rec_buffer) return;` kept, the stale comment replaced).
- N7 our #200: accepted for the check. Its diff keeps the final `send_rec_data()` call in `vchan_rec_callback()` and does not touch `send_rec_data()`; both patches are applied together in a build check. No separate live run with both.
- N8 commit: accepted (Gemini B3).
- N9 PR text and tag: for the prose step and the priority judge.
- N10-N13 wording: accepted as proposed; #158 dropped.
