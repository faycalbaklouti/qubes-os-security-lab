On every boot under systemd, `mount-dirs.sh` ends with `systemctl daemon-reload`. PID 1 then re-runs all generators and reloads all unit files while `local-fs.target` waits for `qubes-mount-dirs.service`.

custom-persist (91d312a) added the reload for runtime drop-ins for `home.mount` and `usr-local.mount`. Since 0a8274b, custom-persist writes only flag files. The units check them with `ConditionPathExists=` at startup, after `qubes-mount-dirs.service`. So the reload is no longer needed. `exit 0` stays because without systemd the previous command returns 1 and `qubes-core-early` checks the exit status.

The reload ran after `/rw` was mounted, so it also loaded unit files that a template links there. Without it, such units are not loaded at boot, as on R4.2. Nothing in this repository creates such links.

The new test runs `mount-dirs.sh` with stub commands and custom-persist enabled. It checks for both flags and no `systemctl` calls under systemd, and exit status 0 otherwise.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the reload, wrote the change, the unit test and this description, and ran the live boot test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
