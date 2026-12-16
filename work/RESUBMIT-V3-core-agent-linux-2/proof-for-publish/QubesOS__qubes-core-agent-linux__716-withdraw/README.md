# QubesOS/qubes-core-agent-linux#716: why the pull request was withdrawn

The posted version reads the file checker's error output into the same variable as the total size, so the pull request is withdrawn. Its head is `ea469216`. Text on that output during a successful check becomes part of the size. The progress bar's arithmetic then fails on it.

The pull request shows the checker's error in a dialog when "Copy to other qube" or "Move to other qube" refuses a file (QubesOS/qubes-issues#10621).

The branch captures the check with `2>&1`:

```
if output=$(/usr/lib/qubes/qubes-fs-tree-check \
    --allow-symlinks --allow-directories --machine -- "$@" 2>&1); then
```

`main` (`573c5c05`) captures stdout only, so the size stays a number.

## Scratch check (16 December)

The check ran in a Fedora 44 container with bash 5.3.9 ([size-check.sh](scripts/size-check.sh), [full output](logs/size-check.txt)). The script builds the checker from both trees and runs each tree's capture on a 4-byte file. Then it evaluates the progress bar's expression `$((100 * pos / size))` under the options of the copy script (`set -e -o pipefail`).

A missing preload library puts text on stderr during a successful check. The dynamic loader prints a warning for it, and the checker still exits 0.

| Tree | Stderr | Captured size | Progress expression |
|---|---|---|---|
| `main` | empty | `4` | `0` |
| `main` | loader warning | `4` | `0` |
| `ea469216` | empty | `4` | `0` |
| `ea469216` | loader warning | the warning text, a newline, then `4` | `arithmetic syntax error in expression` |

The decisive lines:

```
== posted: if output=$(/usr/lib/qubes/qubes-fs-tree-check  --allow-symlinks --allow-directories --machine -- "$@" 2>&1); then
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

The scratch check runs the capture and the expression, not the whole script in a file manager. It doesn't show what the user sees when the expression fails.

## Why it wasn't revised

The rewrites kept the message apart from the size, and reviews turned each of them down. One ran the checker a second time to get the message, and reviewers rejected the second run. Another kept the error output in a temporary file. Then every copy needs a writable temporary directory.

With an unusable temporary directory, that version exits when it creates the file, before the check runs. The script on `main` creates no file there ([mktemp-check.txt](logs/mktemp-check.txt)). A fix that handles both cases needs more design than fits this pull request. QubesOS/qubes-issues#10621 stays open.

Written with AI assistance: the AI ran the scratch checks and wrote this page, and nothing was checked by hand.
