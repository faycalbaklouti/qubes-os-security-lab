# Lane IF4 Summary — Existing User-Reported Device Issue Fixes

Status: `done` (`/srv/qubes-lab/runs/completion-20261212/IF4/STATUS`)
Model used: `google/gemini-4-carbon` (all steps; zero policy refusals or model fallbacks).
No public GitHub, mailing-list, or Matrix posts were made directly by this lane; proofs were published to `faycalbaklouti/qubes-os-security-lab` via `publish_and_push.py` and two `new-pr` manifests were queued in `JUDGE-QUEUE/items/` for independent Opus 5.5 clarity/priority/code review and PGP signing.

## 1. Delivered Fixes (2 / 2 max)

### Fix 1: `QubesOS/qubes-issues#11120` — Concurrent `usb-import` `vhci_hcd` port race on multiple auto-attach USB devices
- **Target repo & branch**: `QubesOS/qubes-app-linux-usb-proxy` (`main` base `4591e95c053a7092b42cee2216739e1d217ac4e5`, unsigned commit `98e68d75d0d23095fd358c3d8e566dce2f115425` on `fix/usb-import-port-lock`; cherry-picks cleanly onto `release4.3`; zero merge conflicts with open PRs `#50`, `#59`, `#65`, `#66`).
- **Artifacts in lane dir**:
  - Patch: `/srv/qubes-lab/runs/completion-20261212/IF4/patches/0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch`
  - Bundle: `/srv/qubes-lab/runs/completion-20261212/IF4/bundles/fix1-11120.bundle`
  - Planned PR title & body: `/srv/qubes-lab/runs/completion-20261212/IF4/planned/fix1-11120-pr-title.txt`, `/srv/qubes-lab/runs/completion-20261212/IF4/planned/fix1-11120-pr-body.md`
  - Raw proof logs: `/srv/qubes-lab/runs/completion-20261212/IF4/proof/QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120/before-stock-4.3.6.log`, `after-patched-4.3.8.log`, `ci-unit-rpmbuild.log`, `README.md`
- **Before / After evidence (Qubes OS 4.3.2 nested lab `if4` on `aws4`, `boot_id` `45920d8d-511d-479c-9b85-4eda3c136e40`, KSM on at L0)**:
  - **Before** (`qubes-usb-proxy-4.3.6-1.fc44.noarch`, `before-stock-4.3.6.log`): 4 auto-assigned USB devices (`sys-usb:2-1`..`5-1`) failed in **3 / 4** VM boot cycles (`SUMMARY_BOOT_BEFORE: failed=3/4`, attaching `3/4`, `2/4`, `3/4` devices) and **2 / 8** concurrent `qvm-usb attach` rounds (`SUMMARY_CONC_BEFORE: failed=2/8`) with `qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_`.
  - **After** (built & installed `qubes-usb-proxy-4.3.8-1.fc44.noarch.rpm`, `after-patched-4.3.8.log`): **0 / 4** failed auto-attach VM boot cycles (`SUMMARY_BOOT_AFTER: failed=0/4`, `4/4` attached on every boot) and **0 / 8** failed concurrent attach rounds (`SUMMARY_CONC_AFTER: failed=0/8`), plus single attach/detach and non-blocking `flock -n /var/run/qubes/usb-import.lock` check while attached (`LOCK_RELEASED_WHILE_ATTACHED_OK`).
  - **CI checks** (`ci-unit-rpmbuild.log`): `TC_30_USBProxy_core3` 15 passed, `sh -n src/usb-import`, `black -l80 --check`, `mypy` clean.
- **Public proof permalink**: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f2f55291b284aacf3805eb8ee6db022c2ce42d7/proofs/QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120/README.md
- **Judge-queue manifest**: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF4-usb-proxy-port-lock-11120.json`

### Fix 2: `QubesOS/qubes-issues#10896` — Global Config Device Assignment missing-device blank/identical labels & false `Duplicate rules` error
- **Target repo & branch**: `QubesOS/qubes-desktop-linux-manager` (`main` base `364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2`, unsigned commit `4218b29d7c806ea2c3734dc97f1e4e87dfc65098` on `fix/missing-device-assignment-rules`; cherry-picks cleanly onto `v4.3.26` `04b471e4e88b9d8b88eb3fdbe2ce8f92afbc34ec` as `6e97cdca6fa4cc75e6fb20df0ac4e41f8e7de137`; zero merge conflicts with open PRs `#310`, `#333`, `#341`, `#361`, `#363`, `#365`, `#366`).
- **Artifacts in lane dir**:
  - Patch: `/srv/qubes-lab/runs/completion-20261212/IF4/patches/0001-global_config-distinguish-missing-device-assignment-.patch`
  - Bundle: `/srv/qubes-lab/runs/completion-20261212/IF4/bundles/fix2-10896.bundle`
  - Planned PR title & body: `/srv/qubes-lab/runs/completion-20261212/IF4/planned/fix2-10896-pr-title.txt`, `/srv/qubes-lab/runs/completion-20261212/IF4/planned/fix2-10896-pr-body.md`
  - Raw proof logs & full-screen `:0` PNGs: `/srv/qubes-lab/runs/completion-20261212/IF4/proof/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/before-setup.log`, `before-gui.log`, `before-duplicate-rules-error.png`, `rpm-install.log`, `after-setup.log`, `after-gui.log`, `after-three-rules-saved.png`, `regression.log`, `ci-unit-lint.log`, `README.md`
- **Before / After evidence (Qubes OS 4.3.2 dom0 `:0` on `if4`, KSM on at L0)**:
  - **Before** (`qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, `before-gui.log`, `before-duplicate-rules-error.png`): two unplugged `port="*"` USB rules (`1209:0001:SN1001:u030101` and `1209:0002:SN1002:u030101` on `work`) both rendered as `(sys-usb) ?******: unknown vendor unknown usb device `, and adding a 3rd rule (`1209:0003:SN1003:u030101`) produced `error_rows=2` and modal dialog `MODAL_DIALOG title='Duplicate rules'`.
  - **After** (built & installed `qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch.rpm`, `after-gui.log`, `after-three-rules-saved.png`, `regression.log`): unplugged rules display `(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ` and `(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) `, adding the 3rd distinct rule gives `error_rows=0, modal_dialogs=0` and `SAVED_TO_QUBESD=OK` (all 3 rules persisted), opening Edit on an unplugged `port="*"` rule shows `unknown_box` (`EDIT_UNPLUGGED_UNKNOWN_BOX_VISIBLE: True COMBO_SENSITIVE: False`), true duplicates still trigger `Duplicate rules` (`TRUE_DUPLICATE_SHOW_ERROR_CALLED: True`), and `qubes-widget@qui-devices.service` remains `active`.
  - **CI checks on `main`** (`ci-unit-lint.log`): 2 new unit tests fail on unmodified `main` and pass with the fix (`37 passed, 1 skipped` across `test_device_attachments.py` + `test_screenshots.py`), `black -l88 --check` clean, `pylint --rcfile=.pylintrc` `10.00/10`, `mypy` clean.
- **Public proof permalink**: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/README.md
- **Judge-queue manifest**: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF4-dlm-missing-device-rules-10896.json`

## 2. Triage & Open Items

- Full 22-issue triage table with decisions and reasons: `/srv/qubes-lab/runs/completion-20261212/IF4/triage.md`.
- Claimed issues recorded in `/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt`: `QubesOS/qubes-issues#11120` and `QubesOS/qubes-issues#10896`.
- Still open for future lanes (not taken due to the 2-fix lane cap or active upstream PR overlap):
  - `QubesOS/qubes-issues#9888` (`qvm-usb attach dom0` returns early in `on_device_attach_usb` for `vm.qid == 0` without raising, firing `device-attach:usb` and desynchronizing `qui-devices`; doable once our open `qubes-app-linux-usb-proxy` PRs `#65`, `#66`, and Fix 1 are reviewed).
  - `QubesOS/qubes-issues#11128` (`qvm-block attach -o frontend-dev=xvdP` validation; currently overlaps `@piotrbartman`'s active open PR `qubes-core-admin#840` in `qubes/ext/block.py`).
  - `QubesOS/qubes-issues#10902` (`qui-devices` `(blocked by policy)` on reattach; overlaps active open PR `qubes-desktop-linux-manager#341`).

## 3. Lab & Scratch Cleanup

- Private nested lab `if4` (`qemu.pid`, `/srv/e2e/if4`), `dom0-mux@if4`, container image `localhost/if4-ci:f41`, and `/srv/qubes-lab/runs/IF4` on `aws4` were stopped and deleted; shared `lab1` on `aws4` was verified healthy (`/srv/qubes-lab/runs/completion-20261212/IF4/aws4-cleanup.log`).
