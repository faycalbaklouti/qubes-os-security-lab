# EXP-U23 Finding 02: Disposables of out-of-scope templates keep default `guivm-*` / `audiovm-*` protected tags (existing issue `QubesOS/qubes-issues#11371`)

## Summary

On shipped Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`), creating a disposable from a disposable template whose `guivm` or `audiovm` differs from the system default leaves the system-default protected tags (`guivm-sys-gui`, `audiovm-sys-audio`) attached alongside `guivm-dom0` and `audiovm-dom0`. Those stale tags survive `qubesd` restart (`domain-load`).

When `default_guivm=sys-gui` (using the shipped `qvm.sys-gui` formula with `admin-global-permissions: ro`) and `default_audiovm=sys-audio`, a disposable of an out-of-scope `dom0`-assigned template (`e2e-u23-out-dvm`, with `guivm=dom0` and `audiovm=dom0`) falls into `@tag:guivm-sys-gui` and `@tag:audiovm-sys-audio`. Through the real qrexec path, `sys-gui` (in `ro` mode) can list the disposable, inspect its properties, tags, and volumes, start it, and obtain an `admin.vm.volume.CloneFrom+private` token for it; `sys-audio` can list it and query `admin.vm.CurrentState` and `audiovm`. Both also receive its lifecycle events in `admin.Events` (`lab-dom0/events-scan.txt`, subjects `disp708` and `disp2842`).

## Duplicate status

Already reported and fixed in existing open submissions:
- Issue: `QubesOS/qubes-issues#11371` ("DispVM created from template with non-default guivm/audiovm keeps system-default protected tags [bug:mid]")
- PR: `QubesOS/qubes-core-admin#1014` ("ext: sync guivm/audiovm tags when cloning properties [bug:mid]"), already end-to-end verified on bare-metal Qubes OS 4.3.2.

Do not open a new issue or PR for this finding.

## Evidence (live nested Qubes OS 4.3.2 lab `u23`, stock 4.3.53)

Environment: private nested Qubes OS 4.3.2 lab `u23` on `aws3` (KVM, KSM on at L0), dom0 `boot_id=0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch`.

1. Tag and Admin API scope check (`poc/f02_check.sh`, log `poc/check-stock.log`):
   - Template `e2e-u23-out-dvm`: `guivm=dom0`, `audiovm=dom0`, `template_for_dispvms=True`, tags `audiovm-dom0 created-by-dom0 guivm-dom0`.
   - Named disposable created from it (`qvm-create -C DispVM -t e2e-u23-out-dvm -l red e2e-u23-ndisp`): `guivm=dom0`, `audiovm=dom0`, tags `audiovm-dom0 audiovm-sys-audio created-by-dom0 guivm-dom0 guivm-sys-gui` (unchanged after `systemctl restart qubesd`).
   - From `sys-gui` (`ro` policy): `admin.vm.property.Get+guivm`, `admin.vm.tag.List`, `admin.vm.volume.List`, `admin.vm.CurrentState`, `admin.vm.property.Get+audiovm` all succeeded (`0`), and `admin.vm.List` on `dom0` listed `e2e-u23-ndisp`.
   - From `sys-audio`: `admin.vm.CurrentState`, `admin.vm.property.Get+audiovm`, and `admin.vm.List` on `dom0` all succeeded on `e2e-u23-ndisp`; control `vault` (`guivm=dom0`, AppVM) was refused (`Request refused`).

2. Volume clone probe (`poc/f02_data.sh`, log `poc/data-path-stock.log`):
   - From `sys-gui` (`ro` policy): `admin.vm.Start` on `e2e-u23-ndisp` returned `0`, `admin.vm.volume.CloneFrom+private` returned a 32-byte clone token, and `admin.vm.volume.CloneTo+private` into `e2e-u23-in1` returned `0`.
   - However, reading `/home/user/u23-dvm-secret` inside `e2e-u23-in1` afterwards failed both during `f02_data.sh` (qrexec 120 s timeout) and on a later clean boot of `e2e-u23-in1` with `qrexec_timeout=600` (`No such file or directory`). We therefore do not claim private-volume data exfiltration from this run; only the demonstrated tag leak, `admin.vm.List`/`Events` exposure, `Start`, and `CloneFrom`/`CloneTo` RPC acceptance are claimed.

## Files

- `poc/f02_check.sh`, `poc/check-stock.log`
- `poc/f02_data.sh`, `poc/data-path-stock.log`
- `../lab-dom0/events-scan.txt` (unnamed disposables `disp708` and `disp2842` exposed in `admin.Events`)
