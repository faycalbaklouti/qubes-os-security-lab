# Finding 06: how-to-update.rst says `qubes-vm-update -T` has "the same effect" as the Qubes Update tool; unlike the tool, it restarts no service qubes

**Page:** `user/how-to-guides/how-to-update.rst`, section "Command-line interface" (QubesOS/qubes-doc `main` at `43dfee9c`, 2026-12-09).
**Tested on:** two nested Qubes OS 4.3.2 labs with `qubes-core-dom0-linux-4.3.26-1.fc41` (provides `qubes-vm-update`). Arm 1, the page's exact `qubes-vm-update -T`, ran on the private nested lab (dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-desktop-linux-manager-4.3.26` for the Qubes Update tool, template `fedora-44-xfce` with `sys-net` (app qube) and the disposables `sys-firewall` and `sys-usb` based on it). Arms B, P and R and the crash ran on the shared nested lab on a second KVM host (dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`) with a throwaway template clone and a throwaway service qube. Nested labs, KSM on at L0.

No security impact is claimed. The effect is that, after a command-line update, the network and USB qubes keep running the old template root (and any fix in it) until the next restart, while the page tells the reader the result is the same as with the Qubes Update tool.

## What the page says

"To update all updatable templates, in a dom0 terminal: `qubes-vm-update -T`" and then "Using either of these methods has the same effect as updating via the Qubes Update tool." (The methods are the Salt states `update.qubes-dom0`/`update.qubes-vm` and `qubes-dom0-update`/`qubes-vm-update`.)

## What the code does (installed packages, `logs/60-vmupdate-src.log`)

| Path | Restarts service qubes whose template was updated? |
|---|---|
| Qubes Update tool (`qui/updater/updater_settings.py`) | yes by default: `DEFAULT_RESTART_SERVICEVMS = True`, passed to the updater as `--apply-to-sys` |
| `qubes-vm-update -T` | no: `--no-apply` is the default ("DEFAULT. Do not restart/shutdown any AppVMs."); `--restart` (`--apply-to-sys`, `-r`) restarts them |
| Salt `update.qubes-vm` (`/srv/formulas/base/update-formula/update/qubes-vm.sls`) | no restart or shutdown step |

## Live run

Arm 1 installed the template's real pending Fedora updates. Arms B, P and R first make one update pending in a throwaway clone of `fedora-44-xfce` (they downgrade `tzdata`, so the template reports an available update), then run the command against that template only. A throwaway qube based on it, with the `servicevm` feature set, stands in for `sys-net`. Each arm records the service qubes' Xen domain IDs: a new ID means the qube was restarted.

| Arm | Command | Template update | `sys-net`, `sys-firewall`, `sys-usb` afterwards |
|---|---|---|---|
| 1: page as written (`logs/80-vmupdate.log`, ARM 1, about 12:27 UTC) | `qubes-vm-update -T` | `fedora-44-xfce (success): 100%`, rc=0 after 246 s | not restarted: still the domains created at boot (IDs 1, 5, 3 in `xl list` at 12:45), root `is_outdated=True` |
| B: page as written (`logs/87-vmupdate-restart-clean.log`) | `qubes-vm-update --targets <throwaway template>` | `tzdata 2026a -> 2026f`, rc=0 after 296 s | not restarted: domid 40 before and after, root `is_outdated=True` |
| P: patched page (`logs/87b-vmupdate-restart-clean.log`, ARM P) | `qubes-vm-update --targets <throwaway template> --restart` | `tzdata 2026a -> 2026f`, rc=0 after 199 s | restarted: domid 40 -> 53, root `is_outdated=False` |
| R: patch reverted (same log, ARM R) | `qubes-vm-update --targets <throwaway template>` | `tzdata 2026a -> 2026f`, rc=0 after 157 s | not restarted: domid 53 before and after, root `is_outdated=True` |

`--targets` replaced the page's `-T` on the shared lab so that no shared template or service qube was updated or restarted. Both options only choose the targets; `--restart` is the same option either way. Arm P of `87-vmupdate-restart-clean.log` never ran: the script tried to downgrade `tzdata` while `qubes-vm-update` was still shutting the template down, so it was stopped after arm B and continued as `87b`, which waits for the template to halt first.

Related crash, already reported as qubes-issues#9449 (open, filed on 4.2): adding `--no-progress` or `--quiet` to `--restart` makes `qubes-vm-update` exit with `KeyError: '<template>'` after the update, and nothing is restarted (`logs/84-vmupdate-isolated.log`, ARM 2, reproduced on `qubes-core-dom0-linux-4.3.26`). Without a progress bar, `MultipleUpdateMultipleProgressBar.feeding()` returns at once, so the status dict stays empty, and `apply_updates_to_appvm()` looks every updated template up in it (`vmupdate.py`, `template_statuses[vm.name]`; unchanged on upstream `main`). The patch recommends plain `--restart`, which arm P shows working; the crash stays with #9449.

## Fix

Patch `patch/0004-how-to-update-qubes-vm-update-restarts-nothing-unles.patch` (qubes-doc branch `vm-update-restart`, commit `b6927c1a`, author faycalbaklouti, unsigned), 3 lines changed: the example becomes `qubes-vm-update -T --restart`, one sentence says what `--restart` does, and the "same effect" sentence names the difference (the tool restarts updated service qubes by default; the Salt states and `qubes-vm-update` without `--restart` restart nothing) and points to the restart advice earlier on the page. Sphinx 8.1.3 builds it without new warnings (`lab/logs/sphinx-check.log`).

## Status

Tracker-only: functional documentation fix, no security impact claimed (user decision 14 Dec). Duplicate check (14 Dec): qubes-issues searches `"qubes-vm-update" restart` (181 results) and `"qubes-vm-update" "apply-to-sys"` (3) found nothing about the command line not restarting service qubes. qubes-doc PR #1416 (merged January 2025, "Add `qubes-vm-update` and new CLI update recommendation") added the `qubes-vm-update` recommendation to this section. Open qubes-doc PRs #1733, #1738, #1747 and #1765 mention `qubes-vm-update` but don't change this part.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
