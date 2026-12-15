# EXP-U54-BSD-GUESTS: "OpenBSD 8.0 template for Qubes OS 4.3: tester drop 1" under the Qubes threat model

Release https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1, source commit 2394eb61, package
`qubes-template-openbsd-8-8.0.1-1.noarch.rpm`. Checked 14 Dec 2026. Static review plus a live install on a nested
Qubes OS 4.3.2 lab (KSM on at L0).

The release is authentic and does nothing unexpected in dom0, and the ported agent keeps the Linux agent's checks
on every path another qube can reach. The weak part is what the template contains and how it is set up: no
OpenBSD base patch is installed although the release says "errata up to 035", dom0 is never told that updates are
pending, and every qube accepts SSH connections from its net qube. No exploit was written or run.

| # | Finding | Boundary | Verdict | Evidence tier | kind:priority | Action |
|---|---|---|---|---|---|---|
| 1 | Base system has no OpenBSD patch installed (`syspatch -l` empty). Nine userland errata missing, seven marked security by OpenBSD (libc DNS resolver, zlib, X libraries, X server). "Errata up to 035" holds for the Xen kernel only. | network or net qube into the OpenBSD qube | confirmed: missing, and installed by the template's own updater (0 to 35 patches); no exploit attempted | image + live, before and after | sec:mid (grounds are OpenBSD's errata, not a break shown by us; strict reading: bug:mid) | queue item `EXP-U54-BSD-GUESTS-base-errata`; note 01 |
| 2 | Update check never starts with dom0's defaults: the agent wants `/qubes-service/qubes-update-check = 1`, dom0 writes no key, a Linux qube treats that as on. dom0 never shows pending updates for the template. | qube to dom0 (update notice) | confirmed beside a Linux qube; works once switched on by hand | live + source | bug:mid | note 08; one sentence in the queue item |
| 3 | `sshd` on `0.0.0.0:22` and `[::]:22` in the template and every qube, pf passes inbound. The net qube gets the SSH banner and reaches user-started listeners; a Linux qube drops both. No login possible as shipped. | net qube into the OpenBSD qube | exposure confirmed, no break; two-setting change tried on the running qube | image + live | bug:mid | note 02 |
| 4 | Repository file ships `enabled=1`; while it and its key are in dom0, that key is accepted for every template name, upgrades of official templates included. Design of `qvm-template`. | which templates dom0 accepts | confirmed by dom0 code and a listing and download test with a dummy package; nothing installed | dom0 code + live | bug:low | note 03 |
| 5 | Install on a slow host: the first start times out, dom0 drops the template's `qrexec` feature, `qvm-run` fails until it is set by hand. `qvm-copy` as user needs `qvm-service <qube> qubes-user-doas on`, which the guide omits. | dom0 tooling, tester guide | confirmed in the lab | live | bug:low | note 04 |
| 6 | Net qube code is in the template, starts when `provides_network` is set and gets `qubes-firewall=1` from dom0; the documents say the role is not in the drop and that its known firewall bug "is not used by this template". In a short test it enforced a `qvm-firewall` rule, blocked everything while its agent was dead, and cut clients off after an uplink re-attach. | documents against image; net qube role (opt-in) | mismatch confirmed; no bypass found in the smoke test | image + live | bug:low | note 05 |
| 7 | `qvhci(4)`: a reply from the USB qube can meet the transfer's own timeout and complete it twice. | USB qube into the OpenBSD kernel (opt-in USB attach) | source-only lead, not reproduced | source | bug:low | note 06 |
| 8 | Three base scripts differ between source and image (lab paths), two older kernels and an unowned `qrexec-fork-server` left in the image, three GUI helpers linked statically. | supply-chain hygiene | confirmed | image | bug:low | note 07 |
| 9 | Release key, `SHA256SUMS`, repository metadata, package signature | supply chain | verified against `68A2907FEDF3499F11AC01172B878FCC2AE93423` (signing subkey `983BF3F3...19FB`) | own verification | - | none |
| 10 | Package: no scriptlet or trigger; one directory and six files under `/var/lib/qubes/vm-templates/openbsd-8`; `template.conf` within dom0's allow-list. dom0 after the install: only the qube's own entries, RPM database, key ring and dom0 repositories unchanged; the repository cannot supply dom0 packages. | dom0 at install time | clean | package + dom0 code + live | - | none |
| 11 | `qubes.Filecopy` receiver: chroot into the incoming directory, full drop to the user, `nosuid,nodev` required, upstream name checks; parent-directory, absolute and through-link writes refused live. | qube to qube | clean | source + binary + live | - | none |
| 12 | `qubes.OpenInVM`, `qubes.OpenURL` not present (exit 127); `qubes.StartApp`, `qubes.GetImageRGBA` follow upstream; qrexec and GUI agent series are portability changes. | qube to qube, dom0 to qube | clean | image + live + source | - | none |
| 13 | Accounts locked, no root for the user by default, fixed doas rules with the opt-in service, `/dev/xen` root-only. | inside the qube | clean | image + live | - | none |
| 14 | Updates proxy on loopback and only in the template; patches and packages signature-checked; time from dom0; `ntpd` stopped before the network comes up; no traffic from an app qube by default. | template defaults | clean (the `ntpd` margin was 8 s) | image + live | - | none |

Prior work and duplicates: nothing on this project or its FreeBSD, OPNsense or Redox siblings in the tracker, the
lane dirs or the judge queue. The repository has no issue, PR or advisory, and forum thread 44607 (10 posts) has no
bug report.

## Queue items

- `JUDGE-QUEUE/items/EXP-U54-BSD-GUESTS-base-errata.json`, planned text `queue/EXP-U54-BSD-GUESTS-base-errata.md`.
  The project's SECURITY.md asks for security reports through GitHub's private report form and blank public issues
  are disabled; the manifest says so and leaves the channel and the label to the judge.

## Files

- `notes/01..08`: tracker notes. `covered-clean.md`: what held and why. `findings.json`.
- `proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1/`: README, notes, logs with neutral names, scripts.
- `logs/`: static logs; `logs/raw/`: dom0 logs as captured, lab names included. `scripts/`: everything that was run.

## Environment and limits

- Live tier: standing shared nested lab `e2e1-lab2` (all three KVM hosts answered `CAPACITY WAIT` for a private
  lab), dom0 `qubes-core-admin-client-4.3.36`, `qubes-core-dom0-4.3.53`, Xen 4.19.6-7, kernel 6.18.64-1. dom0 is
  on the current repository with nothing pending in its own check today; security-testing is not enabled there,
  so freshness against security-testing is unverified. The project's repository file and key were in dom0 only
  for the install, under the lab lock, and were removed again.
- The lab host was busy: an OpenBSD qube needed 166 to 263 s to start. Two OpenBSD starts and one Linux helper
  start that overlapped with other heavy work timed out and were repeated; the aborted attempts are kept in
  `logs/raw/` and are not evidence.
- Not exercised live: clipboard, audio, USB attach. Kernel series read in part. No binary rebuilt from source.
- No independent adversarial review has looked at these results yet; a lane cannot start one. The queue item
  says the same about the prose pass and the clarity judgement.
- Cleanup: the template `openbsd-8` and all six throwaway qubes are removed (`qvm-ls` shows none, no volume left),
  the test policy file, the repository file and key and the `/root/.gnupg` directory the key check created are
  gone, the lab lock is free and `SWAP.log` has the start and end entries (`logs/raw/Z-cleanup.log`). One
  `qrexec-daemon` of the removed Linux network qube was still running 13 minutes after the removal and was
  stopped by hand (not looked into; unrelated to the template). No private nested lab was started.
