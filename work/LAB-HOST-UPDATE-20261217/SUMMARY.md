# LAB-HOST-UPDATE-20261217: perf2bm dom0 updated to Xen 4.19.6-9 and kernel 6.18.66-2

perf2bm now runs Xen 4.19.6-9 and dom0 kernel 6.18.66-2 from the R4.3 `current` and `security-testing` repositories. It rebooted cleanly, a throwaway qube started and stopped on the new versions, and `/root/e2e/LOCK` is released. Lanes that wait for the host Xen update can go ahead: `rpm -q xen-hypervisor` on perf2bm gives `xen-hypervisor-4.19.6-9.fc41.x86_64`.

## Before and after

| | Before | After |
|---|---|---|
| boot_id | 2b9452b8-8c8e-474c-81a2-e988c10e27da (booted 10 Dec 11:31) | e9a577f1-113b-43c8-89f9-a1968ce39ff8 (booted 17 Dec 03:51, host clock) |
| KSM | run=0, pages_shared=0, pages_sharing=0 | run=0, pages_shared=0, pages_sharing=0 |
| `xl info` xen_version, xen_extra | 4.19.6, .6 | 4.19.6, .6 |
| `xl info` build_id, cc_compile_date | 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733, Fri Dec 4 04:44:15 UTC 2026 | 893686539984cf2275dd415f89754cb2c87dede0, Tue Dec 15 20:53:02 UTC 2026 |
| running dom0 kernel | 6.18.64-1.qubes.fc41.x86_64 | 6.18.66-2.qubes.fc41.x86_64 |
| xen, xen-hypervisor, xen-libs (also xen-runtime, xen-licenses, python3-xen) | 4.19.6-7.fc41 | 4.19.6-9.fc41 |
| kernel (also kernel-modules, kernel-devel) | 6.18.51-1, 6.18.64-1 | 6.18.51-1, 6.18.64-1, 6.18.66-2 |
| kernel-latest | not installed | not installed |
| kernel-qubes-vm, default VM kernel | 6.18.51-1, 6.18.64-1; default 6.18.64-1.fc41 | 6.18.66-2 added; default 6.18.66-2.fc41 |
| qubes-core-dom0 | 4.3.53-1 | 4.3.53-1 (no newer version in either repository) |
| qubes-core-dom0-linux | 4.3.26-1 | 4.3.26-1 |
| qubes-gpg-split-dom0 | 2.0.87-1 | 2.0.89-1 |
| qubes-pdf-converter-dom0 | 2.2.1-1 | 2.2.2-1 |
| fwupd-qubes-dom0 | 2.0.16-3 | 2.0.16-4 |
| `qvm-ls --running` | dom0, default-dvm, fedora-44-xfce, disp2915 (disposable of default-dvm), disp5237 (disposable of e2e-l8-gitdvm) | dom0 |

Both Xen builds report the same xen_version and xen_extra, so these two fields can't tell -7 from -9. The build_id can: the -9 package ships build-id 893686539984cf2275dd415f89754cb2c87dede0 (`/usr/lib/debug/.build-id/89/...`), and that is what `xl info` and `xl dmesg` show after the reboot. The brief names QSB-130 and QSB-131. The package changelog lists XSA-537 and XSA-538 in 4.19.6-8 and XSA-552 in 4.19.6-9.

## Smoke test after the reboot

The commands come from `smoke.sh`. The qube is an AppVM of fedora-44-xfce with no netvm.

```
+ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= e2e-hostupd-smoke
+ qvm-prefs e2e-hostupd-smoke kernel
6.18.66-2.fc41
+ qvm-prefs e2e-hostupd-smoke virt_mode
pvh
+ qvm-start e2e-hostupd-smoke
real	0m6.362s
+ xl list e2e-hostupd-smoke
e2e-hostupd-smoke                            1   400     2     -b----       3.9
+ qvm-run --pass-io --nogui e2e-hostupd-smoke 'echo "in qube: $(hostname) kernel $(uname -r) xen ..."'
in qube: e2e-hostupd-smoke kernel 6.18.66-2.qubes.fc41.x86_64 xen 4.19.6 uptime 5.29s
+ qvm-shutdown --wait --timeout 120 e2e-hostupd-smoke
real	0m2.326s
+ qvm-remove -f e2e-hostupd-smoke
+ qvm-check e2e-hostupd-smoke
qvm-check: e2e-hostupd-smoke: non-existent!
leftover volumes: 0
```

Other checks after the reboot:

- **System state:** `systemctl is-system-running` is `running`, with no failed units.
- **Services:** qubesd, qubes-qmemman, qubes-db-dom0, xenstored, xenconsoled, qubes-qrexec-policy-daemon, lightdm, sshd and NetworkManager are active.
- **Journal errors:** only the firmware APIC ID and `intel_ish_ipc` lines, which the 10 Dec boot logged too.
- **rpm -V:** the xen packages show the same 7 lines as before the update. The new kernel shows only its generated files (initramfs mode, depmod's `modules.*.bin` timestamps), and the kept 6.18.64-1 kernel shows the same.
- **Storage:** no suspended device-mapper devices.

## How it was done

Host times below are perf2bm's clock, which runs 247.6 s behind UTC (see the last section). UTC times come from aws2.

1. **Waited for a quiet host** (02:17 to 03:44 host clock). EXP-U73 was running Whonix qubes and stepping dom0's clock, and SG11398 was running split-gpg tests. The update changes the default VM kernel and the split-gpg dom0 package, so it waited along with the reboot. EXP-U73 logged its CLEANUP END at 03:26, and RESUBMIT-V3-core-admin-client logged its last SWAP END at 03:36. The update started when no other lane's e2e- qube was running, LOCK was free and no other lane had a session to the host.
2. **03:44:20, LOCK and before record.** Took LOCK, wrote the START line, recorded the state above and repeated the dry run. It matched the 02:09 dry run: 4 installs, 9 upgrades, nothing removed.
3. **03:45:03 to 03:46:31, apply.** perf2bm has no UpdateVM (`qubes-prefs updatevm` is empty) and its qubes have no network, so `qubes-dom0-update` can't run there. The update used the same dnf5 command as the 10 Dec update (dnf history 1), plus qubes-dom0-update's template exclude, with signature checks on (`gpgcheck=1`). `dnf_rc=0`, and the `rpm -qa` diff shows only the packages in the table.

   ```
   dnf5 --setopt=reposdir=/etc/yum.repos.d --enablerepo=qubes-dom0-security-testing --setopt=fedora.skip_if_unavailable=True --setopt=updates.skip_if_unavailable=True --exclude='qubes-template-*' upgrade -y
   ```

4. **03:48:21, reboot.** Logged a NOTE line, ran `qvm-shutdown --all --wait` (rc 0) and scheduled the reboot for 03:48:30 host clock (03:52:38 UTC). The host stopped answering at 03:53:10 UTC and answered ssh again at 03:55:51 UTC, 193 s after the reboot was scheduled.
5. **After the reboot.** Took LOCK again at 03:52:03 host clock (the old holder died with the old boot), waited for boot to finish, recorded the state, ran the smoke test and set the GRUB default back. Released LOCK at 03:54:42 and wrote the END line.

## Boot configuration

- **Menu:** the top GRUB entry "Qubes, with Xen hypervisor" boots Xen 4.19.6-9 with Linux 6.18.66-2. The advanced submenu has Xen 4.19.6-9 with 6.18.66-2, 6.18.64-1 and 6.18.51-1.
- **Previous Xen kept:** xen-hypervisor -7 and -9 both install `/boot/xen-4.19.6.gz`, so the upgrade replaces the old hypervisor file. Before dnf ran, the -7 file was copied to `/boot/prev-xen-4.19.6-7.fc41.gz` (sha256 03dbf51f24df1985713a7d6512d1fe0ea58e15eddf806c044202ba97537530e9, build_id 0a1946dd...). `/boot/grub2/custom.cfg`, which grub.cfg sources through 41_custom, adds "Qubes, with previous Xen 4.19.6-7.fc41 and Linux 6.18.64-1.qubes.fc41.x86_64 (fallback)" (id `hostupd-prev-xen-4.19.6-7-linux-6.18.64-1`). Both files pass `grub2-script-check`.
- **Removing the fallback:** delete `/boot/grub2/custom.cfg` and `/boot/prev-xen-4.19.6-7.fc41.gz`.
- **Trial boot:** for the first boot the saved default was the fallback entry, and `next_entry` named the new top entry. After the boot, GRUB had cleared `next_entry` and reset `boot_success`, so it can write its environment on this host. A failed or reset first boot would have come back on the previous Xen and kernel.
- **Default now:** after the checks, `saved_entry` went back to what the packages wrote (`4852b0da0ea047a69554675a731e309f-6.18.66-2.qubes.fc41.x86_64`). That id matches no menu entry, so GRUB boots the first entry, the newest Xen and kernel, which is how the host booted before.
- **EFI:** the firmware's boot order starts with PXE (OVH netboot), which hands over to `\EFI\BOOT\BOOTX64.EFI`. That file is the same binary as `EFI/qubes/grubx64.efi` (sha256 b6cd9ebe..., unchanged), and it loads `/boot/grub2/grub.cfg`. The update replaced `EFI/qubes/xen.efi` and `xen-4.19.6.efi` with the -9 build, but they aren't on the boot path.
- **Space:** `/boot` is at 85% with 145 MB free after the new kernel.

## Things to know

- **No other lane's e2e- qube was running at the reboot.** It stopped four long-running qubes: default-dvm, fedora-44-xfce (running since 12 Dec), and the disposables disp2915 and disp5237 from 12 Dec. Disposables are removed when they shut down. The user's desktop session came back through autologin.
- **perf2bm's dom0 clock is 247.6 s behind UTC.** aws and aws2 are NTP-synchronized and agree. dom0 runs no NTP client (`timedatectl`: not synchronized, NTP inactive), and the RTC holds the same slow time, so the offset survived the reboot. Every perf2bm time in SWAP.log, this lane's included, is about 4 minutes behind UTC. EXP-U73 stepped the dom0 clock during its test and reset it to a reference at 03:26. I didn't change the clock, because that's outside this brief.
- **perf3bm got read-only checks only.** It runs Xen 4.19.6-7 with dom0 kernel 6.18.66-2 and is the same board (MX33-BS1-V1, Xeon E-2386G, Intel X550), which is why the new dom0 kernel was expected to boot here.
- **Scripts and logs** stay on perf2bm in `/root/e2e/LAB-HOST-UPDATE-20261217/`, copied in `raw/` here.
- **No public items.** This lane prepared no proof-for-publish folder and no queue items.

## Files

`raw/` holds:

- `phase1a-out.txt`: before record and final dry run, under LOCK
- `phase1b-full.log`: apply, package diff, GRUB and EFI checks
- `phase1c-out.txt`: reboot step
- `phase2-out.txt`: after record
- `smoke-out.txt`: smoke test
- `finalize-out.txt`: GRUB default and rpm -V
- `end-out.txt`: lock release and SWAP.log lines
- `dryrun2.txt`: 02:09 dry run
- `pre2.txt`: GRUB tool, scriptlet and changelog checks

## Models

Claude Opus 5.5 (`anthropic/claude-opus-5-5`) did every step: host survey, update, reboot, verification and this summary. All 261 assistant messages in the lane transcript came from that model, and no refusal fallback answered.
