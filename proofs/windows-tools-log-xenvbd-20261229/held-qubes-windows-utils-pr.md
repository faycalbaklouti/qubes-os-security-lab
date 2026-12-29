The log code echoes warnings and errors to stderr, and it uses the message as the format string. A `%` in the message prints stack memory. A file name that `file-receiver.exe` rejects is such a message, and the tools send stderr back to the sending qube. Pass the message as an argument to `L"%s"`, as the other branch does.

Security grounds: a malicious qube controls the names of the files it sends to a Windows qube. The log text leaves the Windows qube over qrexec, so the sender can read stack bytes of the file receiver. I showed this in a harness. The C runtime ignores `%n`, so nothing can be written. It needs a transfer that the user allows and an open log file.

The change also checks for an empty message before it reads the last byte of the converted text.

<details><summary><strong>Testing and verification</strong></summary>

I ran the unchanged `_LogFormatUnlocked()` from `src/log.c` in a userspace harness under AddressSanitizer and UBSan, once before and once after the change. Before, a message with `%x` makes the stderr echo read arguments that were never passed, and an empty message reads the byte before the buffer. After, both print the text unchanged and a plain message gives the same output as before.

`src/log.c` also compiles with MinGW-w64 with the same 14 warnings before and after.

Not tested: a build with MSVC and a run on a Windows qube. The harness replaces the Windows C runtime with a model that treats `%s` as a wide string.

The harness and the full logs are in the proof folder `proofs/windows-tools-log-xenvbd-20261229` of the public audit repository.

</details>

<details><summary>Before</summary>

```
[pre-fix] case percent_echo
  no read of arguments the caller did not pass      FAILED
[pre-fix] case empty_message
log_fn_pre.inc:45:21: runtime error: index 18446744073709551615 out of bounds for type 'char [65536]'
```

</details>

<details><summary>After</summary>

```
[post-fix] case percent_echo        => PASS
[post-fix] case percent_echo_raw    => PASS
[post-fix] case empty_message       => PASS
[post-fix] case plain_message       => PASS
```

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote the patches and the text, and Gemini 4 Carbon reviewed them, but nobody checked them by hand.
