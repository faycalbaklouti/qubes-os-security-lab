`vm-systemd/mount-dirs.sh` ends with `systemctl daemon-reload` (line 50): at every qube boot, PID 1 reruns all generators and reloads all unit files while `local-fs.target` waits for `qubes-mount-dirs.service`. The reload came with custom-persist (91d312a), which then wrote runtime drop-ins for `home.mount` and `usr-local.mount`; since 0a8274b it only creates flag files, checked by `ConditionPathExists=` when these units start, after this service.

The reload runs before `usr-local.mount` and `qubes-bind-dirs.service`, so it never loaded units from `/usr/local` or bind-dirs. But it runs after `/rw` is mounted, so it also loaded unit files and drop-ins that a template links into `/rw`: such links need their own reload again, as on 4.2 (no reload there). Nothing in this repository creates them.

This replaces the line with `exit 0`: reloads requested by this package during a qube boot go from 1 to 0 (minimal-netvm and minimal-usbvm qubes still reload in `setup-minimal-vm`). `exit 0` stays: without systemd and with custom-persist the command before it fails, and `vm-init.d/qubes-core-early` checks the exit status.

Unit tests: the new `qubesagent/test_mount_dirs.py` runs the real `mount-dirs.sh` and `init/functions` with stub commands. On main, `test_00` and `test_01` fail (the stub `systemctl` gets `daemon-reload`); with this change all 3 pass, and `test_10` checks the exit status without systemd. Other `./run-tests` results and shellcheck are unchanged.

End to end on a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6): this commit was cherry-picked onto `v4.3.48` (files identical to this head, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__709 backport-equivalence.txt@@)), built as `qubes-core-agent` RPMs and installed in a Fedora 44 template clone. Each package booted a qube twice: once normally, and once with custom-persist and only `/usr/local` persistent.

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

Debian templates weren't tested live. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178168919). Full logs and unit lists: [proof](@@PROOF QubesOS__qubes-core-agent-linux__709@@).

4.3 is affected (same line at `mount-dirs.sh:40`); the commit cherry-picks cleanly onto release4.3, where the tests pass too.

#681 also edits `mount-dirs.sh` and `init/functions`, other open PRs the RPM spec: `git merge-tree` adds no conflict with any of them, and the new test passes merged with #681. I can rebase if needed.

@@FOLD QubesOS__qubes-core-agent-linux__709 | Before: | Before: stock qubes-core-agent 4.3.48 (normal boot, custom-persist boot)@@

@@FOLD QubesOS__qubes-core-agent-linux__709 | After: | After: qubes-core-agent 4.3.48 with this PR (same boots)@@

Written with AI assistance.
