# Devuan template (allinone R4.3-0.0.7): end-to-end test of the two mailed patches

After the two patches went to the Devuan template author on 12 Dec 2026, both were built as the project ships them and tested on bare-metal Qubes OS 4.3.2. The test corrects two claims in the mail and finds a bug in patch 1/2:

1. The mail said a sys-firewall on the template keeps forwarding once qubes-firewall stops, and that shipped packages leaked 5 of 5 packets and patch 2/2 leaked 0 of 5. The two runs stopped the daemon differently. A clean stop (`rc-service qubes-firewall stop`) leaks 5 of 5 with **and** without the patch, and SIGKILL leaks 0 of 5 with and without it. The patch changes one case: when qubes-network (re)starts while qubes-firewall isn't running, shipped packages forward everything (5 of 5 blocked packets out) and the patched ones refuse to enable forwarding (0 of 5).
2. The mail said patch 1/2 uses `https://deb.devuan.org/merged` for the bootstrap, as the first mirror, and for `-security`/`-updates`. But `deb.devuan.org` is a DNS round robin of volunteer mirrors, and none of them has a certificate for that name over HTTPS (all 18 addresses checked). The build finished only because `distribution.sh` falls back to the next mirror. The in-place script `07` linked from the mail writes `https://deb.devuan.org` into `sources.list`, so `apt-get update` fails afterwards (exit 100, certificate verify failed). Patch 1/2 v2 and script `07` v2 fixed this in the tests below.
3. Locked passwords, `/rw` `nodev`, `/rw/home` `nosuid,nodev`, `-security`/`-updates`: confirmed on the built template and in a booted AppVM.

The mail's cover letter is `<179706232691.2821643.16917241167608985966@proton.me>`. A correction with points 1 and 2 went to the same thread on 12 Dec at 12:14 UTC (`<179707757559.3247860.1183095056139485143@proton.me>`). The tracker's patch 1/2 and script `07` are now the v2 versions tested here ([Devuan template audit](../../docs/community-devuan-template-audit.md)).

## Results

Blocked = UDP to port 9999 (client rule: drop). Allowed = UDP to port 8888 (client rule: accept). Each cell counts packets reaching the upstream responder, blocked first, then allowed.

| Scenario | stock | sent series | v2 |
|---|---|---|---|
| S0, qubes-firewall running | 0/5, 3/3 | 0/5, 3/3 | 0/5, 3/3 |
| S1, qubes-firewall killed (SIGKILL) | 0/5, 3/3 | 0/5, 3/3 | 0/5, 3/3 |
| S2, qubes-firewall stopped cleanly | **5/5**, 3/3 | **5/5**, 3/3 | **5/5**, 3/3 |
| S3, qubes-firewall stopped, then qubes-network restarted | **5/5**, 3/3 | 0/5, 0/3 | 0/5, 0/3 |
| S4, after restarting the qubes | 0/3, 3/3 | 0/3, 3/3 | 0/3, 3/3 |

In S3, stock had `ip_forward=1`. Both patched builds logged `Refusing to enable ip_forward: qubes-firewall table is missing` and had `ip_forward=0`.

| Check | stock | sent series | v2 |
|---|---|---|---|
| passwords locked | no | yes | yes |
| `/rw` has `nodev` | no | yes | yes |
| `/home` flags | set | set | set |
| `-updates` suite | no | yes | yes |
| `apt-get update`, proxy | exit 0 | exit 100 once (note 1) | exit 0 (note 1) |
| build mirror | dotsrc | error, then dotsrc (note 2) | dotsrc |
| qrexec, file copy | works | works | works |
| script `07`, then update | exit 100 (note 3) | not run | exit 100 (note 3) |
| script `07` v2, then update | exit 0 | not run | exit 0 |

Values from the logs:

- `passwd -S root` / `user` (template and AppVM): stock `P` / `P`, sent series and v2 `L` / `L`.
- `/rw` in a running AppVM: stock `rw,relatime,discard`, sent series and v2 `rw,nodev,relatime,discard`.
- `/home` in a running AppVM: `rw,nosuid,nodev,relatime,discard` on all three.
- apt suites: stock `excalibur`, `excalibur-security`; the sent series and v2 add `excalibur-updates`.
- debootstrap mirror during the build: stock and v2 used dotsrc with no error.
- qrexec command, file copy from the Devuan AppVM to another qube: works on all three.

Notes:

1. `apt-get update` ran in the template via `qubes.UpdatesProxy`. The sent-series run got exit 100 on the first try right after boot: `Unable to connect to 127.0.0.1:8082` (see the updates-proxy timing below). The v2 run exited 0 twice, and its forwarder showed `stopped` in `rc-status` a moment before.
2. `E: Failed getting release file https://deb.devuan.org/merged/dists/excalibur/Release`, then the build fell back to dotsrc.
3. Script `07` as published, then `apt-get update`: exit 100, `certificate verify failed` for `https://deb.devuan.org/merged`, the same error on stock and v2. Script `07` v2 uses the mirror `https://mirrors.dotsrc.org/devuan/merged` instead.

Upstream Qubes mount scripts already set the `/home` flags on stock, so the fstab change matters only without those scripts. On `/rw`, the stock template lacks `nodev`.

Updates-proxy timing: with patch 2/2 the forwarder needs `qubes-sysinit` and `qubes-qrexec-agent`, so it starts a few seconds after qrexec accepts commands. A command sent right after boot can hit port 8082 before the forwarder listens. The v2 run (same packages) saw the forwarder still `stopped` in `rc-status` and then working one command later. This is a race at boot, not a broken path. No fix for this race was tested.

## What was run

1. Rebuild the Qubes agent `.deb`s from the R4.3-0.0.7 source tarballs, in a `devuan/devuan:excalibur` container on a cloud build host. `devuan-build-debs.sh` overlays `devuan-qports/<pkg>/debian` onto the tarball (as in `upstream/deb-srctar/builddeb.md`) and runs `dpkg-buildpackage -b`. "stock" = release overlay, "patched" = overlay with patch 2/2.
2. Build `devuan6-minimal` template RPMs in a privileged `devuan:excalibur` container (`Containerfile.devuan-tb`), with the `builder-devuan/01README.md` "fast build": `/home/user/localdeb` + `qubes-builder` from the release, then `sudo make linux-template-builder`. Both localdeb sets also contain `qubes-core-agent-networking 4.3.46` built from the same tree, so the template can act as sys-firewall.
3. Install and test on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`) with `devuan-e2e.sh`: `qvm-template install --nogpgcheck` (as the project's docs say), template checks, `apt-get update` through `qubes.UpdatesProxy`, then a three-qube chain. Scenarios S0 to S3 send 5 packets to the blocked port and 3 to the allowed port, and S4 sends 3 to each. The script counts replies at the client and hits at the responder.

The chain has an upstream qube (Fedora, `provides_network`, UDP responder on 198.51.100.99:8888/9999), a Devuan firewall qube behind it (AppVM, `provides_network`) and a client qube behind that (Fedora AppVM, rules: accept UDP 8888 to 198.51.100.99, then drop). In the logs their names end in `-dnet`, `-dfw` and `-dcli`.

KSM was off in the test dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen guests don't use KSM). It was on in the build host, which only ran builds, nothing timing- or memory-sensitive.

The lab has no uplink qube. Template updates went through the normal `qubes.UpdatesProxy` path to a temporary allow-listed forward proxy in dom0 (`dom0-updates-proxy.py`, removed afterwards).

## Template RPMs

| Build | builder-devuan | packages |
|---|---|---|
| stock | release `R4.3-0.0.7` | release overlay |
| sent series | + patch 1/2 (as mailed) | + patch 2/2 |
| v2 | + patch 1/2 v2 | + patch 2/2 |

RPM SHA-256:

- stock: `c716f87fa470a0ace070bec58ea4e1505221a245946c9cf3ff1b94f5415445a8`
- sent series: `ea44690b9851c7e1ae1cb907c3ff2750c63a2d9d663db3303721c7a18238de68`
- v2: `4f753e47ef22881783423d310d2b6877d58004dfdf114bca2e1eb883d72caa89`

Release tarball: `allinone.tar.xz` R4.3-0.0.7, SHA-256 `c9ca23c388606fa9156984c122f2e09485c0a409619d277c5d7722f0ae76bfc0` (still the latest release on 12 Dec 2026).

## Not tested

USB passthrough in a Devuan sys-usb, the GUI (no screenshots: nothing in these patches changes what is shown on screen), and the boot-order race between qubes-firewall and qubes-network in its natural form (S3 forces it by restarting qubes-network).

## Files

- `raw/devuan-stock.log`, `raw/devuan-patched.log` (sent series), `raw/devuan-patched-v2.log`: verbatim dom0 logs. `raw/devuan-patched-v2.attempt1-qubesd-restarted.log`: first v2 attempt, cut short when another test restarted `qubesd` (kept for completeness, not used).
- `raw/common-up.log`, `raw/proxy.log`: lab setup and the hosts the temporary proxy allowed.
- `build/`: package and template build logs (`tb-*.log`, `debs-*/`), `SHA256SUMS` of every rebuilt `.deb`.
- `scripts/`: every script used (builds on the build host, tests in dom0).
- `patches/`: patch 1/2 v2 and script `07` v2.

Models used: finding, patches, builds and tests by models the run records don't name, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
