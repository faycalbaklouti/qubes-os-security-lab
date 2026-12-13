# security-misc remount-secure: level 1, the `--check` default and `remountsecure=N` are broken on master (kept in this tracker, not sent upstream)

`remount-secure` remounts `/home`, `/tmp` and other directories with `nosuid`, `nodev` and optionally `noexec`.
On Kicksecure/security-misc master (`3e4f1dae`, version 54.3-1) its option parsing has three bugs:

- `remount-secure 1` stops with `ERROR: syntax error` and changes nothing.
- `remount-secure --check` without a level audits level 1 instead of the documented level 3.
- With `remountsecure=0|1|2|3` on the kernel command line the script stops with
  `BASH_REMATCH[3]: unbound variable`. `remount-secure.service` takes this path, so the service fails.

This is a functional regression, not a security issue. The code is only on master (54.3-1, developers repository).
The stable package 54.2-1 and the 53.0-1 that ships in the Qubes OS 4.3.2 Whonix templates do not have it, the
service is disabled by default, and upstream documents the feature as in development. No user has reported it, so
it is recorded here with a patch and was not sent to the maintainers.

## Result

The real package from master and the same package with the fix, installed in a Whonix 18 qube:

| Command | master, 3:54.3-1 | 3:54.3-1 + fix |
|---|---|---|
| `remount-secure 1` | exit 1, `ERROR: syntax error`, nothing remounted | exit 0, level 1 applied |
| `remount-secure --check` | audits level 1 (no `noexec` expected on `/home`) | audits level 3 (`INFO: level 3/3 (high)`) |
| `remount-secure --check 1` | audits level 1 | audits level 1 |
| booted with `remountsecure=2`: `remount-secure` | exit 1, `BASH_REMATCH[3]: unbound variable` | exit 0, level 2 applied |
| booted with `remountsecure=2`: `systemctl start remount-secure.service` | failed | active |
| booted with `remountsecure=2`: `remount-secure 1 --force` | exit 1, `unbound variable` | exit 0, level 1 |
| `remount-secure` without arguments and without the kernel parameter | exit 1, usage error | exit 1, usage error |
| `remount-secure 2 --force`, `remount-secure 3 --force` | exit 0, `noexec` on `/tmp`, then also on `/home` | the same |

Before (`logs/05-before-cmdline-args.log`, `logs/05-before-kernel-parameter.log`):

```text
--- level 1 on the command line
$ remount-secure 1 -> exit 1
    INFO: level 1/3 (low)
    INFO: using noexec for all: no
    INFO: using noexec for most: no
    ERROR: syntax error. use either:
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev]  /var/tmp []
--- audit mode without a level (documented default: level 3)
$ remount-secure --check -> exit 1
    INFO: --check (audit only)
    INFO: using noexec for all: no
    INFO: using noexec for most: no
    audit lines: 3 OK, 15 DEVIATION; noexec expected on /home: 0
kernel command line: remountsecure=2
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev]  /var/tmp []
--- what remount-secure.service runs: no arguments, level from the kernel command line
$ remount-secure -> exit 1
    INFO: using noexec for all: no
    INFO: using noexec for most: no
    /usr/bin/remount-secure: line 190: BASH_REMATCH[3]: unbound variable
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev]  /var/tmp []
Job for remount-secure.service failed because the control process exited with error code.
See "systemctl status remount-secure.service" and "journalctl -xeu remount-secure.service" for details.
$ systemctl start remount-secure.service -> exit 1; state: failed
    remount-secure[1831]: /usr/bin/remount-secure: line 190: BASH_REMATCH[3]: unbound variable
```

After (`logs/05-after-cmdline-args.log`, `logs/05-after-kernel-parameter.log`):

```text
--- level 1 on the command line
$ remount-secure 1 -> exit 0
    INFO: level 1/3 (low)
    INFO: using noexec for all: no
    INFO: using noexec for most: no
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev]  /var/tmp [nosuid,nodev]
--- audit mode without a level (documented default: level 3)
$ remount-secure --check -> exit 1
    INFO: --check (audit only)
    INFO: level 3/3 (high)
    INFO: using noexec for all: yes
    audit lines: 7 OK, 11 DEVIATION; noexec expected on /home: 1
kernel command line: remountsecure=2
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev]  /var/tmp []
--- what remount-secure.service runs: no arguments, level from the kernel command line
$ remount-secure -> exit 0
    INFO: level 2/3 (medium)
    INFO: using noexec for all: no
    INFO: using noexec for most (not all): yes
    mount options now: /home [nosuid,nodev]  /tmp [nosuid,nodev,noexec]  /var/tmp [nosuid,nodev,noexec]
$ systemctl start remount-secure.service -> exit 0; state: active
    systemd[1]: Finished remount-secure.service - remount /home /tmp /dev/shm /run with nosuid,nodev (default) and noexec (opt-in).
```

`--check` exits 1 whenever it finds a deviation, which is expected on a qube that is not at level 3.

## Environment

Evidence tier: live on a real Whonix 18 qube, with the real script from the real package and a real kernel command
line parameter (`qvm-prefs u15-kick kernelopts`, then a restart of the qube).

- Qube: `u15-kick`, a StandaloneVM cloned from the `whonix-gateway-18` template of Qubes OS 4.3.2 after the template
  was updated from the Whonix and Kicksecure stable repositories on 13 Dec 2026 (Debian 13.8). No netvm. Qube
  boot_ids are in each log.
- Host: a nested Qubes OS 4.3.2 lab under KVM (dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213`,
  `qubes-core-dom0 4.3.53`). KSM is on at the outer host (L0). Nothing here depends on timing or memory accounting.
- Before: `security-misc-shared_54.3-1_all.deb` (sha256 `c24d55ce0ae272a5...`), built with `dpkg-buildpackage` in a
  Debian 13 container from master `3e4f1dae` and installed with `dpkg -i`. This version is not in the stable
  repository. `remount-secure` sha256 `006d2a02095f1ca4...`.
- After: `security-misc-shared_54.3-1+expu15f05_all.deb` (sha256 `8f5e94042b40ca51...`), the same tree plus the
  patch. It differs from the master build only in `remount-secure` and the changelog (`package-build/build02.out`).
  `remount-secure` sha256 `c3f96b3b9e9e007a...`.

The shipped 3:53.0-1 was checked on a qube from the unmodified template: its `remount-secure` has no
`level_to_mount_options` and the service is disabled (`logs/shipped-template-check.log`).

## Commands

```text
# dom0
qvm-run -p -u root u15-kick 'dpkg -i /root/u15/debs/security-misc-shared_54.3-1_all.deb'
qvm-run -p -u root u15-kick 'bash /run/u15/t05.sh'              # no kernel parameter
qvm-prefs u15-kick kernelopts "$(qvm-prefs u15-kick kernelopts) remountsecure=2"
qvm-shutdown --wait u15-kick; qvm-start u15-kick
qvm-run -p -u root u15-kick 'bash /run/u15/t05.sh'              # kernel parameter
# then the same again after dpkg -i of the package with the fix
```

`scripts/t05.sh` runs the commands of the table and prints the mount options of `/home`, `/tmp` and `/var/tmp`
after each remount.

## Patch

`patch/0001-remount-secure-fix-level-1-check-default-and-cmdline-level.patch` on Kicksecure/security-misc master
`3e4f1dae` (27 lines added, 29 removed, all in `parse_options()` and `level_to_mount_options()`).

## Not covered

- The dracut module that runs `remount-secure` from the initramfs. Qubes qubes boot with a kernel and initramfs
  from dom0, so that path does not exist here.
- Kicksecure on real hardware or in other hypervisors.
- `remountsecure=0`, `=1` and `=3` on the kernel command line; only `=2` was booted.
- After the fix `remount-secure --check 1` still reports one deviation in this qube: `/boot/efi`, which does not
  exist here (`logs/05-after-check-level1-detail.log`). That is a separate matter and was not looked into.
