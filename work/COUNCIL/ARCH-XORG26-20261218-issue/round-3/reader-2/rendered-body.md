### Qubes OS release

R4.3 (qubes-vm-gui 4.3.21-1, archlinux template 4.3.0-202608190001 from qubes-templates-community-testing)

### Brief summary

Since 18 Dec 2026, pacman and the Qubes updater both stop before installing anything in the Arch Linux template. Arch added xorg-server 26.1.0-4 to `[extra]` that day. Its X ABIs exceed qubes-vm-gui's limits. The template still works.

### Steps to reproduce

1. In dom0: `qvm-template --enablerepo=qubes-templates-community-testing install archlinux`
2. In the archlinux template: `sudo pacman -Syu`

### Expected behavior

The upgrade completes.

### Actual behavior

On a fresh install:

```
error: failed to prepare transaction (could not satisfy dependencies)
:: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
```

A template up to date before 18 Dec prints this instead:

```
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: installing xorg-server (26.1.0-4) breaks dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
error: failed to prepare transaction (could not satisfy dependencies)
```

The Qubes updater prints the same three lines and exits with status 24.

### Additional information

On `release4.3`, qubes-vm-gui accepts only video driver ABI up to 25.2, input ABI up to 24.4 and extension ABI 10.0 ([archlinux/PKGBUILD.in](https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68)). xorg-server 26.1.0-4 provides 28.0, 26.0 and 11.0. Both Qubes modules need rebuilding. Forcing the upgrade on a throwaway copy left the qube without a GUI: Xorg rejected both modules.

For now, add this under `[options]` in the template's `/etc/pacman.conf`:

```
IgnorePkg = xorg-server xorg-server-common xf86-input-libinput
```

`sudo pacman -Syu` and the Qubes updater then update everything else. Keep this partial upgrade temporary. Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1. All three miss fixes while held. xf86-input-libinput 1.5.0-3 conflicts with the old server. Once a rebuilt qubes-vm-gui is in the R4.3 repository, remove the line and run a full `sudo pacman -Syu`.

QubesOS/qubes-gui-agent-linux#282 (open, targets `main`) derives the three dependencies from `xorg-server.pc` at build time and requires an exact match. Arch fixed xorg-server's ABI provides in 26.1.0-2, so the generated versions match what pacman sees. The PR cherry-picks cleanly onto `release4.3`. R4.3 needs that backport and a rebuilt qubes-vm-gui in its repository.

Tested on Qubes OS 4.3.2 on real hardware. I updated the template to Arch's 17 Dec packages (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `pacman -Syu` as root against Arch's 18 Dec repositories and the current R4.3 repository. The offline qubes used local repository copies. The upgrade succeeded with the rebuilt package. After a restart, Xorg 26.1 loaded both Qubes modules, and a terminal opened with keyboard, mouse, resize and clipboard working. With `IgnorePkg`, the updater exited with status 0 and a terminal opened after a restart. Full logs and versions: PROOF_URL

[collapsed: Decisive log lines]

Related: #7048 covers the same failure with xorg-server 21.1.1 in 2021. #6333 covers rebuilding Arch packages when key dependencies change.

Written with AI assistance: I hit the error on my own Arch Linux template, and Claude Opus 5.5 reproduced it on Qubes OS 4.3.2, built and tested the PR and the workaround, and wrote this report, which GPT 6.3 Astra reviewed.
