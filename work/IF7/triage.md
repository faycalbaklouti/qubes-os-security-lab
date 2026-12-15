# IF7 Triage — Storage, Backup & Disposables (2026-12-12)

Searched open, unassigned, non-enhancement `QubesOS/qubes-issues` across all open `C: core` (396), `C: storage` (73), `affects-4.3` (588), `diagnosed` (145), `help wanted` (136), and targeted `qvm-backup` / `qvm-pool` / `qvm-volume` / `file-reflink` / `lvm_thin` / `preloaded` queries.

## Selected & Claimed (max 2)
- `#8188` — **doable (claimed by IF7)**: `` `qvm-pool ls` crashes if it can't get info about some pool `` (marmarek; `qubes-core-admin-client`). Still broken on `main` and 4.3.2 (`qvm_pool.py` and `qvm_pool_legacy.py` do not catch per-pool `QubesException` when querying `pool.driver`).
- `#9855` — **doable (claimed by IF7)**: `zfs: volumes for disposable vms never get destroyed` (`qubes-core-admin`). Still broken on `main` and 4.3.2: `ZFSVolume.remove()` deletes child zvols but leaves the VM's parent dataset `{container}/{vm_name}` behind forever (explicit `# FIXME` at `qubes/storage/zfs.py:2317`), leaking thousands of `dispXXXX` datasets.

## Skipped / Obsolete / Being Worked On / Out of Scope
- `#10916` — **obsolete**: Disposable cleanup crashes with `RemoteVM` (`AttributeError: 'RemoteVM' object has no attribute 'devices'`). Already fixed on both `main` (`aa714dd8`) and `release4.3` (`6d331a8e`) on 2026-06-30.
- `#11121` — **being worked on**: `qmemman constantly tries to give memory to preloaded disposables`. Covered by open PR `qubes-core-admin#1006`.
- `#11084` — **being worked on**: `Unable to modify zfs pool option snap_on_start_forensics using qvm-pool set`. Covered by open PRs `qubes-core-admin#881` and `qubes-core-admin-client#501` (crass).
- `#10503` — **being worked on**: Adding disk space to a template without running it breaks AppVMs. Covered by open PR `qubes-core-agent-linux#694` (and outside core-admin).
- `#9657` — **being worked on**: Thunar move files to disposable deletes them. Open PRs `qubes-core-qrexec#250` and `qubes-core-admin#926`.
- `#7246` — **being worked on / design**: Empty applications list when restoring AppVMs from backup (`C: Qubes GUI tools`). Contributor (`hippalectryon-0`) asked maintainers on 2026-11-02 whether starting templates on restore is acceptable; awaiting design confirmation.
- `#9739`, `#8481`, `#9256`, `#9963`, `#8618`, `#10558`, `#8867`, `#4493` — **skip (already covered)**: Addressed by our open PRs `qubes-core-admin#1024`, `#1025`, `#1026`, `qubes-core-admin-client#545`, and diagnosis comments (tracked in lane R3).
- `#11372`, `#11383`, `#11399`, `#11401`, `#11402` — **skip**: Own issues / covered by brief exclusions.
- `#6475` — **skip (open PR / minor)**: `Cannot create qube named a_cmeta`. `P: minor`, rare corner case, and open PR `qubes-core-admin#409` ("Rename LVM volumes to something more reasonable") overlaps LV naming.
- `#4167` — **obsolete**: `qvm-tags not included in Qubes backups and not re-applied when restoring`. Tags are backed up in `qubes.xml` and restored in `qubesadmin/backup/restore.py:2186-2200` on 4.3/`main`.
- `#11109` — **skip (design decision)**: `qvm-volume info prints non-human readable timestamps`. Maintainer (`rustybird`) requested changing `admin.vm.volume.ListSnapshots` wire format and moving sorting into drivers — a cross-package API design decision.
- `#8519` — **skip (misunderstanding/UX)**: `qvm-volume list [--full] confusing behavior`. `--full` suppresses hiding repeated `(pool, vid)` entries across multiple VMs on a TTY; testing a single VM via process substitution (non-TTY) naturally produces identical output.
- `#10692` — **skip (dev typing cleanup)**: `[dev] Unsupported types in qvm_pool_legacy.py`. Static typing/LSP nit, not a user-facing bug.
- `#3964` — **skip (LVM metadata corruption / recovery)**: `Logical Volume "vm-sys-*-root-snap" already exists`. Comment 2026-11-01 confirms root cause is thin-pool metadata corruption (`Check of pool failed (status:64)`) requiring `lvconvert --repair`, not a simple core-admin bug.
- `#10132` — **skip (needs diagnosis / installer race)**: `Activation of logical volume ... is prohibited while logical volume ...tmeta is active` during openQA firstboot. Non-deterministic installer/LVM activation race without local reproducer.
- `#10443` — **skip (out of repo scope)**: `qubes.WaitForSession processes keep accumulating with preloaded DispVMs`. Root cause is in `qubes-core-qrexec` / `notification-proxy` (`wait-for-session=1`), already diagnosed in comment on 2026-12-10.
- `#10518` — **skip (out of repo scope / design)**: `disposable is preloaded even when Global Setting is unchecked` (`C: Qubes GUI tools`; maintainers discussing UX redesign).
- `#10754` — **skip (out of repo scope / needs repro)**: Device manager tray icon (`qui-devices`) not updating for newly created disposable templates; unable to diagnose from journalctl.
- `#10300` — **skip (needs diagnosis / console/terminal DSR)**: Control sequences (`^[[24;1R...`) preloaded into console login prompt; affects `qvm-console` / `xenconsoled` / terminal CPR interaction across all VMs.
- `#7693` — **skip (out of repo scope)**: `Opener VM shutdown no longer kills DisposableVM` (qrexec connection teardown in `qubes-core-qrexec`).
- `#9081` — **skip (out of repo scope / API design)**: `qrexec sometimes leaks disposable VMs` (`qrexec-client` / new qubesd RPC design discussed by DemiMarie).
- `#10013` — **skip (out of repo scope)**: `qvm-block ls polluted with zfs devices` (udev rules in `qubes-core-admin-linux`).
- `#9993` — **skip (needs diagnosis / ENOSPC/hardware)**: `zfs: AppVM storage corruption` under high memory pressure / space allocation.
- `#11055` — **skip (out of repo scope)**: `qubes-core-agent-linux` `eval`-based argument parsing in `qubes.Restore`/`qubes.Backup`.
- `#11295` — **skip (out of repo scope)**: Resize btrfs/xfs private volumes (`qubes-core-agent-linux` / `qubes-manager`).
- `#10506` — **skip (out of repo scope)**: Disabling VM swap via fstab (`qubes-core-agent-linux`).
- `#11017` — **skip (out of repo scope)**: `@dispvm:<template>` policy warning in policy editor (`qubes-core-qrexec` / GUI policy editor).
- `#9699` — **skip (hardware I/O error)**: USB drive sector read I/O error during backup restore.
- `#9452` — **skip (out of repo scope / xscreensaver)**: `qvm-backup freezes if xscreensaver launches mid-backup` (R4.2 `C: desktop-linux-xfce4`, no reproducer on 4.3).
- `#10168` — **skip (outside IF7 area)**: `tag-created-vm-with` and dotted VM names in `Tags.add` / `qvm-create` (general VM creation/tags, not storage/backup/disposables).
- `#9388` — **skip (libvirt/libxenlight)**: `virDomainShutdown() failed` intermittent shutdown failure.
