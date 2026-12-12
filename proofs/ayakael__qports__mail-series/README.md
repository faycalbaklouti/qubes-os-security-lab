# End-to-end test of the mailed Alpine qports / qubes-builder-alpine series

Post-hoc test of the five patches mailed to the Alpine template maintainer on 12 Dec 2026 (cover letter `<179706235706.2821853.11098308739323581918@proton.me>`). The packages and the template were built the way the project builds them, then run on a bare-metal Qubes OS 4.3.2 machine.

## Summary

| Patch | Mailed claim | End-to-end result |
|---|---|---|
| qports 1/4 git-remote-qubes | A client allowed only `ruddo.Git+<repoA>` can read another repository | **Confirmed.** Before: the allowed call returns repoB's refs (`refs/heads/secret-in-repoB`). After: repoA only. Normal `git clone qubes://...` of the allowed repo works only after the fix. |
| qports 2/4 qubes-vm-core firewall/DNAT/proxy | Makes the OpenRC firewall services work | **Does not work; withdrawn.** (1) Fails `abuild verify` on Alpine 3.25 (abuild 3.18) because the new checksum line is out of `source=` order. (2) With that fixed, `qubes-iptables` still fails: the upstream helper checks `/sbin/nft`, Alpine has `/usr/sbin/nft`. (3) With that worked around by hand, `qubes-core-netvm` fails: `/usr/lib/qubes/init/network-proxy-setup does not exist`. No forwarding before or after (as the project README says, the role is unsupported). |
| qports 3/4 qubes-input-proxy | BusyBox `sed` turns the RPC into `qubes.Inputumouse`; device argument dropped | **Reason wrong, fix right.** The template ships GNU sed, so the RPC name was already `qubes.InputMouse`. Confirmed: before, no device argument and a keyboard+mouse device is only offered as `qubes.InputMouse`; after, `qubes.InputMouse+3-1234-5678-1`, and the combo device tries `qubes.InputKeyboard+...` then falls back to `qubes.InputMouse+...`. v2 has a corrected commit message. |
| qports 4/4 CI HTTPS mirror | URL scheme only | Not run (Forgejo CI). |
| qubes-builder-alpine | HTTPS bootstrap, vendored keys, no `--allow-untrusted`, mount flags | **Confirmed.** Template built with `apk.static -X https://dl-cdn.alpinelinux.org/... -U` (no `--allow-untrusted` anywhere in the build log), booted, `/rw`, `/home`, `/usr/local`, `/dev/shm` mounted `nosuid,nodev` (before: `rw,relatime,discard`, no flags). |

## What was run

| Step | Where | Details |
|---|---|---|
| Rebuild `git-remote-qubes`, `qubes-vm-core`, `qubes-input-proxy` from qports `r4.3` (`8503a4a8`) plus the series | `alpine:3.25` container, abuild 3.18 | `alpine-build-apks.sh`; a throwaway lab key signs them. A lab mirror = ayakael's published `v3.25/qubes-r4.3` packages with only these three replaced, re-indexed and signed with the lab key. |
| Build the "after" template | privileged `alpine:3.25` container, steps from `qubes-builder-alpine/.forgejo/workflows/release-build.yaml` | `alpine-build-template.sh`: `qubes-builder` + `qubes-linux-template-builder` from GitHub (`571f0cd1`, `44e9d8f9`), the fuse patch from `.forgejo/patches`, `QUBES_REL=r4.3`, `DISTS_VM := alpine325`, `QUBESALPINE_MIRROR` = lab mirror. RPM SHA-256 `9e6ae0b58d8544f3e7f160a35fec48d96afc7deb74499909637981dc8ff590c1`. |
| "Before" template | ayakael's published RPM | `qubes-template-alpine325-4.3.0-202612042030.noarch.rpm`, SHA-256 `165e8d0783c60635939798cc76ba58e61a5fe0671ba34d7be6469368b22e55e8` (matches the forge's package metadata), packages from `https://ayakael.net/api/packages/forge/alpine/v3.25/qubes-r4.3`. |
| Install and test | bare-metal Qubes OS 4.3.2: `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41` | `alpine-e2e.sh`: `qvm-template install --nogpgcheck`, `apk update` through `qubes.UpdatesProxy`, install `git`, `git-remote-qubes`, `qubes-input-proxy`, `qubes-vm-networking` (patched ones from the rebuilt `.apk`s), then the tests below. |

KSM: off in the test dom0. The AWS build host has KSM on (builds only).

## Results

### git-remote-qubes (1/4)

Server qube `e2e-m-agit` has `/home/user/git/repoA` (branch `only-in-repoA`) and `/home/user/git/repoB` (branch `secret-in-repoB`). dom0 policy:

```
ruddo.Git +-home-user-git-repoA e2e-m-acli e2e-m-agit allow
ruddo.Git * e2e-m-acli @anyvm deny
```

| Test | before | after |
|---|---|---|
| T1 `git clone qubes://e2e-m-agit/home/user/git/repoA` | exit 128, `Request refused` (client sends no argument) | exit 0, branches `main`, `only-in-repoA` |
| T2 `git clone .../repoB` | exit 128, `Request refused` | exit 128, `Request refused` |
| T3 call `ruddo.Git+-home-user-git-repoA`, ask for repoB on stdin (`git_attack.py`) | `RESULT branches=refs/heads/main,refs/heads/secret-in-repoB` | `RESULT branches=refs/heads/main,refs/heads/only-in-repoA` |
| T4 call `ruddo.Git+-home-user-git-repoB` | refused by policy | refused by policy |

### Input proxy (3/4)

Virtual devices created with `/dev/uinput` in `e2e-m-ain` (`uinput_dev.py`: a mouse, then a keyboard+mouse device). dom0 policy denies all input services for this qube; the requested service name is what's being tested. dom0 qrexec log:

| | before | after |
|---|---|---|
| mouse | `qubes.InputMouse` | `qubes.InputMouse+3-1234-5678-1` |
| keyboard+mouse | `qubes.InputMouse` | `qubes.InputKeyboard+3-1234-5678-1`, then `qubes.InputMouse+3-1234-5678-1` |

Both templates have GNU sed 4.10 as `/bin/sed`.

### Firewall role (2/4)

Same three-qube chain as the Devuan test: Fedora upstream qube with a UDP responder, Alpine qube with `provides_network=True`, Fedora client (accept UDP 8888, drop the rest).

| | before | after |
|---|---|---|
| services as installed | `qubes-firewall` stopped, no `table ip qubes`, `ip_forward=0`, 0/3 allowed packets | same |
| `rc-service qubes-iptables start` | `iptables: /sbin/iptables does not exist.` | `nft: /sbin/nft does not exist.` |
| after `ln -s /usr/sbin/nft /sbin/nft` (by hand) | | `qubes-iptables` and `qubes-firewall` start; `qubes-core-netvm`: `/usr/lib/qubes/init/network-proxy-setup does not exist`; `ip_forward=0` |
| `abuild verify` of qubes-vm-core on Alpine 3.25 | | `setupip-do-not-use-systemctl.patch: FAILED` (checksum order); rerun on qports `main` + 2/4: `raw/abuild-verify-2of4-main.log` |

### Normal use

`apk update` through `qubes.UpdatesProxy`: exit 0 on both templates. Templates boot, qrexec works, packages install.

## Not tested

A real USB keyboard or mouse in an Alpine sys-usb, the Forgejo CI change (4/4), and a network attacker against the stock builder (the stock behaviour, `http://` plus `--allow-untrusted`, is from the source and was not demonstrated live).

## Lab problems during the run

The test dom0 is shared. Other tests restarted `qubesd` several times, and once a `qubesd` restart left the LVM thin pool suspended (fixed with `dmsetup resume`; see `raw/INCIDENT-thinpool-suspended.txt`). Runs cut short by this are kept as `raw/*attempt*.log` and are not used for the results above. The results come from `raw/alpine-stock.log` (full stock run, including the firewall part), `raw/alpine-stock-git-input.log` (stock git, input and mounts), `raw/alpine-patched-git-input.log` (git and input), `raw/alpine-patched.attempt8-git-qube-not-created.log` (firewall part of the patched run; its git part failed when qubesd restarted), and `raw/alpine-fwdebug.log`, `raw/alpine-fwdebug2-probe.log`.

## Files

- `raw/`: verbatim dom0 logs.
- `build/`: abuild logs, template build log (`atb-patched.log`), `apks-patched.SHA256SUMS`, the lab signing key (public part).
- `scripts/`: build and test scripts.
- `patches/`: 3/4 v2 for `main` and `r4.3`.
