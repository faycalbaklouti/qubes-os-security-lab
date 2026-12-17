# Evidence index for the pages of the ZFS storage audit, round 6 (confirmation round after round 5)

This file is context for the review, not part of what is published.

## What the artifact is

`docs.patch` adds 53 files to our own public audit tracker (faycalbaklouti/qubes-os-security-lab): eight Markdown pages (one advisory, one audit notes page, six proof READMEs), then 37 raw logs and 8 scripts. The logs are evidence, not prose; their lines are unchanged apart from the name map each README gives.

The answers to every point of round 4 are in `RESPONSES-round-4.md`, and those of the first run of round 5 in `RESPONSES-round-5-run-1.md`. Since round 4, the three blocking points of round 4 were fixed as `RESPONSES-round-4.md` describes. After the first run of round 5, the two wording points of that run were fixed; `round5-delta.diff` shows every line that changed since the patch that run reviewed (three lines on three pages). The second run of round 5 returned no critique, because all three critics stopped after 7 to 8 seconds.

The pages are tracker documentation, not a PR description or an issue, so headings, tables and proof folders are the expected format (brief, "WHERE THINGS GO").

## Line numbers

Line numbers count newline characters, as `grep -n`, `wc -l`, `git` and GitHub's raw files do. Two logs contain carriage returns from progress output: `10b-revert-backup-props.log` on line 259 and `13b-finish-patch3-and-regression.log` on line 48. Tools that also break lines at a carriage return show three extra lines after those points. The pages cite `10b-revert-backup-props.log` by step after line 259, and they cite `13b-finish-patch3-and-regression.log` only at line 12.

## Mechanical checks already run

- `style-check --kind issue` on every page (`--sec` on the advisory): 0 failures. The one warning left on each page is the `Models used:` trailer, whose format the workspace rules prescribe.
- `render_md.py --check` on every page: 0 errors, 0 warnings. Each page was rendered at desktop and phone width and looked at.
- Every line inside a code block that is quoted from a log appears in a published file (`check_excerpts.py`). The four command lines in the advisory are instructions for the reader.
- Scan of the 45 evidence files for lab identifiers, addresses and instance IDs: two hits, both false (the package version <version> and a UUID that contains "e2e").
- Status checks on 15 December, repeated after 14:00 UTC: the tracker head is now `b0a401bc`, none of its new commits touches a path of the patch, the advisory folder still ends at 65, and 76 is claimed by no other publishing lane (66, 67, 68 and 75 are); `docs/submissions.md` and the GitHub snapshot have no item about `zpool import` or ZFS pools; the only queue item for it is held and marked never to be posted. `style-check`, `render_md.py --check` and `check_excerpts.py` were run again at `b0a401bc` with the same results, and a second scan of all 53 files for host names, lane names, lab paths, instance IDs and addresses found only the package version <version>.

## Claims and where the logs show them

Paths are relative to the tracker root.

## Finding 02: advisory and import record (second lab unless noted)

| Claim | File | Line |
|---|---|---|
| halted LVM qube: pool listed on its private volume | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 31 |
| image built in dom0 on a loop device, written by root in the qube | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 20 |
| dom0's copy of the image deleted before the listing | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 21 |
| the steps ran with sudo in front of each ZFS command | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 32 |
| import -a, then evil/bin mounted over /usr/local/bin | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 39 |
| the dom0 user's qvm-ls prints the marker line | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 42 |
| restricted search after the LVM run: no pools; plain import still lists the pool | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log | 47 |
| ZFS qube: listing shows zd16 | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 17 |
| the kernel loads the pool during the listing | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 26 |
| libblkid cache: 202 entries for /dev/zd (heading names the count) | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 35 |
| -a imports the qube's pool with the pool on the separate disk | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 43 |
| two filesystems mounted: root at /guestpool, bin over /usr/local/bin | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 51 |
| setuid, exec, devices on | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 56 |
| root and user login shells resolve qvm-ls to /usr/local/bin | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 60 |
| the dom0 user's qvm-ls prints the marker (ZFS qube) | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 62 |
| export removed the mounts and the cache entries | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 70 |
| restricted search lists only the pool on the separate disk | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 72 |
| restricted -a: /usr/local/bin not a mount point (line 84, not 68) | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log | 85 |
| running LVM qube: listed through the -snap volume | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08b-f02-lvm.log | 17 |
| after shutdown the private volume stays active and is listed | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08b-f02-lvm.log | 39 |
| by-id: string match, 0 hits; 66 active qube volumes | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/09a-byid.log | 2 |
| the by-id check matches strings in ls -l | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/scripts/09a-byid.sh | 3 |
| 202 ZFS volumes | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log | 77 |
| versions of the second lab | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log | 28 |
| scan unit disabled by the preset | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log | 42 |
| ZFS 2.4.4-1 from qubes-dom0-current | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/dom0-zfs-install.log | 12 |
| kernel from security-testing | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/dom0-update.log | 12 |
| boot 2: only dom0's pool; /usr/local/bin not a mount point | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log | 22 |
| boot 3: only dom0's pools | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-3-twopool.log | 33 |
| boot 4: only dom0's pools | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-4-throttled.log | 33 |
| first lab boot: only zp imported; cache import command | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 61 |
| first lab: scan-unit commands typed by hand import and mount a halted qube's pool | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log | 23 |
| first lab: running ZFS qube, private-volume pool not listed (case 4b heading) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 469 |
| first lab: running ZFS qube, the pool on its volatile volume zd16 listed (case 4b) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 492 |
| first lab: import by name read the qube's pool (case 5b-1) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 602 |
| unit file: cache import command | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log | 269 |
| unit file: scan unit runs only without a non-empty cache file | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log | 285 |

## Finding 01: helper record

| Claim | File | Line |
|---|---|---|
| the rule sets 1, then the helper's answer, then the flags | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log | 7 |
| creation: count of explicit 0 values only (flag0) | proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log | 77 |
| obs-f01.sh counts every value other than 1 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/scripts/obs-f01.sh | 11 |
| export and import: none without 1 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/09-f01-cycle-stock-1.log | 14 |
| journal: helper printed 1 202 times, 0 failures | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/15-cycle-journal.log | 10 |
| boot 2: none without 1 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log | 11 |
| boot 3: none without 1 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-3-twopool.log | 11 |
| boot 4: cache import 14:50:12 to 14:51:23 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-4-throttled.log | 5 |
| throttle value 150 (host monitor reply) | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/13-throttle.log | 4 |
| forced failure run 1: helper prints 0, exit 0 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log | 8 |
| run 1: ext4 probed, by-label link | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log | 10 |
| run 2: nothing printed, exit 1, stays ignored | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log | 31 |
| run 2: the qvm-block entry from run 1 stays | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log | 34 |
| run 3: probed again, rpm -V clean | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log | 40 |
| the block export rule skips ignored devices | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log | 68 |
| 11B: four volumes probed | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 100 |
| 11B: by-id link made for the test volume with LVM data (forced failure) | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 117 |
| 11B: by-uuid link points at the qube volume | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 121 |
| 11A: partitions 1 to 9 answered 0 | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 19 |
| 11C: 1 ms timeout, one volume without a value | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 161 |
| 11D: dom0-owned partition 10 hidden | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 172 |
| 11D: dataset name with a space hidden | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log | 186 |
| first lab: 44 volumes re-imported at the default timeout, 0 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12c-import-and-prep-reboot.log | 32 |
| prototype run: '0 leaked!' heading, then one volume | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/13-verify-patches-and-regression.log | 37 |
| journal: processing error for the 11C volume | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/13b-finish-patch3-and-regression.log | 12 |

## Finding 03: LVM record (first-lab logs, checked by the verifier, not rerun)

| Claim | File | Line |
|---|---|---|
| devices file in use: only dom0's PV | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 58 |
| file switched off: /dev/zd0 with VG qubes_dom0 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 69 |
| lvs with the file off lists a second root volume | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 129 |
| snapdev=visible by hand: LVM prefers /dev/zd0 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log | 102 |
| after reboot, qube halted: /dev/zd0 again | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 96 |
| the devices file lists one device | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log | 357 |

## Finding 04: container record (first-lab logs, checked against source, not rerun)

| Claim | File | Line |
|---|---|---|
| new container: mountpoint none, volmode dev, flag | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/06-setup-zpool.log | 117 |
| unmarked dataset: before and after (flag and volmode=dev set) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 381 |
| dataset with a mount point stays mounted with the child | proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/logs/10c-pool-edge-cases.log | 8 |
| marked dataset keeps volmode=full (flag local, line 395) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 395 |
| snapdev=visible by hand: snapshot devices answer 1 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log | 64 |
| qvm-pool remove keeps both properties | proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/logs/10c-pool-edge-cases.log | 22 |
| qvm-pool set refuses the forensics option | proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/logs/10c-pool-edge-cases.log | 86 |
| step 7c of 10b stops with out of space | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 403 |

## Finding 05: cycle record

| Claim | File | Line |
|---|---|---|
| boot 1 (first lab): zfs-mount.service/start dropped | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 160 |
| boot 1: mount unit inactive | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 21 |
| boot 2: cryptsetup.target/start dropped | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log | 7 |
| boot 2: unit states, mount unit active | proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log | 2 |
| boot 3: full loop in the journal | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12-f05-cycle.log | 9 |
| boot 3: mount unit inactive, cryptsetup.target active | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12-f05-cycle.log | 43 |
| boot 4: zfs-mount.service/start dropped | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12b-usbguard-order.log | 16 |
| boot 4: findmnt -t zfs is the last command, no output follows | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/scripts/12b-usbguard-order.sh | 8 |
| the usbguard drop-in | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12b-usbguard-order.log | 7 |
| packages: usbguard 1.1.3-2 | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12b-usbguard-order.log | 13 |
| crypttab has one entry | proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12-f05-cycle.log | 42 |

## Isolation record (first lab)

| Claim | File | Line |
|---|---|---|
| row 1: flags before the start | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/08-create-qube-and-baseline.log | 578 |
| row 1: openers, including the check's own dd, pvs, lvs | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/08-create-qube-and-baseline.log | 731 |
| row 3: findfs still resolves the UUID to dom0's file | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 244 |
| row 4: re-read fails with Invalid argument | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 293 |
| row 5: case 4a | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 391 |
| row 6: case 6 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 628 |
| row 8: clone | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log | 161 |
| row 9: revert refused while a clone exists | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log | 298 |
| row 9: a later run reverted the volume | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 158 |
| row 10: leftover child dataset below .exported (line 297) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 297 |
| row 10: private volume still ignored after the backup | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 303 |
| row 11: encrypted volatile device has the dm ignore flag | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log | 23 |
| row 12: after reboot, four zvols | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 62 |
| narrowed 2: more than one matching pool | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 602 |
| case 4c: pool already exists | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 547 |
| not conclusive 5a | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 564 |
| not conclusive 5b-2 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 607 |
| case 2 audit summary: records 0 | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log | 247 |
| 12-prep-reboot: failed cache import (line 41) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12-prep-reboot.log | 41 |
| first lab: kernel 6.18.66-2 running from log 06 on | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/06-setup-zpool.log | 1 |
| first lab: versions line (example) | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/08-create-qube-and-baseline.log | 571 |
| first lab boot: versions line | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log | 57 |
| 2.4.5-1 in current-testing, not installed | proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/02-check-updates.log | 14 |

## Line check for citations that critics counted differently

Printed from the published files by splitting at newline characters only (`sed -n Np` gives the same).

| File | Line | Content |
|---|---|---|
| 10-issue-repro.log | 22 | `+ qvm-shutdown --wait test-vm` |
| 10-issue-repro.log | 23 | `+ sudo zpool import` |
| 10-issue-repro.log | 31 | `qubes_dom0-vm--test--vm--private  ONLINE` |
| 10-issue-repro.log | 32 | `+ sudo zpool import -a` |
| 10-issue-repro.log | 43 | `anon-whonix` |
| 10-issue-repro.log | 44 | `--- test-vm private volume: vid                qubes_dom0/vm-test-vm-private` |
| 10-issue-repro.log | 45 | `--- workaround check: # zpool export evil; zpool import -d /dev/disk/by-id` |
| 10-issue-repro.log | 48 | `pool: evil` |
| 08-f02-import.log | 10 | `=== A. stock: the administrator lists pools to import: # zpool import` |
| 08-f02-import.log | 38 | `<device DEVNO="0x0821" TIME="1797258162.251707" LABEL="extpool" UUID="12646892688820912593` |
| 08-f02-import.log | 40 | `=== B. stock: the administrator imports the external pool with -a: # zpool import -a` |
| 08-f02-import.log | 64 | `debian-13-xfce` |
| 08-f02-import.log | 65 | `--- cleanup` |
| 08-f02-import.log | 70 | `zpool.cache entries left for the two pools:` |
| 08-f02-import.log | 72 | `=== C. workaround: scan only persistent disk links: # zpool import -d /dev/disk/by-id` |
| 08-f02-import.log | 84 | `/usr/local/bin: not a mount point` |
| 10b-revert-backup-props.log | 259 | `<CR>Making a backup... 0.28%<CR>Making a backup... 3.38%<CR>Making a backup... 6.56%------` |
| 10b-revert-backup-props.log | 297 | `zp/qubes/.exported/zp_qubes_tst-att_private    filesystem  none        dev      true` |
| 10b-revert-backup-props.log | 381 | `--- 7a: Pre-existing dataset without QUBES_POOL_FLAG (default mountpoint=/zp/prepool) ---` |
| 10b-revert-backup-props.log | 392 | `--- 7b: Pre-existing dataset inheriting org.qubes-os:part-of-qvm-pool=true with volmode=fu` |
| 10b-revert-backup-props.log | 395 | `zp/preinh org.qubes-os:part-of-qvm-pool true local` |
| 10b-revert-backup-props.log | 399 | `--- 7c: ZFSPool.destroy() on root zpool (DESTROY_ROOT_POOLS=False) stripping volmode=dev a` |
| 10b-revert-backup-props.log | 403 | `cannot create 'zproot/leftover-vol': out of space` |

## Facts read in source or on public pages

| Fact | How it was checked |
|---|---|
| The helper prints 0 and exits 0 when `zvol_id` fails (lines 17 to 20), and for an empty dataset name (line 23) | `git show f2120f69f8fa:system-config/zvol_is_qubes_volume` in qubes-core-admin-linux |
| The rule, the helper and the dracut module are the same on `release4.3` (261db2ec) and `main` (f2120f69) | `git diff --stat 261db2ec539d f2120f69f8fa` on the three files is empty |
| The dracut module installs rules 00, 12 and 99z only | `dracut/modules.d/90qubes-udev/module-setup.sh` at f2120f69 |
| The usbguard drop-in orders usbguard before the password paths | `system-config/usbguard.service` at f2120f69, installed as `usbguard.service.d/30_qubes.conf` |
| `init_volume()` line 608, `destroy()` lines 685 to 731 | `qubes/storage/zfs.py` at 54618967 in qubes-core-admin; unchanged in v4.3.53 and on `release4.3` (d092db8b) |
| `remove_pool()` does not call `destroy()` | `qubes/app.py` at 54618967, lines 1829 to 1856 |
| The driver uses argument lists, checks datasets against the container, has no encryption code | `qubes/storage/zfs.py` at 54618967 |
| qubes-zfs has no patches and checks the tarball signature | `zfs.spec.in` and `.qubesbuilder` at b6b27b0 |
| qubes-anaconda-addon does not mention ZFS | `git grep -i zfs` at d19b7de: no match |
| Without `-d`, `-s`, `-c` or `ZPOOL_IMPORT_PATH`, `zpool import` uses libblkid over all block devices; `-s` scans the default list, which includes `/dev/mapper` and `/dev`; `-d` scans the named directories | read again on 15 Dec from the tags on GitHub: `zpool_find_import()` in `lib/libzutil/zutil_import.c` (`if (iarg->scan \|\| iarg->paths != 0)` else `zpool_find_import_blkid()`), `zpool_default_import_path[]` in `lib/libzutil/os/linux/zutil_import_os.c`, option handling in `zpool_do_import()` of `cmd/zpool/zpool_main.c`; both libzutil files have the same SHA-256 at zfs-2.4.4 and zfs-2.4.5, and `zpool_do_import()` differs only by the new `-M` option and rewind handling |
| On Linux, `overlay` is on by default, so a dataset can be mounted over a directory that already holds files | `man/man7/zfsprops.7` at zfs-2.4.4: "This is the default mount behavior for Linux and FreeBSD file systems. On these platforms the property is on by default." |
| QSB-078 quote: "In affected systems, the LVM fails to ignore devices that are controlled by other qubes." | https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt, fetched again 15 Dec |
| QubesOS/qubes-issues#10013: device names zd1001, zd1007, zd1021, zd1032, zd1039 | the issue page, fetched 14 Dec |
| Maintainer's sentence about `set -e` | review comment 1126991925 by marmarek on QubesOS/qubes-core-admin-linux#118 |
| QubesOS/qubes-issues#9855 is the issue of the existing record `proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent` | that record's title |
| Model record | finder: Claude Fable 5.2 for setup, then Gemini 4 Neon and Gemini 4 Carbon (its SUMMARY.md); verifier: Claude Opus 5.5 for every step (its SUMMARY.md and verdicts.json); review rounds 1 and 2: the council SUMMARY.md files; pages: drafts by Claude Fable 5.2, this revision by Claude Opus 5.5 |

## Files in the patch

```text
advisories/02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md
docs/audits/exp-u49-2026-12-14.md
proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/README.md
proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12-f05-cycle.log
proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/logs/12b-usbguard-order.log
proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/scripts/12-f05-cycle.sh
proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/scripts/12b-usbguard-order.sh
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/11-helper-failure-modes.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/13-verify-patches-and-regression.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/first-lab/logs/13b-finish-patch3-and-regression.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-2.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-3-twopool.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/07-after-boot-4-throttled.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/09-f01-cycle-stock-1.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/11-twopool-prep.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/13-throttle.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/14-f01-injected.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/logs/15-cycle-journal.log
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/scripts/07-after-boot.sh
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/scripts/15-cycle-journal.sh
proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/scripts/obs-f01.sh
proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md
proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/logs/10c-pool-edge-cases.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/00-baseline.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/01b-net-and-list-zfs.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/02-check-updates.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/06-setup-zpool.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/08-create-qube-and-baseline.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12-prep-reboot.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12c-import-and-prep-reboot.log
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/scripts/00-baseline.sh
proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/scripts/07-inspect-rules.sh
proofs/QubesOS__qubes-issues__lvm-devices-file-zfs-zvols/README.md
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/README.md
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/05-plant.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08-f02-import.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/08b-f02-lvm.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/09a-byid.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro-try1-vif-failure.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro-try2-confounded-label-path.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro-try3-file-vdev.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/10-issue-repro.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/dom0-update.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/logs/dom0-zfs-install.log
proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/scripts/09a-byid.sh
```
