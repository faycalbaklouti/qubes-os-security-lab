### Qubes OS release

Qubes OS 4.3 (Qubes Windows Tools 4.2.2 and 4.3.0). Both versions ship the same `windows-utils.dll` (SHA-256 `e43b7e4d40949c5303503284f07cb2039fc22bf7d7a2d5a06dd1f104e9f5217c`).

### Brief summary

Security grounds: a malicious qube controls the file names it sends to a Windows qube over qrexec. The file receiver prints a rejected name as a format string, so `%x` and `%s` print its stack memory back across the qube boundary. I showed this in a harness and in the shipped DLL, not on a live Windows qube.

The log code echoes warnings and errors to stderr with the message as the format string ([`log.c`, lines 524 to 527](https://github.com/QubesOS/qubes-windows-utils/blob/4bc6bebc827efdca5b97f9136152ad97ba0bd731/src/log.c#L524-L527)):

```c
if (!raw)
    fwprintf(stderr, prefixBuffer);

fwprintf(stderr, g_Buffer);
```

### Steps to reproduce

I did not run these on a live Windows qube. The first two steps check the shipped binary.

1. Extract `windows-utils.dll` from Qubes Windows Tools 4.3.0.
2. Run `objdump -d` on it. Two calls to `fwprintf` pass only the buffer. The call in the other branch also passes a format. The calls are at these addresses:

   ```
   0x180003fca  fwprintf(stderr, prefixBuffer)
   0x180003fe4  fwprintf(stderr, g_Buffer)
   0x180004078  fwprintf(stderr, L"%s", g_Buffer)
   ```
3. To see the effect, send a file name that the receiver rejects and that contains `%x%x%x%p`. A name that escapes the incoming directory is rejected. Then read the stderr that `qrexec-client-vm` returns.

### Expected behavior

The receiver prints the name as text, exactly as it was sent.

### Actual behavior

The receiver parses the name as a format string and prints the values that sit on its stack. `file-receiver.exe` logs a rejected name before it exits, and `%` is not removed by the path sanitising. The tools write stderr to the qrexec stderr channel, so the sender receives the output. The Windows C runtime that these tools link has `%n` turned off. The effect is a read of stack memory, with a crash when a `%s` hits a bad pointer. It is not a write.

The echo runs only when the log file is open. With the default log directory it is, since any user can write there.

### Additional information

The fix passes `L"%s"` as in the other branch. It also checks for an empty message before the code reads the last byte of the converted text. PR: held until upstream submissions resume.

I think the priority is low. It needs a transfer that the user allows, and it gives a read of one short-lived process.

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote the patches and the text, and Gemini 4 Carbon reviewed them, but nobody checked them by hand.
