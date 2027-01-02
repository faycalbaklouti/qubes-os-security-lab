VERDICT: PASS

Shape: ship. No blocking findings or removals. The shared decoder keeps an invalid exit code from turning a local failure into success. It consumes the full payload of every frame it dispatches.

Reviewer: GPT-6.3 Astra. Author: Claude Sonnet 5.5 per `FIX_REPORT.md`.
Guide read: qubes-core-qrexec, 2027-01-02 14:52 UTC.

## Verified objects

| Revision | Commit | Tree |
|---|---|---|
| Base | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Fix | `4159d7e626f7637957628e967c957db4e3335acc` | `9e71f499fe0c1a07a3a5d969b525833e4163ac01` |
| Tests (HEAD) | `3cf320455ded131ac458a0c9323ace9833c59770` | `62fb30c381bf182c1f454267530535906379c900` |

I verified the object hashes and direct parent chain. `fix/t2-02-qsb087-exitcode` was clean before and after review. `git diff --check e0e9458..HEAD` passed. Both files in `out/patches/` match `git format-patch --stdout e0e9458..HEAD` byte for byte with the mailbox separator between them.

## Correctness and removal-only review

1. Keep both checks. `libqrexec/remote.c:131-146` checks `hdr.len != sizeof(*status)` before copying. The destination is a signed `int`, not `uint32_t`. I checked that both are four bytes and `pid_t` is compatible with `int` on the build ABI. The sender uses `sizeof(int)` at lines 219-233. Both `< 0` and `> 255` are necessary here. Together they reject every out-of-range wire value, including high-bit values, without rejecting 0 or 255. Either failure sets 255 and returns `REMOTE_EXITED`.
2. The shared decoder owns validation. There is one exit-code case on base and HEAD, with one range check on HEAD and none on base. No client duplicates it. `libqrexec/process_io.c:209-234,322-347,390-406` still gives a nonzero remote result priority and uses the local result for remote zero. A later exit frame can still replace an earlier result while the loop waits. That predates the patch and cannot make a recorded local failure succeed.
3. No extra drain is needed. `remote.c:63-74` calls `read_vchan_all()` before dispatch. `libqrexec/txrx-vchan.c:66-78` loops over partial reads until all declared bytes are consumed. An eight-byte payload leaves no suffix. A second drain would eat the next frame. Above the negotiated chunk limit (4096 bytes for v2, 65536 for v3+), the decoder returns `REMOTE_ERROR` without draining. The caller exits 1 rather than resuming on that stream (`process_io.c:37-41,330-331`). The daemon's control-message sanitizer does not parse data frames.
4. Delete nothing. The header comment documents the accepted range. `qrexec/tests/socket/agent.py:1892-1915` reuses `run_service` for five cases, including the previously handled short frame. `daemon.py:920-939` covers the other client with a failing local command and an open peer. Closing the VM peer avoids waiting on the old negative status, but disconnect alone can also yield 255. The tests establish the exit result, not stream alignment. I verified alignment in the source.
5. No unrelated change. A wider Windows status can now return 255 instead of its low byte, as the fix message explains. No wire layout or precedence change. One report correction outside the series: `-E` discards the result, not `-e` (just-exec). See `daemon/qrexec-client.c:196-201` and `daemon/qrexec-daemon-common.c:495-496`.

## Checks and limits

I reran `style-check --kind commit-msg` on both raw commit messages and `--kind shape` against the full base ID. Each returned zero failures and zero warnings. Shape reported 16 changed non-test lines and the HEAD tree above. GCC 13.3 and Clang 18.1 passed `-fsyntax-only` on `remote.c` and `process_io.c` with the logged warning flags.

I counted individual pytest results in `out/logs/`:

| Run | Base | Fix alone | HEAD |
|---|---|---|---|
| Normal suite under bash | 412 passed | 412 passed | 418 passed |
| Clang ASan+UBSan | 412 passed | No log | 418 passed |
| Six new tests | 5 failed (`0 != 255`), short frame passed | Not applicable | 6 passed |

Both final suites include all 412 original tests and 134 socket tests in total. The same five deprecations appear throughout. The separate dash baseline had five failures. Both sanitizer logs show `-fsanitize=address,undefined` on the decoder, library and both clients, an unused `-pie` warning, and no sanitizer diagnostics. The runner disables leak checking at exit. The logs do not show `UBSAN_OPTIONS`. Stress summaries report 320 normal and 80 sanitizer passes. All three fuzz targets logged 100,000 runs each.

This is a code and shape verdict, not live Qubes verification. I checked saved results, not a fresh suite run. The run directories are absent and the suite logs lack Git IDs, so I could not independently bind the tested binaries to these objects. The move demo used a simulated peer and local failure, not real `qvm-move`.
