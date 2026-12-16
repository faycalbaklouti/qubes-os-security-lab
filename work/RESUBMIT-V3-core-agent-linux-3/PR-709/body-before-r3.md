At every boot of a qube running systemd, `mount-dirs.sh` ends with `systemctl daemon-reload`. PID 1 then re-runs all generators and reloads all unit files while `local-fs.target` waits for `qubes-mount-dirs.service`.

The reload came with custom-persist (91d312a), when `disable_persistent_home()` and `disable_persistent_usrlocal()` wrote runtime drop-ins for `home.mount` and `usr-local.mount`. Since 0a8274b they only create flag files, and `ConditionPathExists=` in those units checks them when they start, which is after `qubes-mount-dirs.service`. So the reload is no longer needed, and this removes it. `exit 0` stays because without systemd the previous command returns 1 and `qubes-core-early` checks the exit status.

One side effect: the reload ran after `/rw` was mounted, so it also loaded unit files that a template links into `/rw`. Without it, such units are not loaded at boot, as on R4.2. Nothing in this repository creates such links, and I didn't test that case.

The second commit adds a unit test that runs the real `mount-dirs.sh` with stub commands and custom-persist enabled. Under systemd it checks that no `systemctl` runs and both flag files are created; without systemd it checks the exit status.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2, with the change cherry-picked onto v4.3.48, built and installed in a clone of the Fedora 44 template. Stock 4.3.48 logs one reload request from `qubes-mount-dirs.service` on every boot; with the change there is none, both in a normal boot and with custom-persist enabled and only `/usr/local` persistent. In all boots `qubes-mount-dirs` succeeded, and unit states, mounts and writing to `/home` were the same as stock. `./run-tests` passes on each commit; the new test fails on main and passes with the first commit. I didn't test Debian templates or a unit linked into `/rw`, and I didn't measure boot time, so I don't claim a speed-up. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Stock 4.3.48, normal boot:
```
[    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
reload requests during boot: 1
```
With the change, same boot:
```
reload requests during boot: 0
```
Unit test:
```
### arm 709-test-on-main: base origin/main, overlays: qubesagent/test_mount_dirs.py:v3-709
test_00_custom_persist_without_reload (qubesagent.test_mount_dirs.TestMountDirs.test_00_custom_persist_without_reload) ... FAIL
### arm 709-fix-and-test: base v3-709, overlays: 
Ran 2 tests in 0.030s
OK
```

</details>

Written with AI assistance: AI models found the reload, wrote the change, the unit test and this description, and ran the live boot test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
