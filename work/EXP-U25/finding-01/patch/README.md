# Patch for EXP-U25 finding 01 (qubes-dist-upgrade)

`0001-r4.3-build-the-LVM-devices-file-only-from-devices-R4.patch`, commit 03e8e445 on QubesOS/qubes-dist-upgrade `main` 2e5077735aab (release 4.2.5), author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned. One file, `scripts/qubes-dist-upgrade-r4.3.sh`, 23 lines added and 5 removed: a new `import_lvm_devices` function that runs `vgimportdevices --all` (or `lvmdevices --refresh --update` when no VG is found) with the R4.2 lvm2 default `global_filter`, unless the user set their own filter. Stage 5 calls it instead of the plain `vgimportdevices --all`, and stage 3 calls it once more right after the dom0 distro-sync.

The filter string is the default of the R4.2 `lvm2-2.03.09-6.fc37` package (the QSB-078 change). `vgimportdevices` applies the regex filter even when a devices file exists (lvm2 2.03.25 `tools/vgimportdevices.c`: "we skip filter-deviceid and use filter-regex"), so the filter decides what gets imported. `bash -n` passes; `shellcheck` reports no new warnings (`shellcheck-stock.txt`, `shellcheck-patched.txt`).

RPMs built in a `fedora:41` container on aws4 from the same tree (`build.sh`, `build.log`, `rpmbuild-*.log`):

| Package | sha256 |
|---|---|
| stock rebuild `qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm` | `4e87083acd3b007f58dbb0cdabc9e928a2454e5def6a130c2f14919416e256d2` |
| patched `qubes-dist-upgrade-4.2.5-1.1.u25.fc41.noarch.rpm` | `72ae8557b5eb97fd6de1831b4a119203647406a3272dbe7e942fc9e1cb5121f5` |

## End-to-end test (nested lab u25u2 on aws4, KSM on at L0)

Same starting point as the stock run on lab u25u: the R4.2.4 system installed from the signed ISO, with `ephemeral_volatile=True` on `vm-pool` and the sys-net payload that writes an LVM header (VG `u25_guestvg`) onto its own `/dev/xvdc` at every boot, standing in for a compromised sys-net. Commands (`raw/logs-gen/U2-01-prep.sh`, `U2-02`, `raw/bin/U2-06.sh`): install `xinput` (a dependency that `qubes-dom0-update qubes-dist-upgrade` normally pulls in; the first `rpm -U` in `U2-01` failed on it) and `rpm -U` the patched package; `qubes-dist-upgrade --releasever=4.3 --release-upgrade --dist-upgrade --keep-running sys-net --assumeyes`; reboot; `rpm -U` the patched package again (stage 3's distro-sync replaces it with the R4.3 repository build); `qubes-dist-upgrade --releasever=4.3 --all-post-reboot --assumeyes`; reboot. The stock run ran the same stage 4-6 command (`raw/logs/B-11-stock-upgrade-output.txt`). Differences: the stock run also ran stage 1 (updates within R4.2, which do not touch the LVM setup); `--keep-running sys-net` changes nothing on a default system, where sys-net is the UpdateVM's network qube and stays running anyway.

| Point in the upgrade | Stock 4.2.5 (lab u25u) | Patched (lab u25u2) |
|---|---|---|
| Right after stage 3, devices file | none (`B-04a`) | created by the new stage 3 step: "Added 1 devices to devices file.", LUKS PV only (`U2-03`) |
| First R4.3 boot, before stage 5: devices file / dom0 `pvs` / qubesd's `lvs` command | none / sys-net's VG listed / returns sys-net's LV (`B-04c`) | LUKS PV only / only `qubes_dom0` / nothing outside `qubes_dom0` (`U2-05`) |
| Stage 5 output | "Added 2 devices to devices file." (`B-11`) | "Please remove the lvm.conf global_filter, it is ignored with the devices file." then "Added 1 devices to devices file." (`U2-07`) |
| Devices file after stage 5 | LUKS PV plus `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` (`B-05a`) | LUKS PV only; `pvs --devicesfile ''` shows what it hides: sys-net's VG (`U2-07`) |
| After the final reboot | sys-net's VG listed (`B-05d`) | devices file unchanged (LUKS PV only); sys-net wrote its header again at boot; `pvs`/`vgs` list only `qubes_dom0` (`U2-10`) |
| Upgrade exit status | stage 2-3 rc=0, stage 4-6 rc=0 | stage 2-3 rc=0 (`U2-03`), stage 4-6 rc=0 (`U2-07`) |

The "Please remove the lvm.conf global_filter" line comes from the `vgs` check in `import_lvm_devices` when a devices file already exists (`U2-07b-global-filter-note.txt`); it is cosmetic. Passing `--devicesfile ""` to that `vgs` call would silence it and make the check list exactly what the import adds; that variant was not built or tested.

In the patched run, stage 3 installed `kernel-modules-6.18.64` but not the `kernel-6.18.64` package itself (not investigated; the stage 3 log also shows mirror timeouts in the nested lab, and stage 1 was skipped), so dom0 kept booting the R4.2 kernel 6.6.77 (`U2-10`), while the stock lab booted 6.18.64 (`B-08`). The LVM results depend on the lvm2 2.03.25 userspace, which both labs ran.

The patched run's template upgrade printed "Error: Command `qrexec-client-vm dom0 qubes.FeaturesRequest` returned exit code 1" once inside the template's dnf transaction, which still completed; the stock run did not show it. The patch does not touch stage 4.

## Normal use after the patched upgrade (`U2-08`, `U2-08d`)

After the final reboot, with sys-net, sys-firewall and sys-usb running: the thin pool and qube volumes are listed by `lvs`; a new qube in `vm-pool` was created, started, ran a command (`REGR-OK`, `/rw` mounted) and shut down, all rc=0; `qvm-backup` of a new qube rc=0 and `qvm-backup-restore --verify-only` of that backup rc=0; `qvm-remove` rc=0; `qvm-block list` works; the template's features were synchronised (`os-version 41`); no lvm messages in qubesd's journal. `U2-08c` is a failed first verify attempt (it passed `-y`, which `qvm-backup-restore` does not accept, and its cleanup deleted that backup); `U2-08d` redid it. Not tested: an R4.2 install with a user-set `global_filter`, an R4.2 Btrfs install, UEFI, real hardware.
