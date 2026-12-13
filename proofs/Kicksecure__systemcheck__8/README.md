# Kicksecure/systemcheck#8 end-to-end test

I built `systemcheck` (`3:53.4-1`) as Debian packages from base `53be64f2` and PR head `e56b3410` (amended so `/usr/sbin/anondate` is removed alongside the four legacy `dmesg`, `apparmor-info`, and `journalctl` `NOPASSWD` sudoers rules), installed each into Qubes `whonix-workstation-18` and `whonix-gateway-18` clones on Qubes OS 4.3.2, and tested `visudo -c`, `sudo -l -U user`, `sudo -n` enforcement, and `systemcheck --cli`.

On default Qubes-Whonix 18 (`user-sysmaint-split` enabled), `/usr/bin/sudo` is mode `4750` `root:sysmaint`, so `user` already gets `rc=126` (`Permission denied`) before sudoers evaluation. In Unrestricted Admin setups (tested by setting `/usr/bin/sudo` to `4755` and restoring `4750` afterwards), the base package let unprivileged `user` run all five removed `NOPASSWD` commands as root (`rc=0`), whereas PR #8 refused all five (`sudo: a password is required`, `rc=1`) while keeping `systemctl status whonix-firewall` (`rc=0`) and `privleap`-backed `systemcheck --cli` checks working.

## What was tested

PR: [Kicksecure/systemcheck#8](https://github.com/Kicksecure/systemcheck/pull/8)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `53be64f2657bc055d1c730dafa3f8c9b56f6536e` |
| PR #8 head | `e56b3410f0cb18e8d396b345b0ae0e05a5fc3128` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`) |
| Guest OS | Whonix 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `sudo` | `1.9.16p2-3+deb13u2` |
| `privleap` | `3:7.2-1` |
| `helper-scripts` | `3:55.8-1` (for `systemcheck --cli` `has.bsh` support) |
| `systemcheck` | `3:53.4-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional authorization checks, with no timing or memory-accounting measurements.

| Build | `.deb` SHA-256 | `/etc/sudoers.d/systemcheck` SHA-256 |
|---|---|---|
| Base `53be64f2` | `f7b58a36fea65106b2f4472eaea378b729ded6dfe8ebee484dd0102495684b8e` | `a26bd089e3f144af52ab7ecc6f87a49ad43292cfe03ca262053d6eaa1101eaa6` |
| PR #8 `e56b3410` | `fd9ecdfaaa0866f8db77202150a3f53374545e17de5f12c9e37ba7b0ffc98248` | `4bf3ef851b60c7a56c37fd53a2fe9ec222a7779da385bc0089e90064ed6fb445` |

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

## Results

| Check | Base `53be64f2` DEB | PR #8 `e56b3410` DEB |
|---|---|---|
| `visudo -c` across `/etc/sudoers.d/*` | All parsed OK | All parsed OK |
| Default `user-sysmaint-split` (`/usr/bin/sudo` `4750 root:sysmaint`) | `rc=126` (`Permission denied` before sudoers) | `rc=126` (`Permission denied` before sudoers) |
| `sudo -l -U user` & mode-`4755` `sudo -n` for `dmesg`, `apparmor-info`, `journalctl` (x2), `anondate` | All 5 listed as `NOPASSWD` and allowed (`rc=0`) | All 5 absent and refused (`sudo: a password is required`, `rc=1`) |
| Preserved rules (`onion-time-pre-script`, `fuser`, `systemctl status whonix-firewall`) | Allowed (`rc=0`) | Allowed (`rc=0`) |
| `systemcheck --cli` as `user` via `privleap` (Workstation & Gateway) | Runs via `privleap` | Runs via `privleap` (`leaprun system-ready-check`, `read-systemctl-logs-failed-units-pretty`, Tor & UpdatesProxy checks execute without sudo prompts) |

## What was not covered

- In the `systemcheck --cli` regression run, `helper-scripts` `3:55.8-1` was installed with `dpkg --force-depends` (`uuid-runtime` not installed in the offline clone), so `systemcheck`'s `apt-get dist-upgrade --simulate` sub-check reported the expected `uuid-runtime` dependency notice (`rc=1`); every `privleap`-backed `systemcheck` sub-check executed without touching `sudo`.

## Files

- [`logs/before-base.log`](logs/before-base.log): `visudo -c`, `sudo -l -U user`, and `sudo -n` results on base `53be64f2` DEB.
- [`logs/after-head.log`](logs/after-head.log): `visudo -c`, `sudo -l -U user`, and `sudo -n` results on PR #8 `e56b3410` DEB.
- [`logs/regression-systemcheck-cli.log`](logs/regression-systemcheck-cli.log): `systemcheck --cli` runs as `user` on Whonix-Workstation and Whonix-Gateway.
- [`logs/unit-ci.log`](logs/unit-ci.log): `visudo -c` and unified diff between base and PR #8 `/etc/sudoers.d/systemcheck`.
