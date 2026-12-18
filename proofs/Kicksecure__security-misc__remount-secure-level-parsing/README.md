# security-misc remount-secure: level 1, the `--check` default and `remountsecure=N` are broken on master (kept in this tracker, not sent upstream)

The remount-secure script of security-misc remounts the home and temporary directories with nosuid and nodev, and optionally noexec. On Kicksecure/security-misc master (`3e4f1dae`, version 54.3-1), its option parsing has three bugs:

- `remount-secure 1` stops with `ERROR: syntax error` and changes nothing.
- `remount-secure --check` without a level audits level 1 instead of the documented level 3.
- With `remountsecure=2` on the kernel command line, the script stops with `BASH_REMATCH[3]: unbound variable`. `remount-secure.service` takes this path, so the service fails. By the code, all four values `remountsecure=0|1|2|3` fail the same way. A second `=~` match replaces `BASH_REMATCH` before the value is read. Only `=2` was booted.

This is a functional regression, not a security issue. Only the master version has the code, 54.3-1 in the developers repository. The stable package 54.2-1 and the 53.0-1 that ships in the Qubes OS 4.3.2 Whonix templates don't have it. The service is disabled by default, and upstream documents the feature as in development. No user has reported it, so it is recorded here with a patch and was not sent to the maintainers.

The test ran live in a Whonix 18 qube on Qubes OS 4.3.2, with the packaged script, before and after the fix. The output is in the four `05-*` logs under [`logs/`](logs/).

## Result

The test compared the master package, 3:54.3-1, with a patched build of it, both installed in a Whonix 18 qube. The first column gives the arguments of `remount-secure`. "Boot option 2" means that the qube booted with `remountsecure=2` on the kernel command line:

| Arguments | master | with the fix |
|---|---|---|
| `1` | exit 1, `ERROR: syntax error`, nothing remounted | exit 0, level 1 applied |
| `--check` | audits level 1 (no `noexec` expected on `/home`) | audits level 3 (`INFO: level 3/3 (high)`) |
| `--check 1` | audits level 1 | audits level 1 |
| none, boot option 2 | exit 1, unbound variable | exit 0, level 2 applied |
| service start, boot option 2 | failed | active |
| `1 --force`, boot option 2 | exit 1, `unbound variable` | exit 0, level 1 |
| none, no boot option | exit 1, usage error | exit 1, usage error |
| `2 --force`, then `3 --force` | exit 0, `noexec` on `/tmp`, then also on `/home` | the same |

The service was started with `systemctl start remount-secure.service`.

Before, from [`logs/05-before-cmdline-args.log`](logs/05-before-cmdline-args.log) and [`logs/05-before-kernel-parameter.log`](logs/05-before-kernel-parameter.log):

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

After, from [`logs/05-after-cmdline-args.log`](logs/05-after-cmdline-args.log) and [`logs/05-after-kernel-parameter.log`](logs/05-after-kernel-parameter.log):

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

Evidence tier: live on a real Whonix 18 qube, with the real script from the real package. The kernel command line parameter was real too: it was set with `qvm-prefs` and `kernelopts`, then the qube was restarted.

- Qube: a StandaloneVM cloned from the `whonix-gateway-18` template of Qubes OS 4.3.2, after the template was updated from the Whonix and Kicksecure stable repositories on 13 December 2026. It runs Debian 13.8, without a netvm. Its boot_ids are in each log.
- Host: Qubes OS 4.3.2 running nested under KVM, with dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213` and `qubes-core-dom0 4.3.53`. KSM is on at the outer host (L0), and nothing here depends on timing or memory accounting.
- Before: `security-misc-shared_54.3-1_all.deb`, sha256 `c24d55ce0ae272a5...`. It was built with `dpkg-buildpackage` in a Debian 13 container from master `3e4f1dae`, then installed. This version is not in the stable repository. Its `remount-secure` has sha256 `006d2a02095f1ca4...`.
- After: `security-misc-shared_54.3-1+expu15f05_all.deb`, sha256 `8f5e94042b40ca51...`, the same tree plus the patch. It differs from the master build only in `remount-secure` and the changelog ([`package-build/build02.out`](package-build/build02.out)). Its `remount-secure` has sha256 `c3f96b3b9e9e007a...`.

The shipped 3:53.0-1 was checked in a qube of the Whonix-Workstation template, which was not updated. Its `remount-secure` has no `level_to_mount_options`. The service is disabled there ([`logs/shipped-template-check.log`](logs/shipped-template-check.log)).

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

[`scripts/t05.sh`](scripts/t05.sh) runs the commands of the table. After each remount it prints the mount options of the home directory and the two temporary directories.

## Patch

[The patch](patch/0001-remount-secure-fix-level-1-check-default-and-cmdline-level.patch) is based on Kicksecure/security-misc master `3e4f1dae`. It changes only `parse_options()` and `level_to_mount_options()` (+27, -29).

## Not covered

- The dracut module that runs `remount-secure` from the initramfs. The test qube booted with a kernel and initramfs from dom0, so that path does not exist here.
- Kicksecure on real hardware or in other hypervisors.
- `remountsecure=0`, `=1` and `=3` on the kernel command line. Only `=2` was booted.
- After the fix, `remount-secure --check 1` still reports one deviation in this qube. It is `/boot/efi`, which does not exist here ([`logs/05-after-check-level1-detail.log`](logs/05-after-check-level1-detail.log)). That is a separate matter and was not looked into.

## Files

- [`logs/`](logs/): the before and after runs, the detail of the level 1 check, and the check of the shipped package.
- [`scripts/`](scripts/): the test that ran in the qube.
- [`package-build/`](package-build/): the package builds and their checksums.
- [`patch/`](patch/): the patch.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
