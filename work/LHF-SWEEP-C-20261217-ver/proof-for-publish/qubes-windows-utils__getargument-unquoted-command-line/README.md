# Windows service handlers read past their command line when the handler path has no space

A service handler in a Windows qube can read past the end of its own command line and treat the bytes after it as its first argument. This happens only when the handler path isn't quoted and has no space. The argument parser in `exec.c` looks for the closing quote, or for a space when the path isn't quoted, and doesn't stop at the end of the string. The file receiver then uses the text it finds as its incoming directory.

The default install isn't affected. The Windows qrexec agent starts handlers from the tools directory under `Program Files` and quotes that path, which has spaces. The unquoted form only appears when the administrator of that qube installs the tools to a path without spaces. An override handler on the `Q:` drive has the same effect. In both cases the text past the command line comes from the process itself, not from the calling qube, so this isn't a security issue.

| | |
|---|---|
| Component | `qubes-windows-utils`, `src/exec.c`, `GetArgument()` |
| Version | `main` at `4bc6bebc827e` |
| Configuration | opt-in Qubes Windows Tools with a non-default install path or an override handler |
| Who controls the input | the administrator of the Windows qube itself |
| Evidence | lines 331 to 372 of `exec.c`, compiled unchanged into a Linux harness with 16-bit wide characters and ASan; not run on Windows |

## Results

| Command line | Result |
|---|---|
| `"C:\Program Files\Invisible Things Lab\Qubes Tools\qubes-rpc-services\file-receiver.exe"` | no argument, as expected |
| `"C:\Program Files\Invisible Things Lab\Qubes Tools\qubes-rpc-services\x.exe" arg1\|arg2` | `arg1`, as expected |
| `Q:\qubes-rpc-services\file-receiver.exe` | `heap-buffer-overflow`, a 2-byte read just past the 80-byte command line |

From [`run.log`](run.log):

```text
command line: Q:\qubes-rpc-services\file-receiver.exe
READ of size 2 at 0x507000000070 thread T0
    #0 0x5e46e2572849 in GetArgument /work/./getargument.inc:20:21
0x507000000070 is located 0 bytes after 80-byte region [0x507000000020,0x507000000070)
```

## How to run it

The file `getargument.inc` is a plain copy of the function. The driver gives it a command line that is an exact-size copy of the first program argument. It was built with `clang -g -O1 -fshort-wchar -fsanitize=address -o getarg-asan driver.c` and run with each command line above.

## Limits

Nothing ran on Windows. There the command line sits among other strings in the process parameters, so the scan reads those strings instead of faulting. If the scan meets a `|`, the function also writes a NUL over it. The same pass found two pipe-server items, which were only read in the source. `QpsDestroy()` clears only pointer-sized memory before freeing the server. `QpsAddClient()` leaks memory on its error paths.

## Files

| File | What |
|---|---|
| `run.log` | the three runs |
| `driver.c`, `getargument.inc` | the harness and the copied function |

In the log, `/work` replaces the internal work path.

Written with AI assistance: Gemini 4 Neon found it in a static analysis sweep, Claude Opus 5.5 verified it and wrote this page, and no step was checked by hand.
