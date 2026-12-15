`vm-systemd/mount-dirs.sh` ends with `systemctl daemon-reload` (line 50): at every qube boot, PID 1 reruns all generators and reloads all unit files while `local-fs.target` waits for `qubes-mount-dirs.service`. The reload came with custom-persist (91d312a), which then wrote runtime drop-ins for `home.mount` and `usr-local.mount`; since 0a8274b it only creates flag files, checked by `ConditionPathExists=` when these units start, after this service.

The reload runs before `usr-local.mount` and `qubes-bind-dirs.service`, so it never loaded units from `/usr/local` or bind-dirs. But it runs after `/rw` is mounted, so it also loaded unit files and drop-ins that a template links into `/rw`: such links need their own reload again, as on 4.2 (no reload there). Nothing in this repository creates them.

This replaces the line with `exit 0`: reloads requested by this package during a qube boot go from 1 to 0 (minimal-netvm and minimal-usbvm qubes still reload in `setup-minimal-vm`). `exit 0` stays: without systemd and with custom-persist the command before it fails, and `vm-init.d/qubes-core-early` checks the exit status.

Unit tests: the new `qubesagent/test_mount_dirs.py` runs the real `mount-dirs.sh` and `init/functions` with stub commands. On main, `test_00` and `test_01` fail (the stub `systemctl` gets `daemon-reload`); with this change all 3 pass, and `test_10` checks the exit status without systemd. Other `./run-tests` results and shellcheck are unchanged.

End to end on a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6): this commit was cherry-picked onto `v4.3.48` (files identical to this head, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/50e99ad3d62f9957575f96ec7b649424de2fda17/proofs/QubesOS__qubes-core-agent-linux__709/backport-equivalence.txt)), built as `qubes-core-agent` RPMs and installed in a Fedora 44 template clone. Each package booted a qube twice: once normally, and once with custom-persist and only `/usr/local` persistent.

| Boot | Stock 4.3.48 | With this PR |
|---|---|---|
| Reloads requested by `qubes-mount-dirs.service` (normal / custom-persist) | 1 / 1 | 0 / 0 |
| `qubes-mount-dirs` result | success | success |
| Unit states, `dev-disk-by*` left out | baseline | identical to stock in both boots |
| Mounts, flags, writing to `/home` | baseline | same as stock |

```
# stock 4.3.48, normal boot (PID 1 journal)
[    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
reload requests during boot: 1
# with this PR, same boot
reload requests during boot: 0
```

Debian templates weren't tested live. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178168919). Full logs and unit lists: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/50e99ad3d62f9957575f96ec7b649424de2fda17/proofs/QubesOS__qubes-core-agent-linux__709/README.md).

4.3 is affected (same line at `mount-dirs.sh:40`); the commit cherry-picks cleanly onto release4.3, where the tests pass too.

#681 also edits `mount-dirs.sh` and `init/functions`, other open PRs the RPM spec: `git merge-tree` adds no conflict with any of them, and the new test passes merged with #681. I can rebase if needed.

<details><summary>Before: stock qubes-core-agent 4.3.48 (normal boot, custom-persist boot)</summary>

```
### run stock: template fedora-44-xfce  [2026-12-12T19:41:57Z]
### A: normal boot  [2026-12-12T19:42:05Z]
qubes-core-agent-4.3.48-1.fc44.x86_64
d661fcc716688a35e9d6a06f7c43c8c5ed61030db849466e5d3e905fd65a8937  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
[    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
[    3.347352] fedora systemd[1]: Reloading...
reload requests during boot: 1
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home /dev/xvdb[/home] ext4
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
132
[boot]
Startup finished in 1.091s (kernel) + 3.842s (userspace) = 4.934s 
[home works]
/home/user/test-ok
### B: custom-persist on, only /usr/local persistent  [2026-12-12T19:42:15Z]
qubes-core-agent-4.3.48-1.fc44.x86_64
d661fcc716688a35e9d6a06f7c43c8c5ed61030db849466e5d3e905fd65a8937  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
[    3.538574] fedora systemd[1]: Reload requested from client PID 394 ('systemctl') (unit qubes-mount-dirs.service)...
[    3.538957] fedora systemd[1]: Reloading...
reload requests during boot: 1
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home (not a mount point)
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
custom-persist
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
131
[boot]
Startup finished in 1.389s (kernel) + 3.884s (userspace) = 5.274s 
[home works]
/home/user/test-ok
### end stock  [2026-12-12T19:42:18Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/50e99ad3d62f9957575f96ec7b649424de2fda17/proofs/QubesOS__qubes-core-agent-linux__709/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-agent 4.3.48 with this PR (same boots)</summary>

```
### run pr709: template test-t709  [2026-12-12T19:42:18Z]
### A: normal boot  [2026-12-12T19:42:26Z]
qubes-core-agent-4.3.48-1.pr709.fc44.x86_64
93946801c9f9e9de424b77879a1fbf596740e913840fff32c486a5c9ed631927  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
reload requests during boot: 0
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home /dev/xvdb[/home] ext4
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
132
[boot]
Startup finished in 1.159s (kernel) + 3.869s (userspace) = 5.029s 
[home works]
/home/user/test-ok
### B: custom-persist on, only /usr/local persistent  [2026-12-12T19:42:36Z]
qubes-core-agent-4.3.48-1.pr709.fc44.x86_64
93946801c9f9e9de424b77879a1fbf596740e913840fff32c486a5c9ed631927  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
reload requests during boot: 0
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home (not a mount point)
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
custom-persist
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
131
[boot]
Startup finished in 974ms (kernel) + 3.832s (userspace) = 4.806s 
[home works]
/home/user/test-ok
### end pr709  [2026-12-12T19:42:39Z]
```

Full log: [after-pr709.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/50e99ad3d62f9957575f96ec7b649424de2fda17/proofs/QubesOS__qubes-core-agent-linux__709/logs/after-pr709.txt)

</details>

Written with AI assistance.
