# End-to-End Proof: freedomofpress/securedrop-workstation#2071

PR head tested: `9f77268572f429ade6700db11b90accdf7d8682e` (base: `b7f8edbd553f5f133546ec22c94fc290dfacb87e`)

## Environment

- Bare-metal Qubes OS 4.3.2 dom0 (`Xorg :0` XFCE desktop, `Xen 4.19.6`, kernel `6.18.64-1.qubes.fc41.x86_64`, KSM off)
- Installed packages built from base `b7f8edbd553f` and PR #2071 head `9f77268572f4`: `securedrop-dom0-manager-1.10.0~rc1-1.fc41.noarch` and `securedrop-workstation-dom0-config-1.10.0~rc1-1.fc41.noarch`
- `vault` AppVM (`fedora-44-xfce`, `zenity 4.2.2`, `udisks2` / `udisksctl` loop-mounted removable filesystems)

## Results

| Scenario (`securedrop-submission-key export --target usb`) | Stock (`b7f8edbd553f`) | PR #2071 (`9f77268572f4`) |
|---|---|---|
| Space-containing USB label `/run/media/user/USB DISK` selected in `[vault] Qubes` dialog | Rejected: `Selected folder is not on a USB drive: '/run/media/user/USB DISK'` (`EXIT_CODE=1`); nothing written | Exported `SecureDrop.asc` (`sha256` matches dom0 `sd-journalist.pub`), unmounted cleanly via `udisksctl`, printed `USB drive unmounted` (`EXIT_CODE=0`) |
| Non-ASCII UTF-8 USB label `/run/media/user/CLÉ` | ASCII decode stripped `É` (`CL`) | Exported `SecureDrop.asc` (`sha256` matches dom0 `sd-journalist.pub`) and unmounted cleanly (`EXIT_CODE=0`) |
| Standard no-space USB label `/run/media/user/USBDISK` | Exported `SecureDrop.asc`, then printed misleading `Failed to unmount drive` on successful `udisksctl unmount` | Exported `SecureDrop.asc` (`sha256` matches), unmounted cleanly, printed `USB drive unmounted` (`EXIT_CODE=0`) |
| Non-USB path `/home/user/Documents` | Rejected (`EXIT_CODE=1`) | Rejected: `Selected folder is not on a USB drive: /home/user/Documents` (`EXIT_CODE=1`) |

## Full-Screen Screenshots (dom0 `:0`)

- `shots/01-select-directory-dialog.png`: `[vault] Qubes` directory-selection dialog with `/run/media/user/USB DISK` selected
- `shots/02-before-stock-rejected.png`: Stock `securedrop-submission-key export --target usb` rejecting `'/run/media/user/USB DISK'` because `shlex.quote()` prepended `'` before `.startswith(("/media/", "/run/media/"))`
- `shots/03-after-pr2071-exported.png`: PR #2071 `securedrop-submission-key export --target usb` exporting `SecureDrop.asc` and printing `USB drive unmounted` (`EXIT_CODE=0`)

## Scope Not Covered

USB block devices inside `vault` were mounted via `udisksctl loop-setup` / `udisksctl mount` rather than passthrough from `sys-usb`, and `securedrop-submission-key export` to `sd-admin` (unchanged by this PR) was not exercised here.

## Raw Log

- `e2e-live-dom0-gui.log`
