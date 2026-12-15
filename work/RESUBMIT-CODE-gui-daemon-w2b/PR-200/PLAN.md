# Plan: QubesOS/qubes-gui-daemon#200 revision

## Problem

The audio daemon for a qube aborts when the qube sends CORK or UNCORK after closing its playback vchan. The daemon has freed the playback stream by then, and libpulse asserts on the NULL pointer. The abort also ends the daemon's restart loop, so the qube stays without audio.

The daemon also never drops the reference that `pa_stream_cork()` returns, so a qube that keeps sending cork commands makes it grow in dom0.

## Owner and places

- `vchan_rec_callback()` handles the commands. `play_stream` is created in `context_state_callback()` (READY) and set to NULL in `stream_drain_complete()` and `pulseaudio_reconnect()`; the record-vchan watch stays registered through both.
- The reconnect window has more NULL-stream sites than the cork commands: `vchan_play_callback()` passes `u->play_stream` to `pa_stream_writable_size()`, and the record stream asserts in `send_rec_data()` with the microphone attached. Their owner is `pulseaudio_reconnect()`, which keeps both vchan watches registered. That window is out of scope here (tracker note); this PR fixes the post-drain window, where the cork commands are the only site (playback vchan events there go to `start_drain(u, NULL)`, which quits cleanly).
- Places this patch will change: the CORK and UNCORK cases of `vchan_rec_callback()` (commit 1); the 6 `pa_stream_cork()` calls, through one helper (commit 2).
- Existing idioms: c6ce403 added `u->rec_stream &&` before `pa_stream_is_corked()` for the same assertion; `start_drain()` and `playback_stream_drain()` drop the reference of their `pa_operation`; `play_corked` already stores a cork request for a stream that isn't connected yet and the READY handler applies it.
- `pa_stream_cork(`: 6 places on base; 1 on head (the helper) plus 6 calls of `stream_cork(`.

## Options

A. Keep the head: guard, helper, and coalescing of each batch of commands (+65 -45). Coalescing reorders how mixed commands take effect and only lowers the cost of a flood that a qube aims at its own daemon.
B. Two commits: (1) in CORK and UNCORK, skip the libpulse call while `play_stream` is NULL and keep `play_corked` (+3 -2); (2) `stream_cork()`, which drops the operation's reference and accepts a NULL result, used at the 6 call sites (about +13 -6).
C. As B in one commit: one commit would combine two fixes that can be reviewed and reverted on their own (C1.6).
D. Stop watching the record vchan while there is no playback stream (free `rec_stdio_event` in `pulseaudio_reconnect()` and after the final drain). This handles the state at its owner and would also cover the record stream, but it changes the reconnect design and the protocol timing; not what the PR showed.
E. Withdraw (found by code analysis, no user report). Not recommended: the PR is open, the rewritten diff is small, and the abort and the leak are real; the judge may still choose it.

## Maintainers' preference, with evidence

- c6ce403 (Demi Marie Obenour, merged 2022): the use-site NULL check for the same libpulse assertion.
- QubesOS/qubes-gui-daemon#82, marmarek: "No, abort() definitely is not warranted in this case."
- Separate commits for separate changes: https://doc.qubes-os.org/en/latest/developer/code/source-code.html ("Never mix different changes into one commit!"), ben-grande on https://github.com/QubesOS/qubes-core-admin/pull/905. Both fixes are already in this open PR; splitting them would open a second code-analysis PR (C0.2).
- Repository guide, section 8: avoid introducing `abort()`; keep changes in the file's style (`{` on the signature line in `pulse/`).

## Choice

B. Commit 1 "pulse: avoid abort on cork commands without playback stream", commit 2 "pulse: unref the operation returned by pa_stream_cork()". Tracker notes: the reconnect window (playback data, the record stream, the duplicate watch after a reconnect), the `pa_context_drain()` operation leaked once per playback EOF, and the per-command CPU time and log line of a flood. The wrong reference to QubesOS/qubes-issues#11330 goes.

## Verification

- `make all BACKEND_VMM=xen` (`-Werror`) and `black` in a Fedora 41 container with the Qubes R4.3 repositories, on `main`, on each commit, and with #198's revision applied on top (merge check).
- RPMs from `rpm_spec/gui-daemon.spec.in` on a bare-metal Qubes OS 4.3.2 dom0 without KSM, under its lock; `main`, the revision, `main` again; official 4.3.20-1 reinstalled at the end, `rpm -V` clean.
- A test program in a throwaway qube serves the audio vchans in place of the agent: (a1) close the playback vchan, then send only CORK; (a2) the same with only UNCORK, so each of the two asserts shows on `main`; (b) 5 rounds of 100,000 UNCORK with 4 s pauses, RSS sampled after each pause (growth per round on `main`, a plateau on the revision). On `main`, also check that no daemon runs for the qube after the abort.
- Must keep working, with the qube's real PipeWire agent: two playbacks with a pause (uncork, drain, cork, uncork), microphone attached with recording and detach (START, STOP), and a restart of the qube's PipeWire (EOF, start over, playback again).
- `git diff --shortstat` against `main` before (65+ 45-) and after (15+ 7-).

## After round 1

Choice B kept (Neon chose B; GPT chose withdrawing, answered in RESPONSES.md, the judge may still withdraw). Changes: the reconnect window is no longer claimed (other NULL-stream sites there, tracker note); verification split per command and paced; must-keep list extended; subjects and #11330 fixed. Answers in `COUNCIL/RESUBMIT-gui-daemon-w2b-200/round-1/RESPONSES.md`.
