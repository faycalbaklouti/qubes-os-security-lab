Bound per-file console log growth in `xenconsoled` so a single guest flooding newlines cannot fill dom0's root filesystem between `logrotate` runs.

Qubes enables `xenconsoled --log=all --timestamp=all` by default (patch `1004`), while `/etc/logrotate.d/xen` rotates weekly on a daily timer with no `size` or `maxsize` limit. Because `write_with_timestamp()` prepends a 22-byte timestamp to every newline across up to 150 2-KiB ring batches per second (~6.74 MiB/s), one unprivileged guest can fill 12 GiB of free space on dom0 `/` in ~30 minutes.

Add patch `0634` to cap each console log file at 64 MiB by default (configurable via `-m` / `--log-max-size=BYTES`, `0` disables) using `fstat()` once per write batch on the open `O_APPEND` descriptor. Both `logrotate` `copytruncate` and `SIGHUP` reopen reset `st_size` to 0 and resume logging automatically, and `xl console` pty output stays unaffected when the file cap is hit. Qubes 4.3 (`xen-4.19.6`) is also affected.

Numbered `0634` to avoid colliding with open PR #224 (`0630`); `xen.spec.in` touches the adjacent line after `Patch0629`. Clean against PR #223.

Tested on `xen-4.22.0` with `patch -p1 -F0`, full `tools/console` `-Wall -Werror` build, and a 10-case ASan/UBSan test harness linking `tools/console/daemon/{main.c,io.c}` (`copytruncate`, `SIGHUP`, `O_APPEND` restart, `EINTR` partial writes, pty liveness, negative CLI rejection, and 1 `fstat()` per post-cap 2,048-newline batch). Not tested in a live dom0 service run.

Written with AI assistance.
