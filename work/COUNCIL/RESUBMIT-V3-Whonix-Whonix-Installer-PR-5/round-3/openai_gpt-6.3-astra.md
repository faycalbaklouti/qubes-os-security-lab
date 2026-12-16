BLOCKING: none

NON-BLOCKING:
- Smallest fix | Stop Windows from searching for the two application executables and give the four system command launches explicit paths. The diff does that, plus removing an ineffective fallback.
- State ownership | `EnsureExePath()` owns application discovery at `src/whonixutils.pas:42-67`. Its callers check before and after installation at `src/whonixinstaller_main.pas:364,442,548,589`. `System32Exe()` builds the system path once at `src/whonixutils.pas:69-75`, with callers at `src/whonixinstaller_main.pas:384,421,568,646`. No duplicate path construction.
- Existing helpers | Searched the base tree for `SystemRoot`, `WINDIR`, `System32`, `GetSystemDirectory`, `GetWindowsDirectory`, `GetEnvironmentVariable`, executable lookup and both command names. No existing system directory helper. The patch reuses `EnsureExePath()`, the existing default path constants and `Execute()`.
- Deletions and tests | No further hunks, branches or tests to delete. The removed fallback checked the diagnostic line that `Execute()` appends before starting the process (`src/whonixutils.pas:95`). No guard-only tests were added. `test.pas` prints Hello World; the dummy build does not exercise executable selection.
- Behaviour beyond the bug | Windows no longer discovers installations outside the default directories through PATH. Non-Windows retains PATH discovery but no longer invokes `which` on failure. No installation options, default path constants, command arguments or existing tests change.
- Reviewed tree | `0d03a08e0d9037908a6623dad8fa44507b79d72a`. Both changed source blobs match the supplied patch. This was a source review; I did not run the installer.

CHOICE: n/a

VERDICT: ship
