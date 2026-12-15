Fixes the cross-boundary isolation bugs reported in #13 on top of `f433e66` (preserving `append _CMDS` / `execute_commands` / `QB_DRY_RUN` / `TRY`):

- Validates `$CELL`, `$_USER`, `$_SHELL`, `$_COMPAT`, `$_DPI`, `$_socket`, and `$_REDIRECT` with whole-string POSIX `case` checks (blocking multiline smuggling across line-by-line `eval` and `master.passwd.local`), single-quotes `$_CMD`, `$_xresources`, and `daemon -t` titles, and passes `/compat` commands via positional parameters.
- Rejects symlinks on jail `.Xresources` and parent dirs and passes `-nocpp` to `xrdb`. The jail's file is read with `jexec -l -U "$_USER" ... cat` and piped to `xrdb`, because the jail controls how long `life_await_xephyr_launch` waits and could swap the file for a symlink to a host file before host-root `xrdb` opened it.
- Rejects unsafe/multiline `/compat/*` names in `exec.poststart`, removes `resolvconf.conf` symlinks inside `chroot` in `exec.created`, mounts VM zvols `nosuid,noexec` in `ops.sh`, and fixes `XI_RawKeyRelease` leaving `ctrl_dn`/`shift_dn` stuck in `c_code/xephyr-xclip.c`.

Tested with `/bin/sh -n` and `bash --posix -n` (`5/5`), Clang ASan/UBSan (`4/4`), shell security suite (`8/8`), and functional `qb-cmd` `DRY_RUN`/`TRY` tests (`3/3`). The `.Xresources` change was tested on Linux with Xvfb, running the real `compose_xresources_modifications` with `jexec` stubbed by `chroot`: a symlink swapped in after the check no longer loads the host file, and normal jail and host `.Xresources` still load. Not booted on FreeBSD.

Fixes #13

Written with AI assistance.
