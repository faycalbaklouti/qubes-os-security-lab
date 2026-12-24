# Source review and C model: an unchecked `MSG_DATA_EXIT_CODE` value of 256 yields exit status 0

This note covers source inspection of `qubes-core-qrexec` (`r43` and `r44`) and a standalone C model check. The behavior has not been reproduced with running qrexec components.

## Source reading

`libqrexec/remote.c:136` copies the raw 32-bit `MSG_DATA_EXIT_CODE` value sent by the remote VM without bounds checking. `libqrexec/process_io.c:404-406` returns `remote_status` whenever it is non-zero, discarding `local_status`. Both `daemon/qrexec-daemon-common.c:489-490` and `agent/qrexec-agent-data.c:406-408` return that result directly as the process exit status.

A POSIX parent reading the exit status in this way sees only the low 8 bits (`status & 0xff`). Values such as `256`, `512` or `-256` pass the `if (remote_status)` check, so a non-zero `local_status` is discarded, but their low 8 bits are `0`, which indicates success.

Source:

- [libqrexec/remote.c#L123-L138](https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/remote.c#L123-L138)
- [libqrexec/process_io.c#L402-L407](https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/libqrexec/process_io.c#L402-L407)

## Source-bound C model check

```text
local=1 remote=1    -> returned 1    -> POSIX parent exit_code=1
local=1 remote=255  -> returned 255  -> POSIX parent exit_code=255
local=1 remote=256  -> returned 256  -> POSIX parent exit_code=0
local=1 remote=512  -> returned 512  -> POSIX parent exit_code=0
local=1 remote=-256 -> returned -256 -> POSIX parent exit_code=0
```

## Scope and limits

The results above come from a standalone C model, not from the `qrexec-daemon` or `qrexec-agent` programs. No modified `qrexec-agent` was used to send `MSG_DATA_EXIT_CODE=256` over a live vchan, and nothing was tested on a deployed Qubes OS system. No caller was shown to act incorrectly on the resulting exit status, and no end-to-end security impact was demonstrated.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium verified the call chain, ran the C model check and wrote the original proof note, Claude Sonnet 5.6 rewrote this proof note, and no human checked it by hand.
