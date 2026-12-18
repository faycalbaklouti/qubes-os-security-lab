# Fact sheet: Arch Linux template updates fail with xorg-server 26.1.0-4

Target: a new issue on QubesOS/qubes-issues, Bug report (Markdown template), six headings exactly:
`### Qubes OS release`, `### Brief summary`, `### Steps to reproduce`, `### Expected behavior`, `### Actual behavior`, `### Additional information`.

Title (decided in the plan round; the tag is provisional until the priority judge answers):
Arch Linux template updates fail with xorg-server 26.1.0-4 [bug:mid]

## Release

R4.3. Package: qubes-vm-gui 4.3.21-1 (the version in the R4.3 repository and in an up-to-date template). Template: archlinux 4.3.0-202608190001 from qubes-templates-community-testing.

## What breaks, for whom, since when

- In the Arch Linux template, `sudo pacman -Syu` stops before it installs anything, and so does the Qubes updater, which runs the same pacman command in the template. The template gets no updates at all until this is fixed.
- It started on 18 Dec 2026, when Arch's stable `[extra]` repository got xorg-server 26.1.0-4. Every R4.3 user of the Arch Linux template who updates it hits it.
- The template keeps working as before (the GUI works), because pacman refuses the whole update.

## Steps (tested commands)

1. In dom0: `qvm-template --enablerepo=qubes-templates-community-testing install archlinux`
2. In the archlinux template: `sudo pacman -Syu`

## Expected

The upgrade completes.

## Actual, exact output

A freshly installed template (it still has qubes-vm-gui 4.3.19-1, and pacman tries to upgrade it to 4.3.21-1 in the same run) prints:

```
error: failed to prepare transaction (could not satisfy dependencies)
:: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
```

A template that was up to date before 18 Dec (qubes-vm-gui 4.3.21-1 already installed), as mine was, prints:

```
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
error: failed to prepare transaction (could not satisfy dependencies)
```

The Qubes updater (`qubes-vm-update --targets archlinux --force-update`) prints the same three lines and exits with status 24.

## Cause

- On `release4.3`, `archlinux/PKGBUILD.in` makes qubes-vm-gui require `X-ABI-VIDEODRV_VERSION<=25.2`, `X-ABI-XINPUT_VERSION<=24.4` and `X-ABI-EXTENSION_VERSION=10.0`:
  https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68
- xorg-server 26.1.0-4 provides `X-ABI-VIDEODRV_VERSION=28.0`, `X-ABI-XINPUT_VERSION=26.0` and `X-ABI-EXTENSION_VERSION=11.0`.
- New dependency lines alone are not enough: the Xorg modules in qubes-vm-gui must be rebuilt. When I forced the upgrade on a throwaway copy (`pacman -Udd` of xorg-server, xorg-server-common and xf86-input-libinput from 18 Dec), Xorg rejected both old modules, found no screens and exited, and the qube had no GUI (qubes-gui-agent failed). Decisive lines:
  `(EE) dummyqbs: module ABI major version (25) doesn't match the server's version (28)`
  `(EE) qubes: module ABI major version (24) doesn't match the server's version (26)`

## Fix

- QubesOS/qubes-gui-agent-linux#282 (open, targets `main`) derives the three dependencies from `xorg-server.pc` at build time and requires an exact match.
- #282's description says Arch still had to correct xorg-server's provides; Arch did that in 26.1.0-2 ("dynamically define ABI provides", 18 Dec), and 26.1.0-4's provides (28.0, 26.0, 11.0) are the values in its own `xorg-server.pc`. So the exact dependencies #282 generates match what pacman sees.
- It cherry-picks cleanly onto `release4.3`.
- Built from `release4.3` plus #282 against xorg-server-devel 26.1.0-4, with the builder's own archive and PKGBUILD scripts and makepkg in a clean Arch container, the package requires `=28.0`, `=26.0` and `=11.0`. No compiler warning or error in the Xorg driver directories. #282's own head (4.4.2) builds the same way with the same dependencies.
- Installed in a copy of the template (offered as an update next to the R4.3 repository), `sudo pacman -Syu` completed and installed xorg-server 26.1.0-4, and after a restart Xorg 26.1 loaded both modules (dummyqbs: video driver ABI 28.0, qubes: input driver ABI 26.0) with no ABI error.
- GUI result: after a restart, a terminal and xev opened and drew on the dom0 screen, and keyboard, mouse, resize and clipboard (copy out with Ctrl+Shift+C, paste in with Ctrl+Shift+V) worked.
- No source change was needed. So R4.3 users need #282 on `release4.3` and a rebuilt qubes-vm-gui in the R4.3 repository.

## Interim workaround (a temporary partial upgrade, tested on 18 Dec)

- Add `IgnorePkg = xorg-server xorg-server-common xf86-input-libinput` under `[options]` in the template's `/etc/pacman.conf`.
- Then `sudo pacman -Syu` and the Qubes updater update everything else (exit status 0) and print `ignoring package upgrade` for the three packages. After a restart, the template's Xorg 21.1.26 loaded both Qubes modules and apps started.
- What it holds back: xorg-server and xorg-server-common stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1; they get no fixes while the line is there.
- Why three packages: holding only xorg-server and xorg-server-common fails, because xf86-input-libinput 1.5.0-3 conflicts with the old server: `:: xf86-input-libinput-1.5.0-3 and xorg-server-21.1.26-1 are in conflict (X-ABI-XINPUT_VERSION<26)` and `error: unresolvable package conflicts detected`.
- When to remove it: once a qubes-vm-gui built for the new ABI is in the R4.3 repository; then remove the line and run a full `sudo pacman -Syu`.

## Tested (for a short "Tested" paragraph under Additional information, plus one fold with decisive lines)

- Qubes OS 4.3.2 on real hardware (not nested), archlinux template 4.3.0-202608190001, first updated to Arch's 17 Dec repositories (the reporter's state: xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then `pacman -Syu` against the 18 Dec Arch repositories and the current R4.3 repository.
- The test qubes had no network on that machine, so pacman read a local copy of those repositories (the databases' checksums are on the proof page).
- Decisive lines for the fold (verbatim from the logs):

```
rebuilt qubes-vm-gui 4.3.21 (release4.3 + #282), sudo pacman -Syu:
Packages (9) libmediainfo-26.12-1  libzen-0.4.42-1  libzip-1.12.1-1  pipewire-qubes-4.3.21-1.1  qubes-vm-gui-4.3.21-1.1  tdb-1.4.16-1  xf86-input-libinput-1.5.0-3  xorg-server-26.1.0-4  xorg-server-common-26.1.0-4
/var/log/Xorg.0.log after a restart:
(II) Loading /usr/lib/xorg/modules/drivers/dummyqbs_drv.so
	ABI class: X.Org Video Driver, version 28.0
(II) Loading /usr/lib/xorg/modules/drivers/qubes_drv.so
	ABI class: X.Org XInput driver, version 26.0

unfixed qubes-vm-gui 4.3.21-1 forced onto xorg-server 26.1.0-4, /var/log/Xorg.0.log:
(EE) dummyqbs: module ABI major version (25) doesn't match the server's version (28)
(EE) qubes: module ABI major version (24) doesn't match the server's version (26)
(EE) no screens found

IgnorePkg = xorg-server xorg-server-common xf86-input-libinput, sudo pacman -Syu:
warning: xf86-input-libinput: ignoring package upgrade (1.5.0-1 => 1.5.0-3)
warning: xorg-server: ignoring package upgrade (21.1.26-1 => 26.1.0-4)
warning: xorg-server-common: ignoring package upgrade (21.1.26-1 => 26.1.0-4)
Packages (4) libmediainfo-26.12-1  libzen-0.4.42-1  libzip-1.12.1-1  tdb-1.4.16-1
```

- Proof page with all logs, versions and a screenshot: PROOF_URL (write this placeholder exactly; the publisher replaces it).

## Related

- QubesOS/qubes-issues#7048: the same break with xorg-server 21.1.1 in 2021.
- QubesOS/qubes-issues#6333: rebuilding Arch packages when key dependencies are updated.

## Disclosure (one sentence, last line)

Written with AI assistance: I hit the error on my own Arch Linux template, and Claude Opus 5.5 reproduced it on Qubes OS 4.3.2, built and tested #282 and the workaround, and wrote this report, which GPT 6.3 Astra reviewed.

## Leave out

The mirror method beyond the one clause, build container details, the two-package IgnorePkg trace (one line is enough), the xev and clipboard logs, the screenshot, the Qubes updater log beyond its exit status, how the bug was found, lab names, internal tool names, KSM.
