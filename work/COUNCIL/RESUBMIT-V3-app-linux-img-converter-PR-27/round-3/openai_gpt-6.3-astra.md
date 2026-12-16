BLOCKING: none

NON-BLOCKING:
- The smallest fix is to add `-T` to the existing `mv` so it treats the destination as an exact path. The diff does only that. | Keep `qvm-convert-img.gnome:9`.
- The wrapper owns the rename at line 9. Line 12 passes the resulting path to the converter. There is one rename before and after the change. | Keep both lines.
- Searched the repository for `mv`, `rename`, `untrusted`, wrapper references and fixtures. `qvm-convert-img-gnome:7` has a similar rename, but `Makefile:52` installs the dotted wrapper. No shared rename helper, constant or test fixture exists here. | Leave the uninstalled script alone.
- No hunks, branches or tests warrant removal. No tests were added or changed, including guard-only tests. | Keep the single hunk.
- `-f` still permits replacement of regular files. A directory now causes the existing `set -e` to stop conversion, while a symlink to a directory is replaced itself. No other defaults, operators or public behavior change. | Keep the existing error handling.

CHOICE: n/a

VERDICT: ship
