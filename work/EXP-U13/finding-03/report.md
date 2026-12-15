# EXP-U13-03: `qubes-split-dm-crypt` `qvm-block-split` Screen-Scrapes `qvm-block list`, Hangs on Multi-VM `--ro` Detach, and Leaks Running DisposableVMs With Keyfiles on Aborted Unlock

`dom0/bin/qvm-block-split` parses human-formatted `qvm-block list` output with `sed`/`grep` instead of querying `qubesadmin`, fails to verify that the VM returned during `detach` is actually a `dm-device-disp*` `DispVM` (causing `detach` on a directly-attached persistent AppVM exposing a `split-dm-crypt` mapper to invoke root `Unmap` and `qvm-kill` the AppVM), hangs infinitely in `split-dm-crypt.Unmap` when a `--ro` device is attached to two or more VMs, refuses to detach an unmapped `dm-device-disp*`, and leaves both `HEADER_DISP` (with the copied `--key-file` in `/run/split-dm-crypt/keyfile` RAM) and `DEV_DISP` running whenever passphrase entry or `CheckDeviceUnparsed` fails.

- **Suggested title suffix:** `[bug:low]`
- **Component:** `rustybird/qubes-split-dm-crypt` (`cd18d4232742de016c8f4bd89a6171192b247479`)
- **Affected configuration:** Opt-in (systems with community `rustybird/qubes-split-dm-crypt` installed in `dom0` and DispVM template)
- **Attacker -> Victim / Boundary:** Reliability / defense-in-depth hardening in `dom0` helper (`qvm-block-split` -> persistent AppVMs / lingering `dm-header-disp*` RAM holding `--key-file`)
- **Evidence tier:** Executable `dom0` harness matching Qubes OS 4.3.2 `BlockDevice._sanitize`, `DeviceInfo.description`, `qubesadmin`, and `util-linux` `column -t` + `bash -n` + `shellcheck`

## Root Cause

1. **`qvm-block list` screen-scraping & missing `DispVM` check (`dom0/bin/qvm-block-split:76-80, 89, 183-187, 210-238`):**
   - `qvm_block_list_device_attached_vm()` interpolates `$1` unescaped into `sed -e "/^$1 .*)$/!d" -e 's/ *([^()]\+)$//' -e 's/.* //'` and only strips the last `(...)` option group.
   - When `dm_dev` is attached `--ro` to two VMs, `qvm-block list` formats `USED BY` as `vm1 (read-only=yes, frontend-dev=xvdi), vm2 (read-only=yes, frontend-dev=xvdi)`. `qvm_block_list_device_attached_vm` extracts only `vm2`, leaves `vm1` attached, and then `split-dm-crypt.Unmap` loops `while [[ -e /dev/mapper/$MAP_NAME ]]; do dmsetup remove "$MAP_NAME" || sleep 1; done` indefinitely.
   - `double_detach()` does not check that `dev_disp` matches `^dm-device-disp[0-9]+$` with `klass == DispVM`, and exits early with `could not find dm device` if `dm_dev` was never mapped.
2. **Missing error cleanup traps (`dom0/bin/qvm-block-split:94-118, 150-181`):**
   - `header_disp()` only runs `qvm-kill "$HEADER_DISP"` after `"$@"` returns `0`. Under `set -e`, a mistyped passphrase, `Ctrl-C`, or failed `CheckDeviceUnparsed` exits immediately after `transfer_keyfile` has streamed the `--key-file` (potentially from `dom0`) into `HEADER_DISP:/run/split-dm-crypt/keyfile`, leaving both `HEADER_DISP` and `DEV_DISP` running.

## Minimal Fix

- Query block device exposure and attachments directly through `qubesadmin.Qubes()` (`get_exposed_devices` / `get_attached_devices`, with fallback to `available` / `attached`), returning all attached frontends one per line.
- In `double_detach()`, verify `dev_disp` matches `^dm-device-disp[0-9]+$` with `qvm-prefs "$dev_disp" klass == DispVM`, iterate over all attached `dest_vm`s when detaching `dm_dev`, and still detach `$BLOCK_DEV` and stop `$dev_disp` if no mapped `dm_dev` is present.
- Install an `EXIT` trap tracking `CLEANUP_HEADER_DISP` and `CLEANUP_DEV_DISP` so aborted `attach` / header operations always kill `HEADER_DISP` and detach + kill `DEV_DISP`.

## Verification (`pre-fix FAIL -> post-fix PASS`)

```text
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f03.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-split-dm-crypt
[Case 1a: detach against directly-attached persistent AppVM] rc=0 persistent_appvm_killed=True
[Case 1b: detach recovery of unmapped dm-device-disp] rc=1 dispvm_still_stranded=True
[Case 2: multi-VM --ro detach] rc=-1 hung_or_left_attached=True
[Case 3: aborted unlock cleanup] rc=1 leaked_dispvms=['dm-device-disp266', 'dm-header-disp4962'] leaked_keyfile_in_ram=['dm-header-disp4962']
[Case 4: regression attach + detach] rc_attach=0 rc_detach=0 PASS=True
OVERALL: FAIL (Case 1a, Case 1b, Case 2, Case 3)
(exit=1)
$ git -C /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-split-dm-crypt apply --check /srv/qubes-lab/runs/completion-20261212/EXP-U13/f03.patch
(exit=0)
$ bash -n /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f03/dom0/bin/qvm-block-split && shellcheck -e SC1090,SC2064 /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f03/dom0/bin/qvm-block-split
(exit=0)
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f03.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f03
[Case 1a: detach against directly-attached persistent AppVM] rc=1 persistent_appvm_killed=False
[Case 1b: detach recovery of unmapped dm-device-disp] rc=0 dispvm_still_stranded=False
[Case 2: multi-VM --ro detach] rc=0 hung_or_left_attached=False
[Case 3: aborted unlock cleanup] rc=1 leaked_dispvms=[] leaked_keyfile_in_ram=[]
[Case 4: regression attach + detach] rc_attach=0 rc_detach=0 PASS=True
OVERALL: PASS (all 3 spoofing/hang/leak bugs fixed & regression clean)
(exit=0)
```
