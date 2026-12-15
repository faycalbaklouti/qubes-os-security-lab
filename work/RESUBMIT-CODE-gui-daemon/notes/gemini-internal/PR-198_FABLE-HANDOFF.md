# Internal handoff for Fable 5.2 writer: QubesOS/qubes-gui-daemon#198

Written by: `ai-gateway/gemini/gemini-4-neon` (internal lane note only, after `anthropic/claude-fable-5-2` hit Anthropic out-of-credit at `2026-12-14T15:05Z` and the retry engine switched this session to Gemini). Not submitted text and not user-facing documentation.

## Completed by `anthropic/claude-fable-5-2` before fallback

- `DECISION.md` (decision: **rewrite**) and `PLAN.md` in this folder and on `aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-gui-daemon/PR-198/`.
- Council plan round 1 (`RESUBMIT-gui-daemon-198/round-1`) finished with 3 valid critics (`openai/gpt-6.3-astra`, `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-opus-5-5`); synced to `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-gui-daemon-198/round-1/`. Result: `blocking` (8 blocking points; all 3 critics chose Option B with corrections).
- No edits made to `qubes-gui-daemon` yet; `wt-198` on `aws2` is clean at `origin/main` (`4d8c2519ec70`).
- Checked sibling PR `#200`: `pr200.diff` keeps `send_rec_data(u->rec_stream, u, false);` at the end of `vchan_rec_callback()` (no early return before it) and does not touch `send_rec_data()`, `vchan_rec_async_connect()`, or `connect_disconnect_rec_stream_locked()`.

## Points from council round 1 for the Fable 5.2 writer to resolve

Read all three round-1 critiques under `COUNCIL/RESUBMIT-gui-daemon-198/round-1/` before writing `round-1/RESPONSES.md` and revising `PLAN.md`:

1. **Non-blocking write loop and `-n` interaction (GPT and Gemini, blocking):**
   - Finish `u->rec_ctrl` in non-blocking mode (`libvchan_client_init_async_finish(u->rec_ctrl, false)`); leave `u->play_ctrl` unchanged.
   - Add one `size_t` field in `pulse/pacat-simple-vchan.h` (`rec_buffer_index`, matching the local it replaces) and reset it to 0 when creating `u->rec_stream` in `connect_disconnect_rec_stream_locked()` (and on stream teardown/reconnect if needed).
   - Replace the inner write loop in `send_rec_data()` with one non-blocking `libvchan_write()` call per fragment inside an outer drain loop.
   - Apply `u->rec_buffer_index` right after `pa_stream_peek()` so `-b` and `-n` share one remaining-slice calculation; advance `u->rec_buffer_index` by discarded bytes in `-n` mode; if remaining bytes reach 0 after `-n` discard, skip `libvchan_write()`, drop the fragment, reset `rec_buffer_index`, and continue; return without dropping whenever `libvchan_write()` returns `0` or a short count `< remaining` (storing the updated `rec_buffer_index`).
2. **PulseAudio peek holes, `pa_stream_drop` errors, and `pa_stream_readable_size` error return (GPT and Gemini, blocking; Opus non-blocking):**
   - Distinguish empty peek (`!rec_buffer && rec_buffer_length == 0`: exit loop without dropping) from a PulseAudio hole (`!rec_buffer && rec_buffer_length > 0`: drop, reset `rec_buffer_index`, continue).
   - Check `pa_stream_drop()` return value (log + `quit(u, 1)` on `< 0`) so the outer loop cannot spin on error.
   - Do not treat `(size_t)-1` from `pa_stream_readable_size()` as positive queued bytes (check explicitly or drive the loop from `pa_stream_peek()`).
3. **Commit history, identity, and wording (Gemini blocking; GPT and Opus non-blocking):**
   - Replace single unreviewed commit `be749abed847` by one unsigned force-pushed commit, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` (fixing the missing `133955468+` on `be749abed847`), no `Co-authored-by` trailer, `pulse:` lowercase subject <= 60 chars, short why-body noting `-b` retains its no-discard policy (citing `9795a4e` / `#138` accurately: DemiMarie reported better audio with `-b` and attributed it to fewer overruns) and `Fixes QubesOS/qubes-issues#11368`.
   - Decide explicitly on `-h` usage wording (`-b`/`-n`: GPT asked to update it; Opus and Gemini preferred leaving `--help` unchanged and stating so in the commit body).
   - Correct the `97c9e36` stat citation to 24 insertions, 4 deletions across `.c` and `.h`; drop `#158` as anti-polling rationale; clarify both vchans currently open blocking regardless of `-b`/`-n`.
4. **Verification plan gaps (all 3 critics, blocking + non-blocking):**
   - Run **both** original `#11368` cases (`slow_reader`: 2048 B / 55 ms, and `stall_reattach`: 0 B/s during detach + reattach before reading resumes) on `main`, B, and reverted `main`, with positive pre-detach `0x11` control, positive post-detach `0x5A` on baseline/revert, and `0` on B. Measure stream termination and `/audio-input/<qube>` -> `0` separately while the reader stays stalled (do not claim "within the next main-loop iteration").
   - Verify the step-4 `rec_buffer_index` reset directly (partial write -> detach -> reattach -> record).
   - Verify byte-level / distinguishable-frame continuity and latency recovery after stall on both `main` and B (and verify a pending fragment resumes on vchan read without fresh capture data).
   - Verify `-n` mode with a completely full ring (0 free space) on both `main` and B.
   - Add long-stall test past `maxlength` (record negotiated `maxlength`, RSS leveling off, and CPU near zero during stall and slow reads), PipeWire restart (`pulseaudio_reconnect()`), and qube restart (`goto main`).
   - Add stock-tools reproducer (`SIGSTOP` on the qube's audio daemon + `qubesdb-read /audio-input/<qube>`).
   - Check compatibility with PR `#200` (apply cleanly and test stall with both).
   - Test event-channel / command floods across detach on `main` and B to verify whether starvation reproduces (if so, record clearly in tracker / PR limitation clause or decide whether a second high-priority GLib source commit belongs here).
   - Run `make all BACKEND_VMM=xen` (install `qubes-gui-common-devel` in `rcgd-f41` or build via `rpmbuild`), `black -l80` on `qubesguidaemon` (confirmed clean on `origin/main`), `qubesguidaemon/tests/test_mic.py`, and if a dedicated test machine / private nested lab is available, `qubes.tests.integ.audio` (`TC_20_AudioVM_PipeWire`; note `SystemTestCase` should not disrupt shared `perf2bm` qubes).
   - Route the `[sec:high]` tag through the priority judge (issue `#11368` has `P: default` without `security` label).

## Remaining steps for the next Fable 5.2 lane

1. Write `round-1/RESPONSES.md`, revise `PLAN.md`, and run plan round 2 if needed until clean.
2. Implement the fix in `pulse/pacat-simple-vchan.c` and `pulse/pacat-simple-vchan.h` as Claude Fable 5.2, build with `make all BACKEND_VMM=xen` + RPMs, run `black -l80` and `test_mic.py`.
3. Run council `--kind patch` rounds until clean, then `--kind shape` on the exact final tree (`git rev-parse HEAD^{tree}` recorded).
4. Run the full 3-arm + regression live proof on `perf2bm` (under `LOCK`, logged in `/root/e2e/SWAP.log`, restored `rpm -V` clean, throwaway qubes removed) or a private nested lab once KVM capacity clears.
5. Write `PR-198/FACTS.md` (for the Opus prose step), `push.md`, bundle, and queue `pr-revision` in `JUDGE-QUEUE/items/` (`not_before`: now, since #198 has no reviews/comments by others).
