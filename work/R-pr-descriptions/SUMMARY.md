# Lane R: PR description corrections (12 Dec 2026)

Five PR descriptions were edited in place (GraphQL updatePullRequest). Before each edit the live body was re-read and compared with the saved copy; none had prior edits (userContentEdits = 0) and none had human comments or reviews, so no quoted text was touched. No code was pushed, no comments posted.

| PR | Head (unchanged) | What changed |
|---|---|---|
| QubesOS/qubes-builderv2#272 | `5577325734ef` | Added: a listed file that was not copied out is now a signing error; base signed a buildinfo missing it and exited 0 (C1 harness log builderv2-272-harness.log step 6). |
| QubesOS/qubes-builderv2#273 | `988b6b6a5ebe` | Added trade-offs: unsigned private template repos now fail; keys not tied to a repo (any imported key, incl. dom0 repo, accepted for any template); awk skips only [fedora]/[fedora-updates] (matches DNF_OPTS_TEMPLATES), [updates] (also disabled by LORAX_OPTS) would be imported. |
| QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 | `400dd3cbb7e2` | Checked qvm/sys-gui-gpu.sls (lightdm service enabled) and sys-gui-template.sls at main e0836d54: no autologin anywhere, root locked (!!). Trade-off now covers LightDM greeter on sys-gui-gpu, VNC on sys-gui-vnc, screen unlock. Test line adds the real Salt 3007.15 render in the 4.3.2 lab dom0 (C1 logs salt-101-dom0-real-salt-*.log). |
| freedomofpress/securedrop-workstation#2071 | `9f77268572f4` | Removed the sudo claim; added the UTF-8 decode change and unmount message as separate items; restructured to the repo PR template (Fixes/Test plan/Checklist). SecureDrop has no AI policy (contributor_guidelines, PR template); kept the existing one-line disclosure. |
| QubesOS/qubes-core-admin-linux#253 | `6b501059a268` | Added justification for 65536 (33 pages per dom0 qrexec-client, 3 per qubesdb-daemon, ~31 calls in 1024; #11373 stall), why three mechanisms exist, the exact-1024-override caveat, and the live udev rule result. Fixed issue ref to QubesOS/qubes-issues#11373. |

## #253 live udev rule test (tier: live, lab dom0)

Run in the Qubes OS 4.3.2 lab dom0 (kernel 6.18.64-1.qubes.fc41, systemd 256.17, qubes-core-dom0-linux 4.3.26; package freshness against latest+security-testing not re-checked) over SSH-over-virtio-serial (`dom0-raw`), after cancelling our own job queued on the contended hvc1 lock. Script: `live253.sh`; full output: `live253.log`.

- Before: limit 1024; `xen-gntalloc.ko` and `modules-load.d/xen.conf` are in the initramfs, no gntalloc modprobe.d file is; boot coldplug is `udevadm trigger --type=all --action=add --prioritized-subsystem=module,...` and its dry run lists `/sys/module/xen_gntalloc`.
- Installed the PR rule as `/usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules` (sha256 `67c03678...` = PR head file), `udevadm verify` ok, `udevadm control --reload`.
- Limit 1024 + `udevadm trigger --action=add --settle /sys/module/xen_gntalloc` -> 65536.
- Limit 2048 + same add trigger -> stays 2048.
- Limit 1024 + `--action=change` trigger -> stays 1024.
- Cleanup: rule removed, udev reloaded, limit restored to the original 1024; re-checked afterwards (1024, no gntalloc rule file).

Not done: package build/install, `%post` in a real rpm transaction, a reboot with the old initramfs (the add trigger stands in for the coldplug replay).

## Body diffs

### QubesOS/qubes-builderv2#272

```diff
--- qubes-builderv2-272 before
+++ qubes-builderv2-272 after
@@ -2,8 +2,10 @@
 
 Validate filename components in `update-rpmbuildinfo`.
 
+This also turns a listed file that wasn't copied out of the build into a signing error. Before, the script signed a buildinfo that silently dropped that file from `Signed-Checksums-Sha256` and exited 0.
+
 Tested against `qubes-builderv2` unit tests (`116` pass, same `1` env failure as baseline) and re-signing tests. Not tested with live `reprepro`.
 
 Fixes QubesOS/qubes-issues#11390
 
-Written with AI assistance.
+Written with AI assistance.
\ No newline at end of file
```

### QubesOS/qubes-builderv2#273

```diff
--- qubes-builderv2-273 before
+++ qubes-builderv2-273 after
@@ -8,8 +8,10 @@
 | Tampered payload / attacker key / Fedora-key spoof | Accepted | Rejected |
 | Real Qubes 4.3 ITL (RSA-4096) & Community (Ed25519) templates | Accepted | Accepted |
 
+Trade-offs: a private ISO build that takes templates from an unsigned repository now fails at this step. Keys are not tied to a repository, so any key imported from the remaining repo files (including the Qubes dom0 repo) is accepted for any template. The filter skips keys only by the section names `[fedora]` and `[fedora-updates]`, the names `DNF_OPTS_TEMPLATES` disables; a kickstart naming its Fedora updates repo `[updates]` (which `LORAX_OPTS` also disables) would have that key imported.
+
 Tested against the real `Makefile` targets and `ksparser` in Fedora 41 and Fedora 44 containers. Full ISO build and install were not run.
 
 Fixes QubesOS/qubes-issues#11391
 
-Written with AI assistance.
+Written with AI assistance.
\ No newline at end of file
```

### QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101

```diff
--- qubes-mgmt-salt-dom0-virtual-machines-101 before
+++ qubes-mgmt-salt-dom0-virtual-machines-101 after
@@ -1,9 +1,11 @@
 The `sys-gui-gpu` and `sys-gui-vnc` Salt formulas emit `dom0`'s user password hash unquoted into YAML (breaking pillar parsing on a locked `!!` account) and fall back to password `123456` when `dom0` `user` has no hash.
 
-Quote the hash in YAML and lock the account (`!`) when unset. Note: locking means VNC login and screen unlock need a password set first.
+Quote the hash in YAML and lock the account (`!`) when unset.
 
-Tested with PyYAML rendering across normal, locked (`!!`), and empty-hash inputs. Not run on a live `sys-gui` VNC session.
+Trade-off: when dom0 `user` has no password, `user` in the GUI qube gets a locked password until a dom0 password is set and the state is re-applied. Neither formula sets up autologin, so this blocks every password login there: the LightDM greeter on `sys-gui-gpu`'s own display, the VNC login on `sys-gui-vnc`, and screen unlock in both.
+
+Tested with PyYAML rendering, and with Salt 3007.15 in a Qubes 4.3.2 dom0, across normal (`$y$`, `$6$`), locked (`!!`, `!<hash>`), `*` and empty hashes: `main` fails to render the locked and `*` cases, this branch renders all of them as strings. Not applied, and not run on a live `sys-gui` qube.
 
 Fixes QubesOS/qubes-issues#11389
 
-Written with AI assistance.
+Written with AI assistance.
\ No newline at end of file
```

### freedomofpress/securedrop-workstation#2071

```diff
--- securedrop-workstation-2071 before
+++ securedrop-workstation-2071 after
@@ -1,5 +1,22 @@
-Checks `.startswith('/media/')` before calling `shlex.quote()` so USB drive labels containing spaces are accepted, preserves `sudo` for root-owned USB filesystems, and fixes the unmount error log on success (functional fix; passes `ruff` and unit tests).
-
 Fixes #2070
 
-Written with AI assistance.
+`securedrop-submission-key` refused USB folders whose path contains a space, such as `/media/user/USB DISK`. It checked the `/media/` prefix after `shlex.quote()`, which adds a leading `'` to such paths. The check now runs on the unquoted path; the shell commands still get the quoted one.
+
+Two smaller fixes in the same function:
+
+- The folder path from `qubes.SelectDirectory` is decoded as UTF-8 instead of ASCII. With `ascii` and `errors="ignore"`, non-ASCII characters were dropped, so a label like `CLÉ` became `/media/user/CL` and the copy went to the wrong path.
+- A successful unmount printed "Failed to unmount drive". It now prints "USB drive unmounted".
+
+## Test plan
+
+- `ruff check` and `ruff format --check` pass, and CI (lint, local-tests, build-rpm) is green.
+- Ran the real `copy_pub_key_to_usb` before and after the change with a stub qube that runs the generated commands in `/bin/sh`. Labels with a space, an apostrophe, shell characters such as `$` and `;` or non-ASCII characters were refused before and export to the right folder after. A path outside `/media` and an existing key without `--overwrite` are still refused.
+- Not tested with a real vault qube, folder picker, USB drive or `udisksctl`. No unit test added.
+
+## Checklist
+
+This change accounts for:
+- [x] any necessary RPM packaging updates (no files added or removed)
+- [x] any required documentation (none needed)
+
+Written with AI assistance.
\ No newline at end of file
```

### QubesOS/qubes-core-admin-linux#253

```diff
--- before
+++ after
@@ -1,9 +1,13 @@
-`dom0` loads `xen_gntalloc` at Linux's 1024-page (4 MiB) default, whereas VMs and stubdomains already raise it. Each `dom0` `qrexec-client` server uses 33 pages and each `qubesdb-daemon` uses 3 pages, leaving little headroom.
+`dom0` loads `xen_gntalloc` at Linux's 1024-page (4 MiB) default, whereas VMs and stubdomains already raise it. Each `dom0` `qrexec-client` server uses 33 pages and each running qube's `qubesdb-daemon` uses 3, so the pool holds about 31 concurrent dom0-to-qube calls, fewer with many qubes running. A clock qube that stalls `qubes.GetDate` calls (QubesOS/qubes-issues#11373) fills it, after which new qubes and new dom0-to-qube calls fail. 65536 pages (256 MiB) leaves room for about 2,000 such calls and still keeps a bound.
 
-Ship `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`, sorting before `/etc/modprobe.d/` admin overrides), a companion udev rule, and a `%post` sysfs bump guarded to real Xen `dom0`.
+There are three pieces because dom0 loads `xen-gntalloc` from the initramfs:
 
-Tested with `./run-tests.sh` (`48/48`), `kmod`/`modprobe -c`, `udevadm verify`, `pylint 10.00/10`, `mypy`, and `0` merge conflicts across open PRs. Not installed on a live `dom0`.
+- `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`, sorting before `/etc/modprobe.d/` admin overrides) applies once the initramfs is rebuilt.
+- Until then, a udev rule raises the limit on the module `add` event that boot coldplug replays after switch-root, but only while it is still 1024. An admin override of exactly 1024 is raised too.
+- `%post` raises it right away on a Xen `dom0`.
+
+Tested with `./run-tests.sh` (`48/48`), `kmod`/`modprobe -c`, `udevadm verify`, `pylint 10.00/10` and `mypy`. The udev rule was also run in a Qubes 4.3.2 dom0 (systemd 256.17): with the rule file installed, `udevadm trigger --action=add /sys/module/xen_gntalloc` raised the limit from 1024 to 65536, left a custom 2048 unchanged, and a `change` event did nothing. The package was not built or installed, and no reboot was done.
 
 Related to QubesOS/qubes-issues#11373
 
-Written with AI assistance.
+Written with AI assistance.
\ No newline at end of file
```

