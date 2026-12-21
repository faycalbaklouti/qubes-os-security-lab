# Class Check — X44-0257

No class changes. All 8 functions in `tools/console/daemon/main.c` and `tools/console/daemon/utils.c` (tree `r44`) remain class `D0` (dom0 only).

## Verification summary

Under Qubes OS defaults, `xenconsoled` is launched exclusively in dom0 by `xenconsoled.service` (`tools/hotplug/Linux/systemd/xenconsoled.service.in`, patched by Qubes `1004-systemd-enable-xenconsoled-logging-by-default.patch`):

- `ExecStartPre=/bin/grep -q control_d /proc/xen/capabilities` restricts startup to dom0.
- `ExecStart=/usr/sbin/xenconsoled -i --log=all --log-dir=/var/log/xen/console --replace-escape --timestamp=all` passes `-i` (`is_interactive = true`), bypassing `daemonize()` and `child_exit()` altogether.
- `main.c:188` enforces `geteuid() != 0`.
- `qubes-vmm-xen/xen.logrotate` rotates `/var/log/xen/console/*.log` with `copytruncate` (does not send `SIGHUP`).
- `tools/console/daemon/io.c:572` creates guest PTYs with `openpty()` (glibc `O_NOCTTY`), and only dom0 `xenconsole` accesses the slave PTY; guests only write to the shared console ring page and cannot trigger PTY hangup `SIGHUP`.
- `tools/console/daemon/io.c` (which reads guest console rings and xenstore nodes) is already classed `G` in chunk `X44-0212`.

| File | Function | Lines | Initial class | Final class | Justification |
|---|---|---:|---|---|---|
| `tools/console/daemon/main.c` | `handle_hup` | 44-47 | D0 | D0 | Registered as `SIGHUP` handler in `main.c:193`; only dom0 root/systemd can signal root `xenconsoled`. |
| `tools/console/daemon/main.c` | `usage` | 49-53 | D0 | D0 | Called only from `main.c:122` on dom0 CLI `-h`/`--help`. |
| `tools/console/daemon/main.c` | `version` | 55-58 | D0 | D0 | Called only from `main.c:125` on dom0 CLI `-V`/`--version`. |
| `tools/console/daemon/main.c` | `increase_fd_limit` | 60-93 | D0 | D0 | Called once at dom0 startup from `main.c:198` before `xen_setup()`/`handle_io()`; uses only compile-time `DOMID_FIRST_RESERVED` and dom0 `RLIMIT_NOFILE`. |
| `tools/console/daemon/main.c` | `main` | 95-214 | D0 | D0 | Dom0 process entry point parsing trusted systemd/dom0 `argv`; delegates guest I/O to `io.c:handle_io()` (already G-class in `X44-0212`). |
| `tools/console/daemon/utils.c` | `child_exit` | 41-44 | D0 | D0 | Registered only inside `daemonize()` at `utils.c:97` (bypassed under Qubes `-i`); `xenconsoled` spawns no children after `daemonize()` and only dom0 root can deliver `SIGCHLD`. |
| `tools/console/daemon/utils.c` | `daemonize` | 46-102 | D0 | D0 | Called only from `main.c:201` at dom0 startup when `-i` is omitted (bypassed under Qubes systemd `-i`); `pidfile` comes only from dom0 CLI or compile-time path. |
| `tools/console/daemon/utils.c` | `xen_setup` | 104-138 | D0 | D0 | Called once at dom0 startup from `main.c:204`; connects to dom0 `xenstored` and `privcmd` and registers constant watches (`@introduceDomain`, `@releaseDomain`, token `"domlist"`) without parsing guest data. |
