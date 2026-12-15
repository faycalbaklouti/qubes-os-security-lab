from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
DLC_BUILD = """# Packages built the way they ship: rpmbuild of rpm_spec/desktop-linux-common.spec.in in a Fedora 41
# container (the dom0 release). Check of the method: rebuilding tag v4.3.1 this way gives the same file
# digests as the signed qubes-desktop-linux-common-4.3.1-1.fc41 from yum.qubes-os.org (except .pyc/docs).
# main's spec has no dependency change against 4.3.1, so the main packages install on a 4.3.2 dom0 as is.
before: main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1 (PR merge base)
  qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm  sha256 08b0c52f6a09055f343c1c24e95f73afa9fdba867737611de2c6122f0e4fa764
  qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm                 sha256 0a7192e7c4a96789a625f49891fdd1cb740c99050e253171f7908ab128763ec7
after:  PR head %s
%s
restore: signed qubes-desktop-linux-common-4.3.1-1.fc41 (sha256 037cfcf6...cc4) and qubes-menus-4.3.1-1.fc41 (sha256 17d7da0b...8ee)
# each arm: rpm -Uvh --oldpackage --replacepkgs <both rpms>; systemctl restart qubesd (loads the appmenus extension)
"""
readme = f"""# QubesOS/qubes-desktop-linux-common#84: end-to-end test

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84 ("appmenus: keep appicons_create() inside the icons
directory"), head `4f6747816a511fc951525b961ac4b08a62550314`, base `main`. Tested 2026-12-12 11:00 UTC.

Evidence tier: live, bare metal. Packages: `main` `992d022c` (merge base) before, PR head after, both built as RPMs
(qubes-desktop-linux-common + qubes-menus) and installed on a Qubes OS 4.3.2 dom0. KSM: off in dom0.

Environment: {ENV} Installed stock qubes-desktop-linux-common 4.3.1.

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
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with `main` `992d022c` (merge base) and this PR's head `4f674781` built as RPMs. With `menu-items` set to `thunar.desktop ../../e2e-l1-mgmt/apps.icons/org.mozilla.firefox.desktop` on a red qube, `qvm-appmenus --update` re-tinted the blue qube's Firefox icon red before; with this PR that icon stays unchanged and only `thunar.png` is written. Normal `menu-items` still get all their icons. Full-screen screenshots, raw log and traces: <PROOF_URL>"""
S = RAW + "shots/d84/"
write("sd84", dict(dir="QubesOS__qubes-desktop-linux-common__84", logs=[RAW + "logs/run-d84.log"], readme=readme, tested=tested,
      build=DLC_BUILD % ("4f6747816a511fc951525b961ac4b08a62550314",
                         "  qubes-desktop-linux-common-4.4.0-1.l1dlcpr84.fc41.noarch.rpm  sha256 2c81c61e373d35622aa1ca727a55e8b2c0270956a2df2a541281cf0b00ddb5fc\n  qubes-menus-4.4.0-1.l1dlcpr84.fc41.noarch.rpm                 sha256 e33786b9f52cc79e6f2203eb9d62070b0ccf4f53c09e9ba250d7a8a1add1f155"),
      files=[[S + f, "screenshots/" + f] for f in ("before-victim-icons-fullscreen.png", "after-victim-icons-fullscreen.png",
             "before-run-victim-icon-file-before-update.png", "before-run-victim-icon-file-after-update.png",
             "after-run-victim-icon-file-before-update.png", "after-run-victim-icon-file-after-update.png")]))
