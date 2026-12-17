# Lead: Windows `get-image-rgba` out-of-bounds pointer read on short stdin and signed-char `isspace()` UB

Plausible severity: LOW (opt-in Qubes Windows Tools; `qubes.GetImageRGBA` service parsing stdin in a Windows qube).

## Code reference

- Repository: `QubesOS/qubes-core-agent-windows` (commit `02d51a15f681`)
- `src/qubes-rpc-services/get-image-rgba/get-image-rgba.c`: `GetShortcutPath()` (lines 43-121)

## Data path from the other qube

The `qubes.GetImageRGBA` qrexec service runs `get-image-rgba.exe` inside a Windows qube. `GetShortcutPath()` reads up to 63 bytes from `stdin` into `char param[64]` (line 53), trims trailing whitespace with `isspace(param[i])` (line 68), converts `param` to UTF-16 into a static library buffer via `ConvertUTF8ToUTF16Static(param, &valueName, NULL)` (line 78), and immediately indexes `valueName + strlen(INPUT_PREFIX)` (`INPUT_PREFIX = "xdgicon:"`, length 8) at lines 96, 106, and 117 without checking that `param` begins with `"xdgicon:"` or is at least 8 characters long.

Two defects occur directly on `stdin` input:

1. Out-of-bounds read past `valueName` (lines 96, 106, 117): if `stdin` contains fewer than 8 characters (for example `"a
"` -> `valueName` is 2 WCHARs including NUL), `valueName + 8` points 6 WCHARs past the NUL terminator into whatever stale bytes reside in `ConvertUTF8ToUTF16Static`'s static buffer (or past the allocation), and passes that pointer to `RegQueryValueEx()`, `LogError()` (line 106), and the caller `wmain()`.
2. Signed `char` passed to `isspace()` (line 68): `param` is `char[64]` (signed on MSVC/x64). Any non-ASCII byte (`0x80`..`0xFF`) sign-extends to a negative `int`, triggering undefined behavior in `isspace()` (and an immediate assertion crash in Debug UCRT builds).

## Threat-model placement

- Attacker and control: any domain permitted by qrexec policy to call `qubes.GetImageRGBA` on a Windows qube (controlling `stdin`).
- Boundary crossed: caller domain (dom0 or non-dom0 GuiVM / delegated admin qube) -> Windows qube (`get-image-rgba.exe`).
- Precondition: opt-in Qubes Windows Tools installed. In default setups only dom0 calls `qubes.GetImageRGBA` (and dom0 is trusted by the guest), so cross-boundary security impact applies only if a non-dom0 GuiVM or third-party qube is allowed to invoke `qubes.GetImageRGBA`.

## Minimal reproduction idea

Invoke `get-image-rgba.exe` with 1-byte `stdin` `"x"` (or a byte `0xff` for `isspace()`) in a Windows/Wine environment or compile `GetShortcutPath()` under ASan with a heap-allocated `valueName` matching `ConvertUTF8ToUTF16Static`'s output length to observe the 8-WCHAR out-of-bounds read at `valueName + strlen(INPUT_PREFIX)`.
