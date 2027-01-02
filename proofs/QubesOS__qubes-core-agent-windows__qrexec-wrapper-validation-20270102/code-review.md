VERDICT: CHANGES_NEEDED

I approve commit 1 for code and shape. Omit commit 2 from the upstream series and keep it as tracker evidence. No production edit is needed for the checks requested. A native Windows build and live regression run are still outstanding.

| Scope | Commit | Tree | Decision |
|---|---|---|---|
| Fix only | `0a40c6cc74e2f49b1034548a2379c35cbd78cccd` | `b36c668a66e8f1f262ab1db27e8dd94d6f4abcef` | PASS, the only approved upstream code and shape tree |
| Fix and host tests (HEAD) | `33ea70022b1c3946e727f0e5514c6ceee33ed03e` | `12871806177ad447259e8acb025cdff92de43e5b` | Shrink. Not approved for upstream |

## Blocking finding

The default shape check fails on HEAD: 742 test lines for 41 production lines (18.1:1). The harness adds 1,345 lines in 12 files, including nine shim headers, to a project without a host test suite. The shipped build doesn't use it. `FIX_REPORT.md:528` cites the implementation brief for `--tests-requested`, not a maintainer request as required by C4.3. The claim at line 607 that HEAD passes depends on that exception. Keep the tests intact outside the upstream series.

## Revision and shape checks

The sole parent of commit 1 is `02d51a15f681ffc9207e2c02d823126c672c105d`, also local `origin/main`. Commit 2 has only commit 1 as parent and changes only `tests/qrexec-wrapper/`. Both author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` on both commits. Neither is signed. The index and worktree were clean. Both diffs pass `git diff --check`. The two exports in `out/patches/` match `git format-patch --no-signature --stdout` byte for byte with the single inter-message separator. Default Git adds a version footer.

Both `style-check --kind commit-msg` runs returned 0 with no warnings. `--kind shape` against the base returned 0 for the fix and 1 for HEAD. The checker hardcodes HEAD. For the fix I pinned only its Git read arguments to commit 1 in memory. Pinning them to commit 2 reproduced the direct HEAD output and exit code.

Both trees have four warnings in `src/qrexec-wrapper/qrexec-wrapper.c`:

- Size: +71/-22 covers receipt, dispatch, the two control messages, first-error termination and cleanup. A log-only change would leave the other required checks out.
- Line 500: the repeated assertion checks local pointers, not peer input. It replaces the previous assertion that also assumed the peer's role.
- Line 506: the exit-code handler returns the existing invalid-parameter status for its own direction and size checks.
- Line 585: the HELLO handler returns the same status for different conditions, size and replay. The two returns don't duplicate validation.

## Protocol review

- `qrexec-agent.c:710-719,804,953` and wrapper line 941 establish that the qrexec caller is the vchan server. Lines 444-480 consume the payload before dropping caller stderr or service stdin. Lines 552-566 preserve Windows stdout-as-input and stderr EOF. Wrong-direction stdin EOF cannot close the caller's pipe. A missing or closed stdin handle skips the write, not the read.
- Lines 436-473 and 546-550 bound the read to 4,096 bytes, allocate 4,097, replace every byte outside `0x20..0x7e` with `_` and terminate at the received length. This covers embedded NUL, ESC, CR/LF, high bytes and stale tails. The fixed `%S` format treats percent signs as data. I checked the actual `qubes-windows-utils` info-level file and stderr paths, not just the fake logger.
- Lines 492-515 and 579-605 require a four-byte exit code from the service and a single four-byte peer HELLO with version at least 2. Only a successful exit-code read sets the completion flag. The wrapper serves one connection per process. Lines 392-411 and 1040-1045 remember even a failed HELLO send, preventing cleanup from retrying it or sending an exit code after it failed. This is not a new HELLO-before-data requirement.
- Lines 817-826 stop both loops on the first handler error. Rejected control bodies need not be drained because no next header is parsed. The no-child loop already stops at lines 977-986. I found no production hunk to remove or existing Windows helper for this log filter. The patch reuses the vchan, pipe, logging and error helpers.

## Verification limits

I ran all 35 host cases through Clang 18 and `lli` with undefined-behavior traps, with and without assertions. Both runs passed. The supplied GCC and Clang ASan/UBSan logs also show 35/35 on the fix. The supplied GCC base and revert runs each fail the same 20 cases in both modes. All 15 preservation cases pass on base and fix.

The harness includes the wrapper but substitutes allocation, formatting, waits and I/O. Its thread stub never runs the workers and its wait stub never signals child exit (`test-qrexec-wrapper.c:303-319,379-388,420-422`). I separately compared both revisions in memory with scripted child exit and sequential worker callbacks. Six normal scenarios gave identical wire bytes and return codes in both assertion modes: Linux and Windows peers in each wrapper role, non-piped execution and a no-child caller.

One error case intentionally differs. With a broken pipe followed by queued EOF, the base returned 0 and sent no exit code. The fix returned and sent 109 (`ERROR_BROKEN_PIPE`), leaving the eight-byte EOF header unread. The test at lines 998-1009 checks only the HELLO count. This is first-error preservation, not a change to successful calls.

The x64 project uses v143 C17, `/W4 /WX`, not C89. The loop declaration is valid in C11/C17. `DWORD`, the wire length and `sizeof` comparisons are unsigned. The new length diagnostics use `%d` for bounded `uint32_t` values; `%u` would match the type exactly. MinGW C11/C17 syntax checks with `-Werror=sign-compare` showed only the same existing MSVC pragma warning in `qrexec.h:83` on both revisions. Clang's CL driver on the Windows GNU target passed `/std:c17 /W4 /WX /Zs` with Microsoft extensions enabled in both modes. Without those extensions that same pragma fails both revisions.

Neither check is MSVC. No EWDK build or run in a Windows qube was available for these trees. The host results do not prove real thread timing, vchan blocking, Windows log output or zero live regressions.

Independent reviewer: `openai/gpt-6.3-astra`. Guide read: qubes-core-agent-windows, 2027-01-02 16:43 UTC.
