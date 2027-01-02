VERDICT: CHANGES_NEEDED

Keep both production fixes and the qrexec test. Leave `47bca114dfe8` in the tracker as proof, not in the upstream vchan series. That is the only change I request to the four-commit set.

## Approved trees

| Repository | Last included commit | Approved tree |
|---|---|---|
| qubes-core-qrexec | `56539f8569a4929f3b858a659342464fd85f9396` | `7c07f8ce881f6ef5a1cd7c44043e22cadb496148` |
| qubes-core-vchan-xen | `d81a52575cffd638749e48b297ae8e105ad61986` | `48e7be1bbb6396ed57aea03db38b27e0eaa95fc2` |

This is code and shape approval, not live release verification. I do **not** approve vchan tree `c570cacde122ae8eea691eed8d34cc70568c1025` for submission.

## Shape and provenance

`style-check --kind shape` failed on the vchan tip: 429 test code lines for 2 added production lines (214.5:1). The 818 insertions include a 491-line substitute for three Xen libraries. It relies on private state and counts calls to `xs_fileno()` as a proxy for entering a wait. Keep the synchronized tests intact as evidence rather than trimming away their checks to meet the limit. They belong upstream only if requested or replaced with a smaller native fixture.

The qrexec tip passed with one warning (107:7). I accept it: the pipe and timed feeder exercise real `ppoll()` retries that a normal socket accept cannot stage. The four cases cover an immediate connection, a delayed connection, a disconnect and a finite deadline. `run-tests:30` runs them with the socket backend.

Both chains match the requested bases, parents and trees. The qrexec fix `eacd0b8d653c` has tree `b9776f5bc70015b27865fa4eb8335034cbda4c2f`. Neither test commit changes its production blob. Both worktrees were clean and `git diff --check` passed. All four unsigned commits have the requested `faycalbaklouti` author and committer identity. All four `--kind commit-msg` checks had zero failures or warnings. Each export matches its message in `git format-patch --no-signature --stdout <base>..<tip>` byte for byte.

The CLI checks HEAD. I also ran the same shape rules with Git reads directed in memory to each fix SHA. Both fix-only trees had zero failures or warnings. Recheck the unmodified CLI on the selected vchan HEAD before submission.

## Production review

`libqrexec/vchan_timeout.c:12–76` sets one `CLOCK_MONOTONIC` deadline. After `POLLIN`, the server consumes the event and checks `libvchan_is_open()`. Only `VCHAN_CONNECTED` succeeds. `VCHAN_WAITING` returns to `ppoll()` with the remaining time; disconnect returns `-1`. Neither retries nor `EINTR` restart the budget. The normal Xen client binds and publishes its connected state before notifying. The async client branch is unchanged.

There is no idle retry on a drained channel. This is not rate limiting: continuous notifications can keep the loop busy, and `-w 0` deliberately has no deadline. The deadline cannot interrupt `libvchan_wait()` or the later handshake. As on base, the helper ignores the wait return and does not terminate on error-only poll flags. A disconnect reported after a wake is distinct from a silent peer disappearing before the first wake.

`vchan/io.c:149–215,322–366,411–448` changes only the internal poll set and watch handling. The public epoll fd still excludes the watch while the server waits for its first client. The separate ten-second preconnection polling loop and no-watch fallback remain. A live peer's watch-only event causes blocking I/O to poll again; a single-event wait may return so its caller can recheck. Death sets `peer_dead` and returns `-1`.

The code drains `xs_check_watch()`, not blocking `xs_read_watch()`, and frees each vector. Both Xen releases clear the notification pipe on the last queued event. Close releases the handle, queued events and epoll fd. I found no ordinary watch-driven spin or vector leak. A persistent descriptor error is not distinguished from readable data at `io.c:203–214`. This existing limitation for armed waits now also applies to unarmed waits.

## Verification limits

I checked Xen `RELEASE-4.19.6` and `RELEASE-4.22.1` in `tools/xenstored/{domain,watch}.c` and `tools/libs/store/xs.c`. The first build uses global `@releaseDomain` and rechecks the peer. The second uses `@releaseDomain/<domid>`, which the 4.22 C daemon matches exactly. This assumes a compatible daemon with `WATCHDEPTH` support, not just newer headers. The Qubes 4.22.1 RPM spec at `2b5ce0da2461` disables OCaml. I would not extend that conclusion to an older or global-only daemon.

I ran the pinned C tests through Clang 18 and LLVM pipes with warnings as errors. All four qrexec cases passed. All three vchan cases passed with each release's headers and flags. The combined mock driver connected normally and timed out without starting a handshake in its waiting case. Separate checks confirmed a quiet public fd at registration and preconnection release, normal zero-timeout connection, release readiness and draining after connection, and fd closure. Client retry followed by success or failure passed on base and tip with a stand-in client.

The mock accepts a path prefix and coalesces events. It cannot establish live delivery or CPU use. Its live-peer watch-only case exercises `libvchan_wait()`, not a blocked `recv`. The writer's `out/logs/evidence-final.log` records the base and revert failures. The two `socket-tests-{base,fix}.log` files show the same 123/128 passing names. Four failed on both; `test_exit_before_closing_streams` timed out on base and failed on `dc389b4`, which has the same production blob. I did not rerun that suite or verify zero regressions on live Qubes/Xen.

Independent reviewer: `openai/gpt-6.3-astra`, 2027-01-02.
