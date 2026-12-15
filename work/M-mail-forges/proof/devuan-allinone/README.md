# End-to-end test of the mailed Devuan template series (allinone R4.3-0.0.7)

Post-hoc test of the two patches mailed to the Devuan template author on 12 Dec 2026 (cover letter `<179706232691.2821643.16917241167608985966@proton.me>`). Both patches were built the way the project ships them and the resulting templates were run on a bare-metal Qubes OS 4.3.2 machine. This test changes two statements in the mail and finds one bug in patch 1/2. All three are listed below.

## Summary

| What the mail said | What the end-to-end test shows |
|---|---|
| A sys-firewall on the template keeps forwarding once qubes-firewall stops. Shipped packages leaked 5 of 5, patch 2/2 leaked 0 of 5. | The two numbers came from different ways of stopping the daemon. A clean stop (`rc-service qubes-firewall stop`) leaks 5 of 5 with **and** without the patch, and SIGKILL leaks 0 of 5 with and without it. The patch changes one case: when qubes-network (re)starts while qubes-firewall isn't running, shipped packages forward everything (5 of 5 blocked packets out) and the patched ones refuse to enable forwarding (0 of 5). |
| Patch 1/2 uses `https://deb.devuan.org/merged` for the bootstrap, as the first mirror, and for `-security`/`-updates`. | `deb.devuan.org` is a DNS round robin of volunteer mirrors and none of them has a certificate for that name over HTTPS (all 18 addresses checked). The template build still finished only because `distribution.sh` falls back to the next mirror. The in-place script `07` linked from the mail writes `https://deb.devuan.org` into `sources.list`, so `apt-get update` fails afterwards (exit 100, certificate verify failed). Fixed in patch 1/2 v2 and script `07` v2, both tested below. |
| Locked passwords, `/rw` `nodev`, `/rw/home` `nosuid,nodev`, `-security`/`-updates` | Confirmed on the built template and in a booted AppVM. |

## What was run

| Step | Where | Details |
|---|---|---|
| Rebuild the Qubes agent `.deb`s from the R4.3-0.0.7 source tarballs | `devuan/devuan:excalibur` container on the AWS lab host | `devuan-build-debs.sh`: overlay `devuan-qports/<pkg>/debian` onto the tarball (as in `upstream/deb-srctar/builddeb.md`), `dpkg-buildpackage -b`. "stock" = release overlay, "patched" = overlay with patch 2/2. |
| Build `devuan6-minimal` template RPMs | privileged `devuan:excalibur` container (`Containerfile.devuan-tb`) | `builder-devuan/01README.md` "fast build": `/home/user/localdeb` + `qubes-builder` from the release, `sudo make linux-template-builder`. Three builds: stock builder + stock packages, sent patch 1/2 + patch 2/2, patch 1/2 v2 + patch 2/2. Both localdeb sets also contain `qubes-core-agent-networking 4.3.46` built from the same tree, so the template can act as sys-firewall. |
| Install and test | bare-metal Qubes OS 4.3.2: `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41` | `devuan-e2e.sh`: `qvm-template install --nogpgcheck` (as the project's docs say), template checks, `apt-get update` through `qubes.UpdatesProxy`, then a three-qube chain: `e2e-m-dnet` (Fedora, `provides_network`, UDP responder on 198.51.100.99:8888/9999) <- `e2e-m-dfw` (Devuan AppVM, `provides_network`) <- `e2e-m-dcli` (Fedora AppVM, rules: accept UDP 8888 to 198.51.100.99, then drop). Each scenario sends 5 packets to the blocked port and 3 to the allowed port and counts replies at the client and hits at the responder. |

KSM: off in the test dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen guests don't use KSM). The AWS build host has KSM on; it only ran builds, nothing timing- or memory-sensitive.

The lab has no uplink qube. Template updates went through the normal `qubes.UpdatesProxy` path to a temporary allow-listed forward proxy in dom0 (`dom0-updates-proxy.py`, removed afterwards).

## Template RPMs

| Build | builder-devuan | packages | RPM SHA-256 |
|---|---|---|---|
| stock | release `R4.3-0.0.7` | release overlay | `c716f87fa470a0ace070bec58ea4e1505221a245946c9cf3ff1b94f5415445a8` |
| sent series | + patch 1/2 (as mailed) | + patch 2/2 | `ea44690b9851c7e1ae1cb907c3ff2750c63a2d9d663db3303721c7a18238de68` |
| v2 | + patch 1/2 v2 | + patch 2/2 | `4f753e47ef22881783423d310d2b6877d58004dfdf114bca2e1eb883d72caa89` |

Release tarball: `allinone.tar.xz` R4.3-0.0.7, SHA-256 `c9ca23c388606fa9156984c122f2e09485c0a409619d277c5d7722f0ae76bfc0` (still the latest release on 12 Dec 2026).

## Results

Blocked = UDP to port 9999 (client rule: drop). Allowed = UDP to port 8888 (client rule: accept). Counts are packets that reached the upstream responder.

| Scenario | stock: blocked / allowed | sent series: blocked / allowed | v2: blocked / allowed |
|---|---|---|---|
| S0 qubes-firewall running | 0/5, 3/3 | 0/5, 3/3 | 0/5, 3/3 |
| S1 qubes-firewall killed (SIGKILL) | 0/5, 3/3 | 0/5, 3/3 | 0/5, 3/3 |
| S2 qubes-firewall stopped cleanly | **5/5**, 3/3 | **5/5**, 3/3 | **5/5**, 3/3 |
| S3 qubes-firewall stopped, then qubes-network restarted | **5/5**, 3/3 (`ip_forward=1`) | 0/5, 0/3 (`Refusing to enable ip_forward: qubes-firewall table is missing`, `ip_forward=0`) | 0/5, 0/3 (same) |
| S4 after restarting the qubes | 0/3, 3/3 | 0/3, 3/3 | 0/3, 3/3 |

| Check | stock | sent series | v2 |
|---|---|---|---|
| `passwd -S root` / `user` (template and AppVM) | `P` / `P` | `L` / `L` | `L` / `L` |
| `/rw` in a running AppVM | `rw,relatime,discard` | `rw,nodev,relatime,discard` | `rw,nodev,relatime,discard` |
| `/home` in a running AppVM | `rw,nosuid,nodev,relatime,discard` | same | same |
| apt suites | `excalibur`, `excalibur-security` | + `excalibur-updates` | + `excalibur-updates` |
| `apt-get update` in the template via `qubes.UpdatesProxy` | exit 0 | exit 100 on the first try right after boot: `Unable to connect to 127.0.0.1:8082` (see below) | exit 0 twice (forwarder showed `stopped` in `rc-status` a moment earlier) |
| debootstrap mirror during the build | dotsrc, no error | `E: Failed getting release file https://deb.devuan.org/merged/dists/excalibur/Release`, then fell back to dotsrc | dotsrc, no error |
| qrexec command, file copy from the Devuan AppVM to another qube | works | works | works |
| script `07` as published, then `apt-get update` | exit 100, `certificate verify failed` for `https://deb.devuan.org/merged` | not run | exit 100, same error |
| script `07` v2 (mirror `https://mirrors.dotsrc.org/devuan/merged`), then `apt-get update` | exit 0 | not run | exit 0 |

The `/home` flags were already present on the stock template. The upstream Qubes mount scripts add them, so the fstab change only matters if those scripts aren't used. On `/rw` the stock template really lacks `nodev`.

Updates-proxy timing: with patch 2/2 the forwarder needs `qubes-sysinit` and `qubes-qrexec-agent`, so it starts a few seconds after qrexec accepts commands. A command sent right after boot can hit port 8082 before the forwarder listens. The sent-series run saw this once. The v2 run (same packages) saw the forwarder still `stopped` in `rc-status` and then working one command later. This is a race at boot, not a broken path. It is listed as untested in the sense that no fix for it was tested.

## Not tested

USB passthrough in a Devuan sys-usb, the GUI (no screenshots: nothing in these patches changes what is shown on screen), and the boot-order race between qubes-firewall and qubes-network in its natural form (S3 forces it by restarting qubes-network).

## Files

- `raw/devuan-stock.log`, `raw/devuan-patched.log` (sent series), `raw/devuan-patched-v2.log`: verbatim dom0 logs. `raw/devuan-patched-v2.attempt1-qubesd-restarted.log`: first v2 attempt, cut short when another test restarted `qubesd` (kept for completeness, not used).
- `raw/common-up.log`, `raw/proxy.log`: lab setup and the hosts the temporary proxy allowed.
- `build/`: package and template build logs (`tb-*.log`, `debs-*/`), `SHA256SUMS` of every rebuilt `.deb`.
- `../scripts/`: every script used (builds on AWS, tests in dom0).
- `patches/`: patch 1/2 v2 and script `07` v2.
