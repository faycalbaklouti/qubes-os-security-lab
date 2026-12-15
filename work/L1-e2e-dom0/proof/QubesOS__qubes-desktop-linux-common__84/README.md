# QubesOS/qubes-desktop-linux-common#84: end-to-end test

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84 ("appmenus: keep appicons_create() inside the icons
directory"), head `4f6747816a511fc951525b961ac4b08a62550314`, base `main`. Tested 2026-12-12 11:00 UTC.

Evidence tier: live, bare metal. Packages: `main` `992d022c` (merge base) before, PR head after, both built as RPMs
(qubes-desktop-linux-common + qubes-menus) and installed on a Qubes OS 4.3.2 dom0. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce. Installed stock qubes-desktop-linux-common 4.3.1.

## What was run (in dom0, as the desktop user for `qvm-appmenus`)

```
qvm-prefs e2e-l1-mgmt label blue; qvm-prefs e2e-l1-a label red
qvm-appmenus --update --force e2e-l1-mgmt          # victim icons, blue
qvm-features e2e-l1-a menu-items "thunar.desktop ../../e2e-l1-mgmt/apps.icons/org.mozilla.firefox.desktop"
qvm-appmenus --update e2e-l1-a
```

| | main `992d022c` | PR head `4f674781` |
|---|---|---|
| `e2e-l1-mgmt/apps.icons/org.mozilla.firefox.png` after updating `e2e-l1-a` | overwritten: sha256 `df1fc4a9...` -> `6e9b1ec2...`, centre pixel blue (68,147,249) -> red (250,51,51) | unchanged (`df1fc4a9...`, blue) |
| icons written for `e2e-l1-a` | `thunar.png` | `thunar.png` |
| regression: `menu-items` = `thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop` | all three icons created | all three icons created |

Screenshots (full-screen captures of the dom0 display, Thunar in dom0 opened on the victim qube's `apps.icons`
folder right after `qvm-appmenus --update e2e-l1-a`): `screenshots/before-victim-icons-fullscreen.png` shows the
Firefox icon of the blue qube re-tinted red; `screenshots/after-victim-icons-fullscreen.png` shows it still blue.
Other test windows of the shared test machine are visible behind Thunar. The icon files themselves are in
`screenshots/*-run-victim-icon-file-*.png`.

Restore: signed 4.3.1 packages reinstalled, `rpm -V qubes-desktop-linux-common qubes-menus` clean, victim icons
regenerated, `menu-items` of `e2e-l1-a` unset.

## Not covered

A management qube setting `menu-items` through the Admin API was not used; dom0 set the feature (only dom0 or a
management qube can set it, as the PR says). The Qubes app menu itself was not opened; the screenshots show the icon
files the menu uses.

Files: `raw/run-d84.log`, `traces.md`, `screenshots/`.
