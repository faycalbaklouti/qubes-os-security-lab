BLOCKING: none

NON-BLOCKING:
- `git/git-qrexec:5` | Removing the logging pipeline's `exec cat` and its subshell is the smallest fix that preserves request logging. The diff does only that.
- `git/git-qrexec:5-6` | The forwarding pipeline on line 6 owns Git's input. Both lines already emitted the request header. The number of header writers stays at two; the number of Git input readers drops from two to one.
- `git/git-qrexec:6` | Keep the existing forwarding `cat`. A repository search for `GIT_EXT_SERVICE`, `git-qrexec`, `qubes.Git`, `exec cat` and test fixtures found no other forwarding helper, constant or fixture to reuse.
- `git/git-qrexec:5` | Delete nothing further. Removing the entire line would also remove request logging. No branches or tests were added or changed. The supplied byte-count reproducer checks forwarded data rather than a guard.
- `git/git-qrexec:5-6` | Bash logs now contain only the request header, as under dash. The logging destinations, append and overwrite modes, background execution, RPC arguments and defaults remain unchanged.
- `commit-msg.txt:5-7` | Drop the categorical claim that operations fail on every Bash client. The original forwarded all bytes in 3 of 20 `bash --posix` runs. Say that clone, pull and push can hang or fail. The supplied live Qubes run is still pending.

CHOICE: n/a

VERDICT: ship
