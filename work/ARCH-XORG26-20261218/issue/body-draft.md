# Arch Linux template updates fail with xorg-server 26.1.0-4 [bug:mid]

### Qubes OS release

R4.3 (qubes-vm-gui 4.3.21-1, archlinux template 4.3.0-202608190001 from qubes-templates-community-testing)

### Brief summary

Since 18 Dec 2026, `sudo pacman -Syu` in the Arch Linux template stops before it installs anything. The Qubes updater runs the same pacman command, so it fails the same way. On that day Arch's `[extra]` repository got xorg-server 26.1.0-4, which provides newer X ABI versions than qubes-vm-gui accepts. The template still works, but it gets no updates at all.

### Steps to reproduce

1. In dom0: `qvm-template --enablerepo=qubes-templates-community-testing install archlinux`
2. In the archlinux template: `sudo pacman -Syu`

### Expected behavior

The upgrade completes.

### Actual behavior

pacman refuses the whole update:

```
error: failed to prepare transaction (could not satisfy dependencies)
:: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
```

Mine was a template that was up to date before 18 Dec, and it prints this instead:

```
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
error: failed to prepare transaction (could not satisfy dependencies)
```

The Qubes updater prints the same three lines and exits with status 24.

### Additional information

**Cause:** On `release4.3`, qubes-vm-gui requires `X-ABI-VIDEODRV_VERSION<=25.2`, `X-ABI-XINPUT_VERSION<=24.4` and `X-ABI-EXTENSION_VERSION=10.0` ([archlinux/PKGBUILD.in](https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68)). xorg-server 26.1.0-4 provides 28.0, 26.0 and 11.0. Changing the dependency lines is not enough. I forced the new server onto a throwaway copy of the template, and Xorg rejected both Qubes modules, so that qube had no GUI. The modules have to be rebuilt.

**Interim workaround:** In the template, add this line under `[options]` in `/etc/pacman.conf`:

```
IgnorePkg = xorg-server xorg-server-common xf86-input-libinput
```

After that, `sudo pacman -Syu` and the Qubes updater update everything else. This is a partial upgrade, so keep it temporary. It holds xorg-server and xorg-server-common at 21.1.26-1 and xf86-input-libinput at 1.5.0-1, and those three get no fixes while the line is there. xf86-input-libinput has to be held too, because 1.5.0-3 conflicts with the old server. Once a rebuilt qubes-vm-gui is in the R4.3 repository, remove the line and run a full `sudo pacman -Syu`.

**Fix:** QubesOS/qubes-gui-agent-linux#282 (open, targets `main`) derives the three dependencies from `xorg-server.pc` at build time and requires an exact match. Its description says Arch still had to correct xorg-server's provides. Arch did that in 26.1.0-2, so the versions #282 generates match what pacman sees. #282 cherry-picks cleanly onto `release4.3`, and I needed no other change. Built against xorg-server-devel 26.1.0-4, the package requires `=28.0`, `=26.0` and `=11.0`. So R4.3 needs #282 on `release4.3` and a rebuilt qubes-vm-gui in the R4.3 repository.

**Tested:** I tested on Qubes OS 4.3.2 on real hardware. First I updated the archlinux template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1). Then I ran `sudo pacman -Syu` against Arch's 18 Dec repositories and the current R4.3 repository. The test qubes had no network, so pacman read a local copy of those repositories. With the rebuilt package, the upgrade completed. After a restart, Xorg 26.1 loaded both Qubes modules, and a terminal opened with keyboard, mouse, resize and clipboard working. With the `IgnorePkg` line, the updater exited with status 0, and apps started after a restart. Full logs and versions: PROOF_URL

<details><summary>Decisive log lines</summary>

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

</details>

Related: #7048 is the same break with xorg-server 21.1.1 in 2021. #6333 is about rebuilding Arch packages when key dependencies are updated.

Written with AI assistance: I hit the error on my own Arch Linux template, and Claude Opus 5.5 reproduced it on Qubes OS 4.3.2, built and tested #282 and the workaround, and wrote this report, which GPT 6.3 Astra reviewed.
