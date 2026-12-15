# Facts for the text of QubesOS/qubes-gui-daemon#200 (revision of 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (tree `ef5f0f0a`) and the bare-metal logs. Nothing here is taken from the body now on the PR. The thread had no comment and no review (GitHub snapshot of 2026-12-15T11:00:23Z).

Places: V visible, F fold, P proof folder only, X drop; reasons S symptom, C cause, W why this fix, T verification, L limit, R reference. `PROOF_URL` stands for `proofs/QubesOS__qubes-gui-daemon__200-revision/` once published (in this lane `proof-for-publish/QubesOS__qubes-gui-daemon__200-revision/`).

## The change as it is now

- Two commits (ids in `push.md`), tree `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6`, parent `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`). They replace the PR's only commit `91b48a02a2d0c0a47007382fb83bb1f895e35afb`.
- Diff against `main`: `pulse/pacat-simple-vchan.c` only, 15 insertions, 7 deletions. The PR head had 65 insertions and 45 deletions: it also merged each batch of commands into one, which changed how mixed commands take effect; that is gone.
- Commit 1, "pulse: avoid abort on cork commands without playback stream": the CORK and UNCORK cases of the record-vchan handler skip the libpulse call while there is no playback stream and keep the requested state (3 lines changed).
- Commit 2, "pulse: unref the operation returned by pa_stream_cork()": one helper that drops the reference (and accepts a NULL result), used at the 6 call sites.
- Title: the current one names the removed merging ("guard post-drain cork and coalesce command floods"). A title for both commits, for example "pulse: fix abort and memory leak in cork command handling", plus the tag. Kind `bug` (a qube can only abort or grow its own audio daemon; denial of service, no other effect shown). Priority for the judge: no user report; the leak lets a qube grow a dom0 process by about 10 MB per 100,000 commands until the qube stops; the tag is `[bug:mid]` today.
- Remove "Related to QubesOS/qubes-issues#11330": that issue is about `parse_cmdline_prop()`, not audio. There is no issue for this PR.

## Facts

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | The audio daemon of a qube (`pacat-simple-vchan`, in dom0 by default) aborts with a core dump when the qube sends CORK or UNCORK after closing its playback vchan. libpulse prints `Assertion 's' failed at ../src/pulse/stream.c:2802, function pa_stream_is_corked(). Aborting.` for CORK and the same at `stream.c:2312, function pa_stream_cork()` for UNCORK. | V [S] | `logs/t200w.log`, arms `w2bmain` and `w2bmain-again` |
| 2 | Who hits it: a qube whose audio agent sends cork commands between the end of its playback vchan and the daemon's restart. The qube's own PipeWire agent didn't do that in these runs (two playbacks, recording and an agent restart, no abort), so it is what a misbehaving or compromised qube can do to its own audio daemon. | V, one clause | `logs/t200r.log` |
| 3 | Cause of the abort: after the drain that follows the end of the playback vchan, the daemon frees the playback stream, but it keeps reading the record vchan until its connection to the audio server is closed. CORK and UNCORK then pass a NULL stream to libpulse. | V [C] | `pulse/pacat-simple-vchan.c` on `main`: `stream_drain_complete()`, `vchan_rec_callback()`, `PA_CONTEXT_TERMINATED` |
| 4 | The leak: `pa_stream_cork()` returns an operation with a reference for the caller, and the daemon never drops it; each successful call leaks one. | V [C] | the diff; libpulse `pa_operation_new()` takes a reference for the caller |
| 5 | The fix follows the repository's own idioms: the use-site NULL check is how c6ce403 ("Prevent PulseAudio assertion failure") fixed the same assertion for the record stream; dropping the reference is what the callers of `pa_stream_drain()` already do. The requested cork state is still stored and applied when the stream is ready, as for a stream that isn't connected yet. | V [W], one sentence | c6ce403; `start_drain()`, `playback_stream_drain()` |
| 6 | Result, one table: after the qube closes its playback vchan, CORK only: `main` aborts (exit 134, core dump) / revision: no abort / `main` again aborts. UNCORK only: same pattern. RSS of the daemon 3.5 s after each of 5 rounds of 100,000 UNCORK commands: `main` 11,180 kB before, then 12,868, 26,888, 38,720, 48,540, 60,860 kB; revision 14,840 kB before and after every round; `main` again 14,724 kB before, then 16,684, 28,648, 40,984, 54,124, 64,812 kB. | V [T], table of 3 rows | `logs/t200w.log` |
| 7 | How the revision ends those cases: with only UNCORK it starts over and waits for the qube's agent (still running after 15 s, no core dump); with only CORK it starts over, then exits with status 1 because the test program that served the vchans had gone (`libvchan_client_init_async_finish: Invalid argument`), as in every run where that program exits. | F | `logs/t200w.log`, `logs/pacat-200pd-*-w2b200.log` |
| 8 | Where it ran: Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2, Xen 4.19.6, PipeWire 1.2.8, KSM off (it matters for the RSS numbers); RPMs built from `main` and from this branch with `rpm_spec/gui-daemon.spec.in`, installed in turn; the 4.3.20-1 set installed before was restored at the end (header digests match, `rpm -V` clean). A test program in a throwaway qube served the two audio vchans in place of the agent; the daemon ran with the arguments `qvm-start-daemon` uses. | V [T] one sentence; details F | `logs/t200w.log`, `kit/` |
| 9 | Must keep working, with the qube's own PipeWire agent in a fresh qube, on the revision and on `main`: two playbacks with the cork and uncork between them, microphone recording (589,824 bytes, 327,724 of them the injected test signal, on the revision), the agent restarted and the daemon reconnected (same process, no core dump). | V, one sentence | `logs/t200r.log` |
| 10 | Build: `make all BACKEND_VMM=xen` with `-Wall -Wextra -Werror` in a Fedora 41 container with the Qubes R4.3 repositories: 12 compiler calls, 0 warnings, on `main`, on each commit and on the branch merged with the queued revision of #198 (a6e4c06b, no conflict); `black` leaves 4 files unchanged; Python tests 9 of 9. | F | `build/` |
| 11 | Not tested: a separate AudioVM (sys-audio), and the daemon's reconnect to a restarted dom0 audio server (in that window more NULL-stream calls remain; a separate change). | V [L], one sentence | `TRACKER-NOTES.md` note 2 |
| 12 | The merging of command batches that the first version had, and why it went | X | D2.9 |
| 13 | The qube-side test program hung once (blocking send after the daemon closed the vchan) and was stopped by hand; the daemon was waiting for the qube as designed | P | proof README |
| 14 | No issue line. | R | — |

## Models (for the `Models used:` line; from the attribution record and this lane's transcript)

- finding: unknown (the attribution record ties no session to it)
- verification: Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec; this lane's bare-metal runs, 15 Dec)
- patch: Claude Opus 5.5 (the posted commit and this revision)
- review: GPT 6.3 Astra and Gemini 4 Neon (council RESUBMIT-gui-daemon-w2b-200); Gemini 4 Carbon was asked in each round and timed out
- text: the prose step (the body on the PR now is by Claude Opus 5.5 and Gemini 4 Neon)
