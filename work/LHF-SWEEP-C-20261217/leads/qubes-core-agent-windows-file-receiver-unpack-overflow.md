# Lead: Windows `file-receiver` signed `INT64` byte-limit overflow and `SanitizePath` edge cases

Plausible severity: LOW (opt-in Qubes Windows Tools; cross-qube `qubes.Filecopy` input into a Windows qube).

## Code reference

- Repository: `QubesOS/qubes-core-agent-windows` (commit `02d51a15f681`)
- `src/qubes-rpc-services/file-receiver/unpack.c`: `g_totalBytesReceived` (lines 43-45), `SanitizePath()` (lines 207-291), `ProcessRegularFile()` (lines 293-326)

## Data path from the other qube

When any qube copies files to a Windows qube via `qubes.Filecopy` (prompted `ask` or `allow` policy), `file-receiver.exe` reads `struct file_header` entries and filenames from `stdin` in `ReceiveFiles()` (`unpack.c:423`) -> `ProcessEntry()` (`unpack.c:397`) -> `ProcessRegularFile()` / `ProcessLink()` / `ProcessDirectory()`.

Three defects exist in `unpack.c`:

1. Signed 64-bit integer overflow bypassing `g_bytesLimit` (`unpack.c:45, 299-314`): `g_totalBytesReceived` and `g_bytesLimit` are declared signed `INT64`, whereas `untrustedHeader->filelen` is unsigned 64-bit (`uint64_t`). At line 312, `g_totalBytesReceived += untrustedHeader->filelen` executes without checking for overflow, and only AFTER `CreateFile(..., CREATE_NEW, ...)` on line 299 has already created the file on disk. A peer header with `filelen >= (1ULL << 63)` wraps `g_totalBytesReceived` negative (signed overflow UB), causing `g_totalBytesReceived > g_bytesLimit` (line 313) to evaluate false and bypassing any configured byte quota.
2. Unchecked `_wcsdup()` and mismatched buffer length to `PathCchRemoveFileSpec()` (`unpack.c:237-238`): for symlinks (`linkPath != NULL`), `linkBase = _wcsdup(linkPath)` is not checked for `NULL` and is passed to `PathCchRemoveFileSpec(linkBase, MAX_PATH_LONG)` with `MAX_PATH_LONG` (32768 WCHARs) instead of `wcslen(linkBase) + 1`.
3. Reserved Win32 DOS device names unfiltered (`unpack.c:282, 299`): `SanitizePath()` replaces `:` and `/` and enforces `PathIsPrefix(incomingDir, trustedPath)`, but does not reject Windows DOS device names (`CON`, `PRN`, `AUX`, `NUL`, `COM1`..`COM9`, `LPT1`..`LPT9`), allowing a sending qube to open `CON` or other device handles in `CreateFile()` and stall or fail the transfer unexpectedly.

## Threat-model placement

- Attacker and control: a compromised sending qube allowed to invoke `qubes.Filecopy` toward a Windows qube.
- Boundary crossed: sending qube -> Windows target qube (`file-receiver.exe`).
- Precondition: opt-in Qubes Windows Tools installed in the Windows qube, and `qubes.Filecopy` permitted (user approves `ask` or policy allows). Note that default `file-receiver.c` leaves `g_bytesLimit = 0`, so the quota-bypass impact requires a caller using `SetSizeLimit()`, while the signed overflow UB and DOS-device handling occur unconditionally.

## Minimal reproduction idea

Run `unpack.c` in a unit harness (or Wine/Windows VM) calling `SetSizeLimit(1024, 100)` and feeding a `struct file_header` with `mode = S_IFREG`, `namelen = 1`, name `"a"`, and `filelen = 0x8000000000000000ULL`. Observe `g_totalBytesReceived` turning negative at line 312, skipping the `EDQUOT` exit at line 314, and leaving file `"a"` already created on disk. Feed name `"CON"` to observe `CreateFile` targeting the Win32 console device.
