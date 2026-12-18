# qubes-desktop-linux-common#84: with the PR, a menu update no longer overwrote another qube's icon

Updating the app menus of one qube overwrote an app icon of another qube when the first qube's menu list held a path with "../". With the PR, the other qube's icon stayed unchanged. Normal menu entries got their icons with both builds. Both builds ran as RPMs in dom0 of a bare-metal Qubes OS 4.3.2 system. The raw log is [`raw/run-d84.log`](raw/run-d84.log).

Only dom0 or a management qube can set the `menu-items` feature, as the PR says, so this is hardening and not a security issue. The issue for it, [QubesOS/qubes-issues#11324](https://github.com/QubesOS/qubes-issues/issues/11324), was closed as not planned.

Pull request: [QubesOS/qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84), open on 18 December 2026. This page covers head `4f674781`. The pull request now has head `8a49dd0f`, with the fix and its unit test in two commits. That branch has its own record: [QubesOS__qubes-desktop-linux-common__84-revision](../QubesOS__qubes-desktop-linux-common__84-revision/README.md).

## Result

The red qube gets a crafted `menu-items` that points into the icon folder of the victim, the blue qube.

| | main `992d022c` | PR head `4f674781` |
|---|---|---|
| the victim's Firefox icon after the red qube's menus are updated | turned red | still blue |
| icons written for the red qube | `thunar.png` | `thunar.png` |
| normal use: three `menu-items` entries (listed below) | all three icons created | all three icons created |

The icon file is `apps.icons/org.mozilla.firefox.png` of the victim. On `main` the file was overwritten: its sha256 went from `df1fc4a9...` to `6e9b1ec2...`, and its centre pixel from blue (68,147,249) to red (250,51,51). With the PR it stayed `df1fc4a9...`, blue.

The victim's icon after the update, on `main` and then with the PR, from `raw/run-d84.log`:

```text
[11:00:14] [before] victim icon after: 6e9b1ec20c2f1c44 pixel(128,128)=(250, 51, 51, 255) OVERWRITTEN
[...]
[11:00:32] [after] victim icon after: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
```

The regression check set `menu-items` to `thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop`.

The full-screen captures show Thunar in dom0, open on the `apps.icons` folder of the victim just after the red qube's menu update. [`screenshots/before-victim-icons-fullscreen.png`](screenshots/before-victim-icons-fullscreen.png) shows the Firefox icon of the blue qube re-tinted red. [`screenshots/after-victim-icons-fullscreen.png`](screenshots/after-victim-icons-fullscreen.png) shows it still blue. Other test windows of the shared test machine are visible behind and over Thunar. The icon files themselves are in `screenshots/*-run-victim-icon-file-*.png`.

## How the test was run

In dom0, as the desktop user for `qvm-appmenus`:

```sh
qvm-prefs e2e-l1-mgmt label blue; qvm-prefs e2e-l1-a label red
qvm-appmenus --update --force e2e-l1-mgmt          # victim icons, blue
qvm-features e2e-l1-a menu-items "thunar.desktop ../../e2e-l1-mgmt/apps.icons/org.mozilla.firefox.desktop"
qvm-appmenus --update e2e-l1-a
```

Both builds are RPMs of qubes-desktop-linux-common and qubes-menus: `main` `992d022c` (the merge base) before, and the PR head after. Each was installed in dom0. The run was on 2026-12-12 at 11:00 UTC.

Restore: signed 4.3.1 packages reinstalled, `rpm -V qubes-desktop-linux-common qubes-menus` clean, victim icons regenerated, `menu-items` of the red qube unset.

## What was tested

- PR head `4f6747816a511fc951525b961ac4b08a62550314`, base `main`.

## Environment

- Bare-metal Qubes OS 4.3.2 test machine: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB.
- dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15. Installed stock qubes-desktop-linux-common 4.3.1.
- Test qubes based on fedora-44-xfce.
- KSM was off in dom0. No result here is a timing or memory figure.

## Not covered

- dom0 set `menu-items`, rather than a management qube through the Admin API.
- The Qubes app menu itself was not opened. The screenshots show the icon files the menu uses.

## Files

- [`raw/run-d84.log`](raw/run-d84.log): the whole run, with the icon hashes and pixels before and after.
- [`screenshots/`](screenshots/): the two full-screen captures and the four icon files.
- [`traces.md`](traces.md) and [`traces/`](traces/): the build, the setup with versions and stock file hashes, the two runs and the restore, in folded blocks and as files.
- [`tested-paragraph.md`](tested-paragraph.md): the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
