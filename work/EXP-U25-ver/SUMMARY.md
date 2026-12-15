# EXP-U25-ver: independent verification of EXP-U25

13 Dec 2026. I did not write EXP-U25. I rebuilt its setups from the signed ISOs in fresh nested labs on another lab host (KVM, KSM on at the host, `logs/15-host-ksm.txt`), ran each claim on the unmodified shipped packages first, then with each patch. Nothing was posted on GitHub, mailing lists or Matrix. Four proof folders went to the tracker.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof |
|---|---|---|---|---|---|
| 01. Upgrade from R4.2 adds a qube's disk to dom0's LVM devices file | Confirmed. The effect is stronger than the lane showed: sys-net can stop dom0 from starting or creating qubes on the default pool | Live, nested Qubes lab. Two upgrades (stages 2 to 6) of one R4.2.4 image, official 4.2.5 and patched, then official stage 5 again and patched again | sec:mid | New PR on QubesOS/qubes-dist-upgrade with the revised patch. Public, no embargo | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e143061b2eb664469149f4ffbe2feaaaf1e903c/proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md) |
| 02. Detached dom0 loop device stays in `qvm-block` (qubes-issues#7000) | Bug confirmed. The planned PR is refuted: open draft QubesOS/qubes-core-admin-linux#246 already fixes it, and the lane's duplicate check missed it | Live, nested lab. Official signed RPM and four other builds, plus the dom0 tests of draft qubes-core-admin#805 | bug:mid | One review on #246 with the test results and a tested two-token suggestion. No new PR | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md) |
| 03. Fresh Btrfs installs have no LVM devices file | Confirmed, and reachable without a prepared attacker. The effect is limited to a second LVM pool | Live, nested lab. Three arms, controls, a repair | sec:low | New issue on QubesOS/qubes-issues, minor template. No PR: the installer change is not built | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md) |
| 04. dom0 kernel updates make blkid read every qube volume | Downgraded. Not reproduced as stated; a narrower effect is real | Live, nested lab. Opens counted with inotify, with controls | none, hardening note | Tracker only | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/590c67418d1ab4727c06705030acbadd4ee8601e/proofs/QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes/README.md) |
| 05. Upgraded dom0 keeps the R4.2 and Fedora 37 package keys | Confirmed as a hardening note. No impact shown | Live config dumps: two upgraded systems, one fresh install | none, hardening note | Tracker only | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/590c67418d1ab4727c06705030acbadd4ee8601e/proofs/QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes/README.md) |

Paths below are relative to this directory. `logs/` holds every raw log, `bin/` every script, `patches/` the patches, `planned/` the texts for the judges, `judge/` copies of the three manifests.

## 01: upgrade tool and the LVM devices file

What the lane claimed holds. R4.2's lvm2 hides sys-net's ephemeral volatile volume (`logs/u25vu-r42-control.txt`). With the official tool there is no devices file after stage 3 and at the first R4.3 boot, and dom0's `pvs` lists sys-net's volume group (`logs/u25vu-a1-post-s3.txt`, `logs/u25vu-a1-s456-reduced.txt`). Stage 5 prints `Added 2 devices to devices file.` and the file then lists `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` (`logs/u25vu-a1-s456-reduced.txt`). The entry survived three more boots (`logs/u25vu-a1-post-reboot.txt`, `logs/u25vu-a1-vu08.txt`, `logs/u25vu-a1-vu09.txt`).

Two things the lane left open are settled.

- The lane wrote that after the final reboot qubesd's `lvs` command returned no LV of sys-net, "which this lane did not explain". The cause is LVM's hints file. It lists the PVs found at the last full scan, and if sys-net had not written its header when that scan ran, later commands skip its volume until something invalidates the file. `lvs` shows nothing and `lvs --nohints` shows sys-net's LV in `logs/u25vu-a1-post-reboot.txt` part 1b. In one of three boots the hints held sys-net's volume from the start (`logs/u25vu-a1-vu09.txt`, U0).
- The lane wrote "Not shown: any effect on qube management through the default pool". It is shown now, without touching LVM's state by hand. After sys-firewall and sys-net were restarted once, sys-net wrote a volume group named `qubes_dom0`; `qvm-create` failed at once and `qvm-start` from the second attempt, with `Multiple VGs found with the same name: skipping qubes_dom0` (`logs/u25vu-a1-vu08.txt`, N3 and N4). In another boot the hints held sys-net's volume from the start and the same happened with no restart. There a second LVM disk had been set up as the guide describes, and a volume group named like that disk's group blocked start, create and resize on the second pool (`logs/u25vu-a1-vu09.txt`, U2 and U3). Both recovered when sys-net put its first header back.

Placement. The attacker is a qube that runs during stage 5 and already has an LVM header on a volume it writes: sys-net, sys-firewall or sys-usb by default. It has to be compromised at upgrade time. The setup is an in-place upgrade with ephemeral volatile volumes, which is opt-in. The user has to do nothing beyond running the upgrade. A default volatile volume is a plain thin LV; dom0's LVM did not see the same header on it, and the official stage 5 code did not import it (`logs/u25vu-a1-vu13.txt`). The gain is permanent: dom0's LVM trusts that device after the upgrade and reads whatever sys-net puts there. Demonstrated: starting a qube and creating one fail on the default pool, with an error that names the volume group. Not demonstrated: reading or changing another qube's data, imitation of disks, code execution.

Why `sec` and why `mid`. [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) (2022) is about exactly this, in exactly these two setups, and names "prevent many management actions on qubes" as the impact. qubes-issues#9421, which moved R4.3 to the devices file, ends with "The issue is mostly to ensure the feature is properly configured on in-place upgrade" (`logs/16-issue-9421.txt`); the stage 5 code was added for it (qubes-dist-upgrade bf61bf1, 2 Jun 2025, `logs/17-dist-upgrade-history.txt`). So this is a regression of a QSB fix on the upgrade path. It is not `high`: the setups are opt-in, the attacker must already sit in a running qube during the upgrade, and the shown effect is availability.

With the patch (arm 2) the file holds only the LUKS PV after stage 3, at the first R4.3 boot, after stage 5 and after a reboot (`logs/u25vu-a2-post-s3.txt`, `logs/u25vu-a2-s456-reduced.txt`, `logs/u25vu-a2-post-reboot.txt` part 1). The official package again on that system, `--finalize` only, lists sys-net's volume again (same log, part 5). The patched package again lists only the LUKS PV (`logs/u25vu-a2-vu10.txt`). After that, the run that broke arm 1 changed nothing (`logs/u25vu-a2-vu09.txt`).

Must keep working, with the patch, every status the command's own (`logs/u25vu-a2-vu11.txt`): create, start, run, shut down, grow to 3 GiB, clone, back up and verify, disposable, remove; `lvmdevices --check` clean. A second LVM disk added after the upgrade works (`logs/u25vu-a2-vu09.txt`). The import code of both packages by hand: a second LUKS LVM disk is imported, a user-set `global_filter` is kept, a volume group named `qubes_dom0` on sys-net's volume during the import is left out by the patched code and imported by the official one (`logs/u25vu-a2-post-reboot.txt` part 4).

Systems that were already upgraded: `sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices` finds the entry and `sudo lvmdevices --deldev <DEVNAME>` removes it, with the qube running or shut down. Afterwards sys-net's writes had no effect and the entry did not come back (`logs/u25vu-a1-vu14.txt`, `logs/u25vu-a1-vu09.txt` W1 to W4, `logs/u25vb-vb09.txt` part 3).

File-backed pools: the official stage 5 code, run by hand on a fresh R4.3.2 Btrfs install, imported a running qube's volume as `IDTYPE=loop_file`, and the entry still matched after the qube restarted. The patched code left an empty file (`logs/u25vb-vb06-stage5-btrfs.txt`). An R4.2 Btrfs install was not upgraded for real.

## 02: detached loop devices (qubes-issues#7000)

The bug and its consequence on Btrfs hold. With the official signed 4.3.26-1, four of four detached loops stayed in `qvm-block`, a starting qube took their numbers, and `qvm-block attach` of the reused number gave a second qube the first qube's private volume; it read the marker (`logs/u25vb-vb02v2.txt`, arms 1 and 3). Nobody outside dom0 can trigger it, so this is `bug`, not `sec`.

The lane's duplicate check said "no fix PR". There is one: QubesOS/qubes-core-admin-linux#246, a draft by crass from 18 Nov 2026, head 821b1e47, no reviews (state read again at 20:21 UTC, `logs/11-upstream-state.txt`; the patch as fetched is `patches/qubes-core-admin-linux-pr246-crass.patch`). It does not mention #7000, so the issue shows no link to it (`logs/18-issue-7000-timeline.txt`). It was built unchanged and fixes the bug (`logs/u25vb-vb05-pr246.txt`, arm 4). A second PR for the same line would compete with it, so the lane's PR should not be sent.

I ran marmarek's draft tests for #7000 (qubes-core-admin#805, head cea12687, dom0 class `TC_00_List`, nine tests) against five builds (`logs/u25vb-vb08.txt` part B, `logs/u25vb-vb09.txt` part 1, `logs/u25vb-vb10.txt`). The counts take test_003 with `udevadm settle` added after `losetup -d`, for the reason given below the table:

| Build | Tests passed | Partition of an image in a qube's directory | Partition of an image in a `.qubes-exclude-block-devices` directory |
|---|---|---|---|
| official 4.3.26-1 | 7 (test_003, test_020 fail) | not listed | not listed |
| the lane's 3-line rule | 8 (test_020 fails) | not listed | not listed |
| draft #246 | 9 | listed | listed |
| #246 with `ENV{DEVTYPE}=="disk"` on its rule | 8 (test_020 fails) | not listed | not listed |
| #246 with that and `ATTRS` instead of `ATTR` in the existing rule | 9 | not listed | listed |

Two facts for the maintainers come out of this. test_003 of #805 failed with every build as written, most likely because it reads the list before udev has handled the detach; with `udevadm settle` after `losetup -d` it passed with every fix (`logs/u25vb-vb09.txt` part 1). And #246 marks every loop partition for export, because a partition node has no `loop/backing_file` attribute either (`logs/u25vb-vb05-pr246.txt`, D3 and D4). The last row is the smallest change I found that keeps all nine tests passing and hides partitions of qube images again (`patches/qubes-core-admin-linux-pr246-suggestion-on-top.diff`). The marker-file case needs the helper in qubes-linux-utils to look at the parent device; I did not build that.

A race remains with the 3-line rule and with #246 alike: if the freed loop number is bound to a qube's file before udev handles the detach, the stale entry stays. I could only produce it by pausing udev's queue (`logs/u25vb-vb07.txt` part 3).

## 03: Btrfs installs have no devices file

Confirmed on a fresh R4.3.2 Btrfs install: no `system.devices` (the installer fills it only with devices where LVM is used, as #9421 says, `logs/16-issue-9421.txt`), and with a qube's volume group visible `pvcreate` prints `Not creating system devices file due to existing VGs.`. A qube that then writes a volume group named like the user's blocks start, create and resize in the new pool until it stops (`logs/u25vb-vb03b.txt`).

One thing is new against the lane. The attacker does not have to prepare anything: the file is also not created when any attached disk already carries a volume group, and the collision then works the same way (`logs/u25vb-vb08.txt` part D, D3).

Controls and repair: with no volume group visible the file is created (`logs/u25vb-vb03v2.txt`, control B); with a valid empty file made first the new PV is added, the colliding group is ignored and `vgextend` works, and removing the file brings the failure back (same log, arms 2 and 3). `sudo lvmdevices --adddev <PV>` next to `pvcreate` prevents it in either order (`logs/u25vb-vb08.txt`, D1 and D2), and repairs a system that already has the pool (`logs/u25vb-vb07.txt` part 1).

`sec:low`: same class and same setup (a) as QSB-078, on a fresh install. Low because a Btrfs install with a second LVM pool is uncommon, the effect ends when the qube stops, and only the second pool is hit. The upgrade tool already leaves an empty devices file on systems without volume groups (`logs/u25vb-vb06-stage5-btrfs.txt`, B1), so a fresh Btrfs install is the odd one out; that is the argument for an installer fix. The fix itself is not built, so there is an issue text and no PR.

## 04 and 05

04. With inotify on a running qube's three loop devices and one command at a time in dom0 (`logs/u25vb-vb11.txt`): dracut, grub2-mkconfig and `kernel-install add` opened none of them when blkid's cache had no loop entries. Plain `blkid`, or `blkid -U` with a UUID that no device has, opened each once and cached what the qube wrote, including its copy of dom0's root label and UUID. With that entry cached, dracut and kernel-install opened that one volume once per run. Lookups for dom0's root kept answering dom0's device. The lane's "17 blkid runs opened qube loops 323 times during one kernel install" is not what I see; I did not run a whole kernel package install, only these steps of it.

05. Key lists as the lane wrote them: upgraded systems keep the R4.2, R4.2 Unstable, R4.2 Community Templates and Fedora 37 keys and lack the R4.3 Community Templates and Devel Host keys (`logs/u25vu-a1-post-reboot.txt` part 4, `logs/u25vu-a2-post-reboot.txt` part 2, fresh install: `logs/u25vb-vb08.txt` part E). Only the lists were checked.

## Patch review

qubes-dist-upgrade (`patches/qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`, 23 lines added, 5 removed, built as 4.2.5-1.1.u25ver and used in arms 2 and 4). The lane's design is right and I kept it: import with the default `global_filter` of R4.2's lvm2, so the file gets exactly the devices R4.2's LVM could use. The string equals what `lvmconfig --typeconfig full devices/global_filter` prints on R4.2.4, byte for byte. `bash -n` passes, and the script in the tested package is `main` plus the patch apart from the `#!` line that the RPM build rewrites (`logs/14-patch-checks.txt`). Alternatives I rejected, by reasoning and not by test: importing only named volume groups breaks on a duplicate name and drops a user's other groups; doing it in stage 5 only leaves the first R4.3 boot without any filter; always forcing the R4.2 default would import nothing on systems that needed their own filter on R4.2 and leave them an empty file. The patch is exactly as strict as R4.2 was, no stricter: that filter also accepts whole `sd`, `nvme` and `md` devices and loop partitions. Three changes against the lane's version (`logs/13-patch-diff-vs-lane.txt`): the user-filter test is `lvmconfig --typeconfig current devices/global_filter` instead of a string compare, the `vgs` check passes `--devicesfile ""` (this also removes the "Please remove the lvm.conf global_filter" line the lane saw in stage 5), and a failed stage 3 import only warns. Limits: the patch does nothing for a system that was already upgraded (the removal above is for that; whether a rerun of stage 5 would drop the entry was not tested), and the stage 3 part needs the fixed package in the R4.2 repository too. shellcheck: three warnings before and after (`logs/06-mkpatch-build.txt`).

qubes-core-admin-linux. The lane's rule works but is a duplicate of #246 and does no better than the official package on test_020. Its first version also set the flag on `add` events; the one I tested is limited to `change` (`patches/qubes-core-admin-linux-0001-udev-detached-loop.patch`). Neither should be sent.

## Duplicate and design checks

- qubes-issues and QubesOS org searches, 13 Dec 15:21 UTC: `vgimportdevices` 0 hits; `system.devices` only our own #11407; `dist-upgrade lvm` 0; `losetup qvm-block stale loop` 0; `core-admin-linux loop` finds #246, #245, #244 (crass, open drafts) and #243 (closed). qubes-dist-upgrade has no open PR and its `main` is still 2e5077735aab (`logs/11-upstream-state.txt`). The search output is in `logs/12-duplicate-searches.txt`.
- Forum searches, 13 Dec 20:05 UTC: `vgimportdevices` one topic (t/35549, Aug 2025, the command was missing in stage 5 on 4.3-rc1, a different problem); `"Not creating system devices file"` 0; `system.devices lvm` 0; `ephemeral volatile lvm upgrade 4.3` 0; `"Multiple VGs found with the same name"` one topic from 2024 on R4.2 (t/27145), not about an upgrade; `lvmdevices` one topic (t/43308, two installs on two drives).
- QSB-078 read from the qubes-secpack checkout: it is the LVM bulletin. qubes-issues#9421 cites "QSB-087" for it, which looks like swapped digits; QSB-087 is about qrexec logs.
- #7000 is open, `P: default`, `needs diagnosis`, no assignee. #805 is marmarek's draft with the tests ("The actual bug is not fixed yet..."). Neither has a review or a comment from a person since April (`logs/11-upstream-state.txt`).

## Manifests

All three were rewritten in `JUDGE-QUEUE/items/` (copies in `judge/`). None was claimed, held or done when I wrote them.

- `EXP-U25-upgrade-devices-file`: new PR, `[sec:mid]`, text `planned/upgrade-lvm-pr.md`, `not_before` empty. No embargo applies: it is our own finding in a Qubes tool, and the standing rule is public and no report to the security team in parallel.
- `EXP-U25-fix7000`: kind changed from new PR to a review comment on #246, text `planned/pr246-review.md`, `bug:mid`. #246 is another contributor's draft, so the manifest names the rules that cover such a review and the one that may speak against it, and leaves the judge a fallback: one diagnosis comment on qubes-issues#7000, with the partition point kept in the tracker.
- `EXP-U25-btrfs-devices-file`: new issue, `[sec:low]`, minor template, text `planned/btrfs-devices-file-issue.md`.

## Not covered

- Stage 1 of the upgrade, UEFI, real hardware, Whonix, an R4.2 install on Btrfs or with a file pool upgraded for real, a user-set `global_filter` through a whole upgrade.
- An attacker that writes earlier in sys-net's boot than the lab's `rc.local` (27 s).
- Whether sys-net can still be shut down or killed while its colliding volume group is visible. In every run sys-net removed the collision itself.
- An installer change for 03 and a helper change in qubes-linux-utils for 02.
- Package freshness: the upgraded systems are at the `current` repository state of the test day (`qubes-core-dom0-4.3.53`, `lvm2-2.03.25-4.fc41`, Xen 4.19.6). The Btrfs lab is the 4.3.2 ISO state (`qubes-core-dom0-4.3.51`, Xen 4.19.5), with the package under test at the current version. `security-testing` and `current-testing` were not enabled; they hold no newer `qubes-dist-upgrade` or `qubes-core-dom0-linux`, and `current-testing` has `qubes-utils-4.3.20` and `qubes-core-dom0-4.3.55`, which I did not test (`logs/09-repo-versions.txt`).

## Loose ends for the orchestrator

- In both upgrade arms dom0 kept booting the R4.2 kernel 6.6.77. The `kernel-6.18.64` package is in stage 3's download list but is not installed afterwards, while `kernel-modules`, `kernel-devel` and `kernel-qubes-vm` 6.18.64 are (`logs/u25vu-a1-vu12-facts.txt`, `logs/u25vu-a2-vu12-facts.txt`). The lane saw the same in its patched lab. Stage 3 logged mirror timeouts. An upgrade that ends "successfully" without the new dom0 kernel may be a bug of its own. Unconfirmed, not investigated.
- `ISSUE-FIX-CLAIMS.txt` line 24 says #7000 has "no fix". Draft #246 exists. That file is outside my write scope.
- The first versions of two proof folders (tracker commits 04db650 and 53a741c) described the 3-line rule as the fix to send. The folders now hold the text above; the old commits stay in history.
- Two index rows in the tracker's `proofs/README.md` (the #7000 folder and the Btrfs folder) still have their first wording. It is accurate but does not mention the #805 tests. publish_and_push.py does not change an existing row, and I may write the tracker only through it.
- The two-family cross-check that EXP-RULES rule 7 asks for is only partly met: both models worked on the evidence, but the verdicts above were written in turns of one model. `MODELS.md` lists who did what.

## Labs and cleanup

Labs: `u25vb` (fresh R4.3.2 on Btrfs), `u25vu` (R4.2.4 base image), `u25vu-a1` (official upgrade), `u25vu-a2` (patched upgrade), each 6 vCPU, 12 to 14 GiB, on the second 32-vCPU lab host. ISO signatures and digests: `logs/00-iso-dl-verify.txt`. All four VMs are stopped and their directories deleted. On the lab host this lane's work directory (ISOs, sources, build trees, transfer images, 16 GB) and the seven LVM metadata files its header builder had left under `/etc/lvm` were removed. Nothing of the lane is left on either lab host (`logs/Z-cleanup.txt`). Copies of the built packages are in `build/` here.
