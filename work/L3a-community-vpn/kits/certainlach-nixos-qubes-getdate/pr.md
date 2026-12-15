Title: qubes-core-admin: fix qubes.GetDate argument handling (slop)

On a NixOS dom0, Windows qubes can't sync their clock, and Linux qubes only get whole seconds. The bash port of `qubes.GetDate` counts arguments like Python's `sys.argv`, which includes the program name.

| Call | Used by | Before | After |
|---|---|---|---|
| `qubes.GetDate` | Qubes Windows Tools | exits 1, "wrong number of arguments" | seconds |
| `qubes.GetDate+nanoseconds` | `qvm-sync-clock` in Linux qubes | seconds | nanoseconds |

The script now accepts zero or one argument and returns nanoseconds when the argument is non-empty, like upstream's `"+nanoseconds" if sys.argv[1] else ""`.

I tested it by extracting the script from `default.nix` and calling it the way qrexec does (argument as `$1`), before and after the change. I also checked that the file still evaluates. I didn't build the package or run it on a NixOS dom0.

Written with AI assistance.
