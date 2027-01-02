# Windows qrexec-wrapper: QSB-087 checks and message validation

An untrusted qube that calls a Windows qube over qrexec, or answers its call, controls the stderr, HELLO, exit-code and stdin messages that the Windows qrexec wrapper acts on without checking. Host tests reproduced the raw log bytes, the heap overread and the session aborts. Nothing has been built with MSVC or run in a live Windows qube, so the upstream pull request is a draft.

The upstream issue is [QubesOS/qubes-issues#QUBES_ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/QUBES_ISSUE_NUM). The fix is a draft pull request against `QubesOS/qubes-core-agent-windows` with one commit. The commit is `0a40c6cc74e2` and its tree is `b36c668a66e8`.

## Tested and not tested

| Check | Result | Limit |
|---|---|---|
| Linux host tests, gcc and clang, AddressSanitizer and UndefinedBehaviorSanitizer, with and without asserts | 20 of 35 cases fail on `main`, all 35 pass with the fix | The Windows, vchan and log APIs are models |
| 20 single-hunk reverts of the fix | Each one fails at least one case | Same models |
| mingw-w64 cross-compile with the real headers, `-Wall -Wextra` | No warnings on `main` and with the fix | Not MSVC |
| Clang CL driver, `/std:c17 /W4 /WX /Zs`, Microsoft extensions on | Passes | Syntax only, not MSVC |
| Independent review | Approved the fix commit | Asked to keep the host tests out of the upstream series |
| MSVC and EWDK build (`build.cmd Release`, `/W4 /WX`) | **Not run** | |
| Call on a live Windows qube | **Not run** | |

The pull request is a draft because of the last two rows.

## Files

- [0001-qrexec-wrapper-reject-unexpected-data-vchan-messages.patch](0001-qrexec-wrapper-reject-unexpected-data-vchan-messages.patch) is the fix. It is the only commit in the pull request and changes one file, `src/qrexec-wrapper/qrexec-wrapper.c`, with 71 lines added and 22 removed.
- [0002-qrexec-wrapper-add-host-tests-for-data-vchan-message.patch](0002-qrexec-wrapper-add-host-tests-for-data-vchan-message.patch) is the 35-case host harness, 1345 lines in 12 files. It stays here and is not part of the pull request.
- [code-review.md](code-review.md) is the independent review of both commits.

The fix applies cleanly to `release4.3`, whose wrapper source is the same file as on `main`.

## Reproduce the host tests

The tests need gcc or clang with AddressSanitizer and UndefinedBehaviorSanitizer, and no Windows. Each `make` builds and runs them twice, without asserts and with asserts. The same commands gave these counts again on a clean checkout while this page was written.

```
git clone https://github.com/QubesOS/qubes-core-agent-windows
cd qubes-core-agent-windows
git checkout 02d51a15f681ffc9207e2c02d823126c672c105d
git apply 0002-qrexec-wrapper-add-host-tests-for-data-vchan-message.patch
make -C tests/qrexec-wrapper                 # 35 cases, 20 failed, printed twice, and make exits with an error
git apply 0001-qrexec-wrapper-reject-unexpected-data-vchan-messages.patch
make -C tests/qrexec-wrapper                 # 35 cases, 0 failed, printed twice
CC=clang make -C tests/qrexec-wrapper        # the same with clang
```

## What the independent review said

The review approved the fix commit for code and structure, and it asked to keep the host tests out of the upstream series. Its verdict line reads CHANGES_NEEDED because the harness is far larger than the fix and fails the review's test-size check, with 742 test lines for 41 production lines. The review ran all 35 cases itself with clang and undefined-behavior traps, with and without asserts, and all passed. It found no production change to make, and it left the MSVC build and a live Windows run open.

One error case differs on purpose. With a broken pipe followed by a queued EOF, `main` returned 0 and sent no exit code, and the fix returns and sends 109 (`ERROR_BROKEN_PIPE`). In six normal scenarios, the review's own model gave identical wire bytes and return codes on `main` and with the fix.

## What a live check should cover

A run on a Windows qube should cover these cases:

- a call from a Linux qube to a Windows service and the other way round, with stdout and stderr traffic
- a Windows to Windows call whose client process writes to stderr
- a call with a `(null)` command line
- a service that closes its stdin early
- the contents of `C:\Qubes Logs\qrexec-wrapper-*.log` after a client sends control bytes to a Windows service and after a service sends them to a Windows client

The test harness models the vchan, the log formatting and the pipes. Those models were read against the real sources and never run against them, and the interaction with Linux peers was read from the Linux sources and not run.

## Left alone by this change

A write error to a child that stopped reading still ends the whole session, where Linux treats a broken pipe as stdin EOF and goes on. The wrapper also still reports a failed session the way it reports a failed start, with stderr and stdout EOFs and the Windows error code as the exit code.

<details><summary>Host tests on main: all failing cases</summary>

The output is filtered to the case, check, assertion and summary lines, and paths are shortened.

```
$ git apply 0002-qrexec-wrapper-add-host-tests-for-data-vchan-message.patch
$ make -C tests/qrexec-wrapper
== without asserts
    check failed, line 636: FindLog("client text") == NULL
    check failed, line 637: FindLog("forged line") == NULL
    log record 0 holds byte 0x0a
CASE fix-service-drops-client-stderr FAIL (exit status 1)
    check failed, line 544: LogCountAt(LOG_LEVEL_WARNING) == 1
CASE fix-service-warns-once-about-client-stderr FAIL (exit status 1)
    check failed, line 661: Pump() != ERROR_SUCCESS
    check failed, line 662: !g_exitCodeReceived
CASE fix-service-rejects-client-exit-code FAIL (exit status 1)
    check failed, line 702: StdinIs("ok")
    check failed, line 544: LogCountAt(LOG_LEVEL_WARNING) == 1
CASE fix-client-drops-server-stdin FAIL (exit status 1)
    check failed, line 712: Pump() == ERROR_SUCCESS
    check failed, line 713: StdinIs("ok")
    check failed, line 544: LogCountAt(LOG_LEVEL_WARNING) == 1
    check failed, line 545: LogCountAt(LOG_LEVEL_ERROR) == 0
CASE fix-client-drops-server-stdin-eof FAIL (exit status 1)
    check failed, line 756: FindLog("_[0mok:___[31mred_nul______end_") != NULL
    log record 0 holds byte 0x1b
CASE fix-client-replaces-unprintable-stderr FAIL (exit status 1)
0x521000002500 is located 0 bytes after 4096-byte region [0x521000001500,0x521000002500)
SUMMARY: AddressSanitizer: heap-buffer-overflow tests/qrexec-wrapper/test-qrexec-wrapper.c:154 in FormatLog
CASE fix-client-stderr-of-maximum-size FAIL (exit status 1)
    check failed, line 785: EndsWith(g_log[0].text, "ok")
CASE fix-client-stderr-does-not-leak-earlier-data FAIL (exit status 1)
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
CASE fix-client-rejects-exit-code-of-wrong-length FAIL (exit status 1)
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 862: SentCount(MSG_HELLO) == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 862: SentCount(MSG_HELLO) == 0
CASE fix-hello-of-wrong-length-is-rejected FAIL (exit status 1)
    check failed, line 874: Pump() != ERROR_SUCCESS
    check failed, line 875: SentCount(MSG_HELLO) == 1
    check failed, line 876: StdinIs("a")
CASE fix-hello-replay-is-rejected FAIL (exit status 1)
    check failed, line 888: Pump() == ERROR_SUCCESS
    check failed, line 889: g_invalidWrites == 0
    check failed, line 891: VchanGetReadBufferSize(&g_vchan) == 0
CASE fix-data-after-stdin-eof-is-dropped FAIL (exit status 1)
    check failed, line 905: Pump() == ERROR_SUCCESS
    check failed, line 906: g_invalidWrites == 0
    check failed, line 907: FindLog("note") != NULL
    check failed, line 908: g_exitCodeReceived
CASE fix-no-local-process-drops-stdout FAIL (exit status 1)
    check failed, line 938: EventLoop(&g_child) == ERROR_INVALID_PARAMETER
    check failed, line 940: g_stdinLen == 0
CASE fix-event-loop-stops-at-the-first-error FAIL (exit status 1)
    check failed, line 951: SentCount(MSG_HELLO) == 1
CASE fix-hello-is-sent-once FAIL (exit status 1)
    check failed, line 960: !VchanSendHello(&g_vchan)
    check failed, line 961: SentCount(MSG_HELLO) == 1
CASE fix-hello-is-not-sent-again-after-a-failed-send FAIL (exit status 1)
    check failed, line 971: SentCount(MSG_HELLO) == 1
    check failed, line 972: SentCount(MSG_DATA_EXIT_CODE) == 0
CASE fix-cleanup-sends-no-second-hello-or-exit-code-after-a-failed-hello FAIL (exit status 1)
    check failed, line 983: SentCount(MSG_HELLO) == 1
CASE fix-service-sends-one-hello-when-the-child-stops-reading FAIL (exit status 1)
    check failed, line 995: SentCount(MSG_HELLO) == 1
CASE fix-client-sends-one-hello-when-the-child-stops-reading FAIL (exit status 1)
    check failed, line 1021: RunWrapper(L"1", L"(null)") == ERROR_SUCCESS
CASE fix-no-local-process-session-ends-with-success FAIL (exit status 1)
35 cases, 20 failed
== with asserts
    check failed, line 636: FindLog("client text") == NULL
    check failed, line 637: FindLog("forged line") == NULL
    log record 0 holds byte 0x0a
CASE fix-service-drops-client-stderr FAIL (exit status 1)
    check failed, line 544: LogCountAt(LOG_LEVEL_WARNING) == 1
CASE fix-service-warns-once-about-client-stderr FAIL (exit status 1)
test-asserts: ../../src/qrexec-wrapper/qrexec-wrapper.c:471: HandleExitCode: Assertion `child && child->Vchan && child->IsVchanServer' failed.
CASE fix-service-rejects-client-exit-code FAIL (signal 6)
    check failed, line 702: StdinIs("ok")
    check failed, line 544: LogCountAt(LOG_LEVEL_WARNING) == 1
CASE fix-client-drops-server-stdin FAIL (exit status 1)
test-asserts: ../../src/qrexec-wrapper/qrexec-wrapper.c:439: HandleRemoteData: Assertion `child->Stdin.WriteEndpoint' failed.
CASE fix-client-drops-server-stdin-eof FAIL (signal 6)
    check failed, line 756: FindLog("_[0mok:___[31mred_nul______end_") != NULL
    log record 0 holds byte 0x1b
CASE fix-client-replaces-unprintable-stderr FAIL (exit status 1)
0x521000002500 is located 0 bytes after 4096-byte region [0x521000001500,0x521000002500)
SUMMARY: AddressSanitizer: heap-buffer-overflow tests/qrexec-wrapper/test-qrexec-wrapper.c:154 in FormatLog
CASE fix-client-stderr-of-maximum-size FAIL (exit status 1)
    check failed, line 785: EndsWith(g_log[0].text, "ok")
CASE fix-client-stderr-does-not-leak-earlier-data FAIL (exit status 1)
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
    check failed, line 817: g_vchan.blockedReads == 0
    check failed, line 816: !g_exitCodeReceived
CASE fix-client-rejects-exit-code-of-wrong-length FAIL (exit status 1)
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 862: SentCount(MSG_HELLO) == 0
    check failed, line 861: g_vchan.blockedReads == 0
    check failed, line 862: SentCount(MSG_HELLO) == 0
CASE fix-hello-of-wrong-length-is-rejected FAIL (exit status 1)
    check failed, line 874: Pump() != ERROR_SUCCESS
    check failed, line 875: SentCount(MSG_HELLO) == 1
    check failed, line 876: StdinIs("a")
CASE fix-hello-replay-is-rejected FAIL (exit status 1)
test-asserts: ../../src/qrexec-wrapper/qrexec-wrapper.c:439: HandleRemoteData: Assertion `child->Stdin.WriteEndpoint' failed.
CASE fix-data-after-stdin-eof-is-dropped FAIL (signal 6)
test-asserts: ../../src/qrexec-wrapper/qrexec-wrapper.c:439: HandleRemoteData: Assertion `child->Stdin.WriteEndpoint' failed.
CASE fix-no-local-process-drops-stdout FAIL (signal 6)
    check failed, line 938: EventLoop(&g_child) == ERROR_INVALID_PARAMETER
    check failed, line 940: g_stdinLen == 0
CASE fix-event-loop-stops-at-the-first-error FAIL (exit status 1)
    check failed, line 951: SentCount(MSG_HELLO) == 1
CASE fix-hello-is-sent-once FAIL (exit status 1)
    check failed, line 960: !VchanSendHello(&g_vchan)
    check failed, line 961: SentCount(MSG_HELLO) == 1
CASE fix-hello-is-not-sent-again-after-a-failed-send FAIL (exit status 1)
    check failed, line 971: SentCount(MSG_HELLO) == 1
    check failed, line 972: SentCount(MSG_DATA_EXIT_CODE) == 0
CASE fix-cleanup-sends-no-second-hello-or-exit-code-after-a-failed-hello FAIL (exit status 1)
    check failed, line 983: SentCount(MSG_HELLO) == 1
CASE fix-service-sends-one-hello-when-the-child-stops-reading FAIL (exit status 1)
    check failed, line 995: SentCount(MSG_HELLO) == 1
CASE fix-client-sends-one-hello-when-the-child-stops-reading FAIL (exit status 1)
test-asserts: ../../src/qrexec-wrapper/qrexec-wrapper.c:439: HandleRemoteData: Assertion `child->Stdin.WriteEndpoint' failed.
CASE fix-no-local-process-session-ends-with-success FAIL (signal 6)
35 cases, 20 failed
```

</details>

<details><summary>Host tests with the fix: 35 of 35 cases pass</summary>

```
$ git apply 0001-qrexec-wrapper-reject-unexpected-data-vchan-messages.patch
$ make -C tests/qrexec-wrapper
== without asserts
35 cases, 0 failed
== with asserts
35 cases, 0 failed
$ CC=clang make -C tests/qrexec-wrapper
== without asserts
35 cases, 0 failed
== with asserts
35 cases, 0 failed
```

Other optimization levels, repeats, and a run with the fix reverted on top of the tests:

```
gcc -O0: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
gcc -O2: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
gcc -O3: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
clang -O0: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
clang -O2: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
clang -O3: make exit 0, 35 cases, 0 failed 35 cases, 0 failed
Repeats: 40 runs (20 per flavor) of the fixed build: 0 failed

# fix commit reverted on top of the tests, same command
source equals origin/main: yes
== without asserts
35 cases, 20 failed
== with asserts
35 cases, 20 failed
```

</details>

<details><summary>Each part of the fix is needed: 20 single-hunk reverts</summary>

Each line names a revert of one piece of the fix and the cases that then fail.

```
M01 service accepts client stderr: fix-service-drops-client-stderr, fix-service-warns-once-about-client-stderr
M02 client accepts service stdin: fix-client-drops-server-stdin, fix-client-drops-server-stdin-eof
M03 warns on every dropped message: fix-service-warns-once-about-client-stderr
M04 stderr not sanitized: fix-client-replaces-unprintable-stderr
M05 sanitizer keeps \t \n \r \b \a (libqrexec): fix-client-replaces-unprintable-stderr
M06 stderr not terminated: fix-client-stderr-does-not-leak-earlier-data
M07 no room for the terminator: fix-client-stderr-of-maximum-size
M08 sanitizer skips the first byte: fix-client-replaces-unprintable-stderr
M09 sanitizer skips the last byte: fix-client-replaces-unprintable-stderr
M10 writes to a stdin that isn't there: fix-data-after-stdin-eof-is-dropped, fix-no-local-process-drops-stdout, fix-no-local-process-session-ends-with-success
M11 service accepts a client exit code: fix-service-rejects-client-exit-code
M12 exit code length not checked: fix-client-rejects-exit-code-of-wrong-length
M13 HELLO length not checked: fix-hello-of-wrong-length-is-rejected
M14 second HELLO accepted: fix-hello-replay-is-rejected
M15 event loop goes on after an error: fix-event-loop-stops-at-the-first-error
M16 a HELLO that was sent is sent again: fix-client-sends-one-hello-when-the-child-stops-reading, fix-hello-is-sent-once, fix-service-sends-one-hello-when-the-child-stops-reading, keep-service-sends-one-hello-when-the-child-stops-reading-before-eof
M17 client accepts service stdin EOF: fix-client-drops-server-stdin-eof
M18 service ignores stdin EOF: fix-data-after-stdin-eof-is-dropped, keep-stdin-eof-closes-the-pipe
M19 a HELLO that failed is sent again: fix-cleanup-sends-no-second-hello-or-exit-code-after-a-failed-hello, fix-hello-is-not-sent-again-after-a-failed-send
M20 exit code sent after a failed HELLO: fix-cleanup-sends-no-second-hello-or-exit-code-after-a-failed-hello
0 of 20 mutants survived or were skipped
```

</details>

<details><summary>mingw-w64 cross-compile and Clang CL syntax check</summary>

```
x86_64-w64-mingw32-gcc -std=gnu17 -Wall -Wextra -Wno-unknown-pragmas -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0A00 \
    -I<qubes-windows-utils>/include -I<qubes-core-vchan-xen>/windows/include -I<src/qrexec-wrapper> -c qrexec-wrapper.c
origin/main: exit: 0, warnings: 0
fixed:       exit: 0, warnings: 0
```

The headers are a clean checkout of qubes-windows-utils `4bc6beb` and `libvchan.h` from qubes-core-vchan-xen `866285a`. Without `-Wno-unknown-pragmas` the only message, for both versions, is GCC not knowing the MSVC `#pragma warning` in the real `qrexec.h` line 83. The independent review wrote this about the Clang CL driver:

> Clang's CL driver on the Windows GNU target passed `/std:c17 /W4 /WX /Zs` with Microsoft extensions enabled in both modes. Without those extensions that same pragma fails both revisions.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Fix commit `0a40c6cc74e2`, its commit message, and the host tests in `33ea70022b1c` | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`). The session began on Claude Sonnet 5.6 and fell back to 5.5 during its first tool calls, before any code was written. |
| Review of the fix while it was written (four read-only rounds) | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |
| Independent review of both commits, `code-review.md` (read-only) | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |
| Issue text, pull request text and this page, and the re-run of the host test commands on a clean checkout | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`). The session began on Claude Sonnet 5.6 and fell back to 5.5 while it read the sources, before any text was written. |
| Review of the issue text, pull request text and this page (read-only) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Corrections to those texts after that review | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`). The session began on Claude Sonnet 5.6 and fell back to 5.5 while it read the review, before any text was changed. |

The finding came from an earlier audit step that this page does not cover.

</details>

Written with AI assistance: AI models wrote the fix, the host tests and these texts, a second model reviewed the fix, and a third model reviewed these texts.
