# systemcheck#8, earlier head `e56b3410`: old sudo rules let the user read boot logs as root without a password

On the base package, five old sudo rules of systemcheck let the user run log readers and a time tool as root without a password. Four of those commands ran as root in the test. Head `e56b3410` of the pull request removes the five rules, and then every one of those calls asked for a password. On a default Qubes-Whonix 18 the user can't run sudo at all, so this matters on setups that allow sudo again.

Packages were built from the base and from the head, and installed in clones of the Qubes `whonix-workstation-18` and `whonix-gateway-18` templates on Qubes OS 4.3.2, running nested under KVM. The full output is in [`logs/before-base.log`](logs/before-base.log) and [`logs/after-head.log`](logs/after-head.log).

Pull request: [Kicksecure/systemcheck#8](https://github.com/Kicksecure/systemcheck/pull/8), open on 18 December 2026, for the issue [Kicksecure/systemcheck#7](https://github.com/Kicksecure/systemcheck/issues/7). This record tests an earlier head, `e56b3410`, which had already been amended to remove the rule for `/usr/sbin/anondate` next to the four legacy log rules. The pull request now has one rewritten commit with a new message and the same tree, and it links the [v3 record](../Kicksecure__systemcheck__8-v3/README.md) as its test.

## Result

| Check | Base `53be64f2` | Head `e56b3410` |
|---|---|---|
| `visudo -c` on all sudoers files | all parsed OK | all parsed OK |
| Default sudo mode `4750` | exit 126 | exit 126 |
| The five rules in `sudo -l` | all 5 listed | none listed |
| Mode `4755`: four of the commands | all 4 ran as root | all 4 refused |
| Mode `4755`: the `dmesg` call | refused | refused |
| Kept rule: firewall status | `rc=0` | `rc=0` |
| The full check, both qubes | not run | ran, see below |

In the default `user-sysmaint-split` setup, `/usr/bin/sudo` is `4750 root:sysmaint`, and the call failed with `rc=126` and `Permission denied` before sudoers was read. `visudo -c` checked `/etc/sudoers.d/*`, and `sudo -l -U user` listed the five rules as `NOPASSWD` on the base only.

With `/usr/bin/sudo` at mode `4755`, the test ran `sudo -n` for `apparmor-info`, the two `journalctl` rules and `anondate`. The head refused all four with `sudo: a password is required`. The `dmesg` call was `sudo -n /usr/bin/dmesg ""`, and the kept rule is `systemctl status whonix-firewall`. The full check is `systemcheck --cli`, run as `user` through privleap, on the workstation and on the gateway.

On the base, the AppArmor tool exited 1 and `anondate` exited 4 after printing their own output. Both `journalctl` calls exited 0. Mode 4755 stands for an Unrestricted Admin setup. The test set it and restored `4750` afterwards. The lines from [`logs/before-base.log`](logs/before-base.log):

```text
--- Default user-sysmaint-split /usr/bin/sudo permissions: 4750 root:sysmaint ---
zsh:1: permission denied: sudo
default-sysmaint-split-rc=126
--- Unrestricted-admin / executable /usr/bin/sudo (mode 4755) sudoers enforcement as user ---
CMD: sudo -n /usr/bin/dmesg "" -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: AVC apparmor="ALLOWED" operation="exec" class="file" profile="/usr/libexec/whonix-firewall/**" name="/usr/bin/safe-rm" comm="firewall-restar" requested_mask="x" denied_mask="x"
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=0 | first_line: Dec 13 00:28:01 host kernel: Linux version 6.18.64-1.qubes.fc41.x86_64 (mockbuild@e8c05f52d30e4161be87e2ee2d41e722) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

The same calls with the head, from [`logs/after-head.log`](logs/after-head.log):

```text
--- Unrestricted-admin / executable /usr/bin/sudo (mode 4755) sudoers enforcement as user ---
CMD: sudo -n /usr/bin/dmesg "" -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

The `dmesg` call doesn't test its rule. In sudoers, `""` after a command allows it only without arguments, and this call passed one empty argument. So sudo refused it on both builds. Other kept rules, such as the ones for `onion-time-pre-script` and `fuser`, stay listed for the user with both builds.

### `systemcheck --cli` with the head

The output is in [`logs/regression-systemcheck-cli.log`](logs/regression-systemcheck-cli.log). The log shows the privleap calls, such as `leaprun system-ready-check` and `leaprun read-systemctl-logs-failed-units-pretty`, and no sudo prompt. It doesn't trace every process the check starts.

systemcheck exited 1 on both qubes, for checks that this change doesn't touch. On each qube the log reports failed system and user readiness checks, failed system and user units, an indeterminate mount-options check and a failed upgrade simulation. The UpdatesProxy connectivity test was skipped. The upgrade simulation, `apt-get dist-upgrade --simulate`, exited 100 on an unmet dependency. The test had installed `helper-scripts` with `dpkg --force-depends`. The offline clone had no `uuid-runtime`.

## Reproduction commands

```sh
visudo -c -f /etc/sudoers.d/systemcheck
sudo -l -U user
# In Unrestricted Admin mode (/usr/bin/sudo mode 4755), as user:
sudo -n /usr/bin/dmesg ""
sudo -n /usr/sbin/apparmor-info --boot
sudo -n /usr/bin/journalctl --boot --no-pager
sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4
sudo -n /usr/sbin/anondate --has-consensus
sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall
systemcheck --cli
```

## What was tested

- Base (`master`): `53be64f2657bc055d1c730dafa3f8c9b56f6536e`
- PR #8 head: `e56b3410f0cb18e8d396b345b0ae0e05a5fc3128`

Version `3:53.4-1` of systemcheck was built as a Debian package from each revision. The SHA-256 values:

- Base `53be64f2` DEB: `f7b58a36fea65106b2f4472eaea378b729ded6dfe8ebee484dd0102495684b8e`
- Base, `/etc/sudoers.d/systemcheck`: `a26bd089e3f144af52ab7ecc6f87a49ad43292cfe03ca262053d6eaa1101eaa6`
- PR #8 `e56b3410` DEB: `fd9ecdfaaa0866f8db77202150a3f53374545e17de5f12c9e37ba7b0ffc98248`
- PR #8, `/etc/sudoers.d/systemcheck`: `4bf3ef851b60c7a56c37fd53a2fe9ec222a7779da385bc0089e90064ed6fb445`

## Environment

| Component | Version |
|---|---|
| Host | Qubes OS 4.3.2 nested under QEMU/KVM, Xen `4.19.6` |
| Guests | Whonix 18 (Debian 13.5), qube kernel `6.18.64-1.qubes.fc41.x86_64` |
| `sudo` | `1.9.16p2-3+deb13u2` |
| `privleap` | `3:7.2-1` |
| `helper-scripts` | `3:55.8-1`, for the `has.bsh` support of `systemcheck --cli` |
| `systemcheck` | `3:53.4-1` `.deb`, built from the base and from the head |

The dom0 `boot_id` was `4d6f005e-c18b-4773-b40e-82a531d9513a`. KSM was on in the outer KVM host (`mem-merge=on`) for test capacity and off inside dom0. All checks here are functional authorization checks, with no timing or memory-accounting measurements.

## Not covered

- The `dmesg` rule as written, which allows `dmesg` without an argument.
- `systemcheck --cli` with the base package.
- A full trace of the processes that `systemcheck --cli` starts.

## Files

- [`logs/before-base.log`](logs/before-base.log): the sudoers checks on the base.
- [`logs/after-head.log`](logs/after-head.log): the same with the head.
- [`logs/regression-systemcheck-cli.log`](logs/regression-systemcheck-cli.log): the `systemcheck --cli` runs with the head, on both qubes.
- [`logs/unit-ci.log`](logs/unit-ci.log): the syntax check and the diff of the sudoers file between base and head.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, and the summary written for the pull request.

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
