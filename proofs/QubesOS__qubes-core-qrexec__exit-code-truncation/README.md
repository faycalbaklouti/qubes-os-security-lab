# Unvalidated MSG_DATA_EXIT_CODE (e.g. 256) turns a failing qrexec call into exit status 0

In `qubes-core-qrexec` (`r43` and `r44`), `libqrexec/remote.c:136` copies the raw 32-bit `MSG_DATA_EXIT_CODE` value sent by the remote VM without bounds checking. `libqrexec/process_io.c:404-406` returns `remote_status` whenever it is non-zero (discarding `local_status`), and both `daemon/qrexec-daemon-common.c:489-490` and `agent/qrexec-agent-data.c:406-408` return it directly as the process exit status.

Because POSIX truncates exit codes to the low 8 bits (`status & 0xff`), sending `256`, `512`, or `-256` satisfies `if (remote_status)` (discarding a non-zero `local_status`) while exiting with status `0` (success).

Source: [https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/remote.c#L123-L138](https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/remote.c#L123-L138), [https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/process_io.c#L402-L407](https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/process_io.c#L402-L407)

## Source-bound C model check

```text
local=1 remote=1    -> returned 1    -> POSIX parent exit_code=1
local=1 remote=255  -> returned 255  -> POSIX parent exit_code=255
local=1 remote=256  -> returned 256  -> POSIX parent exit_code=0
local=1 remote=512  -> returned 512  -> POSIX parent exit_code=0
local=1 remote=-256 -> returned -256 -> POSIX parent exit_code=0
```

## Untested scope

- Demonstrated with source inspection of `remote.c`, `process_io.c`, `qrexec-daemon-common.c`, and `qrexec-agent-data.c` plus a standalone C model check; not yet exercised end to end over a live vchan with a modified `qrexec-agent` sending `MSG_DATA_EXIT_CODE=256`.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium verified the call chain and ran the C model check and wrote this proof note, and no human checked it by hand.

