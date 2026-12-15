# OpenBSD 8.0 template for Qubes OS 4.3 (tester drop 1): audit record

What was checked: the community release
[openbsd-drop1](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1) of
`Nio692001/qubes-bsd-guests`, under the Qubes OS threat model, on 14 December 2026. It is a test release for
people who signed up to try it; it is not part of Qubes OS.

In one paragraph: the release is authentic and does nothing unexpected in dom0, and the ported agent keeps the
Linux agent's checks where another qube can reach it. The template's contents and defaults are the weak part: the
base system has no OpenBSD patch installed although the release says "errata up to 035", dom0 is never told that
updates are pending, and every qube accepts SSH connections from its net qube.

No exploit was written or run. Where a row says "security", it names missing OpenBSD patches, not a new
vulnerability.

## Results

| # | What | Where it matters | Result | How it was checked |
|---|---|---|---|---|
| 1 | No OpenBSD base patch is installed; nine userland errata are missing (seven marked security by OpenBSD) | network or net qube into the OpenBSD qube | confirmed; the template's update service installs them | image read without booting; live before and after the update |
| 2 | The update check never starts with dom0's default settings | dom0 never shows pending updates | confirmed beside a Linux qube | live; source |
| 3 | `sshd` on all addresses, pf passes inbound traffic | net qube into the OpenBSD qube | reachable; no login possible as shipped | image; live; a two-setting change tried on the running qube |
| 4 | Repository file is `enabled=1`: its key is good for every template name | which templates dom0 accepts | how `qvm-template` works; shown with a dummy package | dom0 code; live listing and download, nothing installed |
| 5 | Install on a slow host leaves the template without `qrexec`; `qvm-copy` as user needs a service the guide omits | tester experience | confirmed in the lab | live |
| 6 | Net qube code is in the template and advertised to dom0, the documents say it is not in the drop | documents against image | confirmed; in a short test the role enforced a firewall rule and failed closed | image; live |
| 7 | `qvhci(4)`: a USB reply can meet the transfer's own timeout | USB qube into the kernel, opt-in | read in the source only | source |
| 8 | Small source/image differences and leftovers; three static GUI helpers | hygiene | confirmed | image |

What held, with the reason for each row, is in [covered-clean.md](covered-clean.md). The notes for rows 1 to 8 are
in [notes/](notes/).

## Environment

- Package `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, sha256
  `5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2`; source commit
  `2394eb61fc8ed344264e222c86eb3087f40e5c7c`.
- Static work: Ubuntu host, GnuPG 2.4.4, RPM 4.18.2, sleuthkit 4.12.1 (the image was read with `mmls`, `fls` and
  `tsk_recover` as an unprivileged user; it was not mounted).
- Live work: nested Qubes OS 4.3.2 lab (KVM, KSM on at L0, so timing and memory figures are not representative):
  dom0 `qubes-core-admin-client-4.3.36`, `qubes-core-dom0-4.3.53`, `qubes-core-dom0-linux-4.3.26`,
  `xen-hypervisor-4.19.6-7`, kernel `6.18.64-1.qubes.fc41`. dom0 uses the current repository and its own update
  check on the day showed nothing pending (last update 9 December). The security-testing repository was not
  enabled in this lab, so it is not known whether newer dom0 packages exist there.
- The lab is shared and its host was busy. An OpenBSD qube took 166 to 263 s to start (six starts). Two OpenBSD
  starts and one start of a Linux helper qube that overlapped with other heavy work timed out and were repeated,
  with a longer start-up time than the guide's 240 s. The aborted attempts are not in the logs below.
- The project's repository file and key were in dom0 only for the install and were removed again; every test
  qube and the template were removed at the end (`logs/19-live-cleanup.log`).
- Qube names in the logs are neutral ones (`obsd-test`, `linux-test`, `test-net`); lines about other users' qubes
  were taken out of the dom0 logs.

## Logs

| File | What it holds |
|---|---|
| `logs/01-release-verify.log` | key fingerprint, `SHA256SUMS`, repository metadata and package signatures; package header, scriptlets, file list |
| `logs/02-image-inspect.log` | partitions, accounts, services, rules, qrexec services, setuid files, patch state, kernels, image against source |
| `logs/03-openbsd-errata80.txt` | OpenBSD's errata list for 8.0 and the patch files on the mirror, as fetched |
| `logs/04-openbsd-erratum-015-patch.txt` | OpenBSD's signed patch for erratum 015 (libc resolver), as published |
| `logs/05-package-site-files.txt` | every file the project's package site serves (its `gh-pages` branch), with hashes |
| `logs/10-live-install.log` | guide steps 1 and 2 in dom0, state before and after, what changed in dom0 |
| `logs/11-live-guide-as-written.log` | the guide's next commands after the first start timed out, and the manual fix |
| `logs/12-live-template.log` | checks inside the template; `syspatch -l`, `syspatch -c`; the updates proxy; features dom0 granted |
| `logs/13-live-appvm.log` | an app qube made as in guide step 3: services, sockets, rules; probes from the net qube |
| `logs/14-live-filecopy.log` | file copy from a Linux qube: receiver process state, refusals, a normal copy |
| `logs/15-live-inbound-fix.log` | the probes before and after the two-setting change, beside a Linux qube |
| `logs/16-live-update.log` | the template's update run and the patch state after it |
| `logs/17-live-repo-scope.log` | the dummy-package test of what an enabled extra repository can offer |
| `logs/18-live-services-on.log` | the update check and the user calls with their services switched on |
| `logs/19-live-cleanup.log` | removal of every qube and file the audit added |
| `logs/20-live-netqube-smoke.log` | an OpenBSD qube as net qube for a Linux client: default rules, one allow rule, firewall agent killed, uplink re-attached |
| `logs/21-live-ntpd-check.log` | an app qube booted from the shipped `rc.conf.local`: `ntpd` starts, is stopped before the network is up, no packet leaves. The `pgrep` line in it matches the `rcctl disable ntpd` command, not the daemon; the daemon's own log lines show its exit. |

## Scripts

`scripts/verify-release.sh` and `scripts/inspect-image.sh` rerun the static checks from the release assets.
The `live-*.sh` scripts are the dom0 scripts behind the live logs, and `craft.py` is the sender used for the three
refusal cases (a parent-directory name, an absolute name, a write through a received link) and for the paused
transfer. `guest-check.sh` is the list of commands run inside the OpenBSD qubes.

## Not covered

Clipboard, audio and USB attach were not exercised live, and the net qube role only in the short test above (one
client, IPv4, one rule). The kernel series was read in part (qvhci, the xnf and xbf close handshakes, grant
release); xnb, xendev, xencons, xenballoon and the PVH boot patches were not read line by line. No binary was
rebuilt from source.
