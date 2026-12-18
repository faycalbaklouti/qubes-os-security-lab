# Alpine qports and qubes-builder-alpine patches mailed to the maintainer: end-to-end test

Five patches went to the maintainer of the Alpine template on 12 Dec 2026. Their cover letter is `<179706235706.2821853.11098308739323581918@proton.me>`. After mailing, the packages and template were built with the project's own tools and tested on bare-metal Qubes OS 4.3.2. Two fixes work as mailed and one works for another reason than the mail gave. One doesn't work and was withdrawn, and one was not run.

A follow-up mail in the same thread reported these results on 12 Dec 2026 and attached 3/4 v2 (`<179707759743.3248091.18259957295434899743@proton.me>`).

## Summary

| Patch | Result |
|---|---|
| qports 1/4, `git-remote-qubes` | confirmed |
| qports 2/4, `qubes-vm-core` firewall, DNAT and proxy | does not work, withdrawn |
| qports 3/4, `qubes-input-proxy` | the fix is right, the reason given was wrong; v2 has a corrected commit message |
| qports 4/4, HTTPS mirror for CI | not run (Forgejo CI) |
| qubes-builder-alpine | confirmed |

## qports 1/4: `git-remote-qubes`

The mail said that a client allowed only `ruddo.Git+<repoA>` can read another repository. Confirmed. Before the fix, the allowed call returns the refs of repoB (`refs/heads/secret-in-repoB`). After the fix it returns repoA only. A normal `git clone qubes://...` of the allowed repository works only after the fix.

The server qube has two repositories: `/home/user/git/repoA` with the branch `only-in-repoA`, and `/home/user/git/repoB` with the branch `secret-in-repoB`. The dom0 policy allows the client qube only repoA:

```text
ruddo.Git +-home-user-git-repoA e2e-m-acli e2e-m-agit allow
ruddo.Git * e2e-m-acli @anyvm deny
```

| Test | before | after |
|---|---|---|
| T1 `git clone qubes://e2e-m-agit/home/user/git/repoA` | exit 128, `Request refused` (client sends no argument) | exit 0, branches `main`, `only-in-repoA` |
| T2 `git clone .../repoB` | exit 128, `Request refused` | exit 128, `Request refused` |
| T3 call `ruddo.Git+-home-user-git-repoA`, ask for repoB on stdin (`git_attack.py`) | the refs of repoB | the refs of repoA |
| T4 call `ruddo.Git+-home-user-git-repoB` | refused by policy | refused by policy |

T3 printed, before and then after the fix:

```text
RESULT branches=refs/heads/main,refs/heads/secret-in-repoB
RESULT branches=refs/heads/main,refs/heads/only-in-repoA
```

## qports 2/4: firewall, DNAT and proxy

The patch was withdrawn because the OpenRC firewall services still failed:

1. It fails `abuild verify` on Alpine 3.25 (abuild 3.18), because the new checksum line is out of `source=` order.
2. With that fixed, `qubes-iptables` still fails. The upstream helper checks `/sbin/nft`, and Alpine has `/usr/sbin/nft`.
3. With that worked around by hand, `qubes-core-netvm` fails: `/usr/lib/qubes/init/network-proxy-setup does not exist`.

Nothing was forwarded before or after. As the project README says, the role is unsupported.

The test chained three qubes, as in the [Devuan test](../../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt). A Fedora upstream qube ran a UDP responder, the Alpine qube had `provides_network=True`, and the firewall of a Fedora client accepted UDP 8888 and dropped the rest.

| | before | after |
|---|---|---|
| services as installed | `qubes-firewall` stopped, no `table ip qubes`, `ip_forward=0`, 0/3 allowed packets | same |
| `rc-service qubes-iptables start` | `iptables: /sbin/iptables does not exist.` | `nft: /sbin/nft does not exist.` |
| after `ln -s /usr/sbin/nft /sbin/nft` (by hand) | | `qubes-iptables` and `qubes-firewall` start; `qubes-core-netvm`: `/usr/lib/qubes/init/network-proxy-setup does not exist`; `ip_forward=0` |
| `abuild verify` of qubes-vm-core on Alpine 3.25 | | `setupip-do-not-use-systemctl.patch: FAILED` (checksum order); rerun on qports `main` + 2/4: `raw/abuild-verify-2of4-main.log` |

## qports 3/4: input proxy

The mail said that BusyBox `sed` turns the RPC name into `qubes.Inputumouse` and that the device argument is dropped.  The template ships GNU sed, so the RPC name was already `qubes.InputMouse`. Before the fix there is no device argument, and a keyboard+mouse device is only offered as `qubes.InputMouse`. After the fix the call is `qubes.InputMouse+3-1234-5678-1`, and the combined device tries `qubes.InputKeyboard+...`, then falls back to `qubes.InputMouse+...`. v2 has a corrected commit message ([`patches/`](patches/)).

Virtual devices were created with `/dev/uinput` in the input test qube (`uinput_dev.py`: a mouse, then a keyboard+mouse device). The dom0 policy denies all input services for this qube, because the test is about the service name requested. The dom0 qrexec log shows:

| | before | after |
|---|---|---|
| mouse | `qubes.InputMouse` | `qubes.InputMouse+3-1234-5678-1` |
| keyboard+mouse | `qubes.InputMouse` | `qubes.InputKeyboard+3-1234-5678-1`, then `qubes.InputMouse+3-1234-5678-1` |

Both templates have GNU sed 4.10 as `/bin/sed`.

## qports 4/4: HTTPS mirror for CI

The patch changes only the mirror URL scheme in Forgejo CI. It was not tested here.

## qubes-builder-alpine

The mail named an HTTPS bootstrap, vendored keys, no `--allow-untrusted`, and mount flags. Confirmed. The template was built with `apk.static -X https://dl-cdn.alpinelinux.org/... -U`, with no `--allow-untrusted` anywhere in the build log. It booted with `/rw`, `/home`, `/usr/local` and `/dev/shm` mounted `nosuid,nodev`. Before, they were mounted `rw,relatime,discard`, with no such flags.

## Normal use

`apk update` through `qubes.UpdatesProxy` exited 0 on both templates. Both templates boot, qrexec works, and packages install.

## How it was run

1. The three packages `git-remote-qubes`, `qubes-vm-core` and `qubes-input-proxy` were rebuilt from qports `r4.3` at `8503a4a8` plus the series. They were built in an `alpine:3.25` container with abuild 3.18, using `scripts/alpine-build-apks.sh`. A throwaway key signs them. The test mirror holds the published `v3.25/qubes-r4.3` packages of ayakael with only these three replaced, indexed again and signed with that key.
2. The "after" template, built in a privileged `alpine:3.25` container with the steps of `qubes-builder-alpine/.forgejo/workflows/release-build.yaml` (`scripts/alpine-build-template.sh`). It used `qubes-builder` and `qubes-linux-template-builder` from GitHub (`571f0cd1`, `44e9d8f9`), the fuse patch from `.forgejo/patches`, `QUBES_REL=r4.3`, `DISTS_VM := alpine325`, and `QUBESALPINE_MIRROR` pointing at the test mirror. RPM SHA-256: `9e6ae0b58d8544f3e7f160a35fec48d96afc7deb74499909637981dc8ff590c1`.
3. The "before" template is the published RPM of ayakael, `qubes-template-alpine325-4.3.0-202612042030.noarch.rpm`, SHA-256 `165e8d0783c60635939798cc76ba58e61a5fe0671ba34d7be6469368b22e55e8`, which matches the package metadata of the forge. Its packages come from `https://ayakael.net/api/packages/forge/alpine/v3.25/qubes-r4.3`.
4. The tests ran on bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and `qubes-core-qrexec-dom0-4.3.15-1.fc41`. `scripts/alpine-e2e.sh` installs each template with `qvm-template install --nogpgcheck` and runs `apk update` through `qubes.UpdatesProxy`. It then installs `git`, `git-remote-qubes`, `qubes-input-proxy` and `qubes-vm-networking`, the patched ones from the rebuilt `.apk` files, and runs the tests above.

KSM was off in the test dom0, and the build host had KSM on (builds only). Nothing here depends on timing or memory. In the logs, the test qubes have names that begin with `e2e-m-`.

## Not tested

A real USB keyboard or mouse in an Alpine sys-usb, the Forgejo CI change (4/4), and a network attacker against the stock builder. The stock behaviour, `http://` plus `--allow-untrusted`, comes from the source and was not shown live.

## Problems during the run

Other tests on the same dom0 restarted `qubesd` several times. One restart left the LVM thin pool suspended (fixed with `dmsetup resume`, see `raw/INCIDENT-thinpool-suspended.txt`). Runs cut short by this are kept as `raw/*attempt*.log`. Only the firewall results of attempt 8 are used. The firewall test finished before git failed. The results come from:

- `raw/alpine-stock.log`: the full stock run, including the firewall part.
- `raw/alpine-stock-git-input.log`: stock git, input and mounts.
- `raw/alpine-patched-git-input.log`: git and input on the patched template.
- `raw/alpine-patched.attempt8-git-qube-not-created.log`: the firewall part of the patched run. Its git part failed when qubesd restarted.
- `raw/alpine-fwdebug.log` and `raw/alpine-fwdebug2-probe.log`.

## Files

- `raw/`: verbatim dom0 logs.
- `scripts/`: build and test scripts.
- `patches/`: 3/4 v2 for `main` and `r4.3`.

The build logs (the abuild logs, `atb-patched.log` and `apks-patched.SHA256SUMS`) and the public part of the test signing key were not published with this folder.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
