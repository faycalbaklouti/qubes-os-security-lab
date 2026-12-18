# Arch Linux template: xorg-server 26.1.0-4 blocks updates until qubes-vm-gui is rebuilt

Since 18 Dec 2026, both pacman and the Qubes updater stop before installing anything in the Arch Linux template. qubes-vm-gui 4.3.21-1 accepts only the Xorg module ABIs of xorg-server 21.1 (video driver up to 25.2, input up to 24.4, extension exactly 10.0). Arch's xorg-server 26.1.0-4 provides 28.0, 26.0 and 11.0. The audit reported it as [QubesOS/qubes-issues#11425](https://github.com/QubesOS/qubes-issues/issues/11425) on 18 December 2026.

Tests on Qubes OS 4.3.2 covered the failure, [QubesOS/qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) rebuilt for R4.3, the old package forced onto the new X server and an interim workaround.

## Results

| Template state | What ran | Result |
|---|---|---|
| Up to date on 17 Dec: xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1 | `sudo pacman -Syu` against the 18 Dec repositories | Stops before installing anything: three `installing xorg-server (26.1.0-4) breaks dependency ... required by qubes-vm-gui` lines |
| Same | `qubes-vm-update --targets <template> --force-update` | Same three lines, exit status 24 |
| Template image as installed: qubes-vm-gui 4.3.19-1 | `sudo pacman -Syu` | Stops: three `unable to satisfy dependency ... required by qubes-vm-gui` lines |
| Up to date on 17 Dec, with qubes-vm-gui 4.3.21 rebuilt from `release4.3` plus #282 | `sudo pacman -Syu`, restart | Completes and installs xorg-server 26.1.0-4. Xorg 26.1 loads both Qubes modules: video driver ABI 28.0, input ABI 26.0. A terminal and an `xev` window open and draw. Keystrokes, a mouse click, a resize, and a clipboard copy and paste reach the qube |
| Up to date on 17 Dec, old qubes-vm-gui 4.3.21-1, xorg-server 26.1.0-4 forced in with `pacman -Udd` | restart | Xorg rejects both modules (`module ABI major version (25) doesn't match the server's version (28)`, and 24 against 26). It finds no screens and exits, and qubes-gui-agent fails, so the qube has no GUI |
| Up to date on 17 Dec, `IgnorePkg = xorg-server xorg-server-common` | `sudo pacman -Syu` | Fails: `xf86-input-libinput-1.5.0-3 and xorg-server-21.1.26-1 are in conflict (X-ABI-XINPUT_VERSION<26)` |
| Up to date on 17 Dec, `IgnorePkg = xorg-server xorg-server-common xf86-input-libinput` | `sudo pacman -Syu`, the Qubes updater, restart | Both complete and update the other four packages. The three held packages stay at 21.1.26-1 and 1.5.0-1. Xorg 21.1.26 loads both modules after a restart. A terminal opens and draws |

Changing the dependencies alone isn't enough. Both modules need rebuilding against the new Xorg. The packaging change in #282 sufficed without source changes.

![The whole dom0 screen during the GUI check: a terminal in the test qube with the rebuilt qubes-vm-gui shows xorg-server 26.1.0-4, qubes-vm-gui 4.3.21-1.1 and both Qubes modules loaded at ABI 28.0 and 26.0, with the xev window at the bottom right and the clipboard notification at the top right](screenshots/fix-screen.png)

 The test qube's terminal shows the installed versions and module lines from its Xorg log. The white `xev` window at bottom right recorded keyboard, mouse and resize events. At top right, dom0 reports the paste into the qube. The Whonix windows in the task bar belong to another test on the same machine. [The same check with the workaround](screenshots/ignorepkg-screen.png).

## How it was tested

Everything ran on Qubes OS 4.3.2 on real hardware, with the community archlinux template 4.3.0-202608190001 from `qubes-templates-community-testing`. Each test used a separate `qvm-clone` copy of the template. The test qubes had no network on this machine, so pacman read local copies of the repositories. Only the server lines in `/etc/pacman.d/mirrorlist` and the Qubes repository file changed to point at local copies. Each run restored the original lines. The 17 Dec update of the first copy used a temporary pacman configuration with the same repositories instead. pacman ran as root with `--noconfirm`, the non-interactive form of `sudo pacman -Syu` that the Qubes updater also uses. The failing runs stop before pacman asks anything.

 The 17 Dec state comes from the Arch archive of that day, where `[extra]` still had xorg-server 21.1.26-1, plus the R4.3 Qubes repository. Updating a template copy to 17 Dec took 345 packages: 315 upgrades and 30 new ones. The 18 Dec state comes from an Arch mirror last updated at 09:35 UTC that day, with xorg-server 26.1.0-4 and xf86-input-libinput 1.5.0-3, plus the same R4.3 repository. Every test in the table ran against it.

The rebuild used `release4.3` with #282 cherry-picked without conflicts. The build used the source archive and PKGBUILD scripts of qubes-builderv2 and its makepkg configuration, in a fresh Arch container with the R4.3 repositories enabled. It compiled both modules against xorg-server-devel 26.1.0-4 with no compiler warning or error in the Xorg driver directories. The package requires exactly ABI 28.0, 26.0 and 11.0, matching both `xorg-server.pc` and the installed xorg-server. Its release number is `1.1`, so pacman sees it as an update of 4.3.21-1. It was offered in a local repository listed before the R4.3 repository, unsigned. The head of #282 itself (4.4.2, on `main`) was built the same way against the devel repositories and gets the same three dependencies, but it was not installed.

The GUI check used the real dom0 screen and `xdotool` in dom0 to send input through the normal keyboard and mouse path.  `xev` in the qube recorded the typed keys `q u b e s`, the pointer moving in, a button 1 click and the resize from 420x260 to 640x380. Ctrl+Shift+C copied text from the qube to the dom0 global clipboard. After the qube's clipboard was overwritten, Ctrl+Shift+V pasted the text back. R4.3 prompts by default for pastes between qubes. A temporary policy line allowed the test qube to paste to itself and was removed afterwards. 

The first GUI check failed because the dom0 screen was locked and the script looked for the qube name prefix shown in the title bar but absent from the window's name property. [logs/gui-first-attempt.log](logs/gui-first-attempt.log) and [logs/gui-diagnostic.log](logs/gui-diagnostic.log) keep that record, and [logs/gui.log](logs/gui.log) is the run reported here.

This temporary partial upgrade holds three packages at their pre-18 Dec versions, so they get no fixes. It worked on 18 Dec, but later Arch updates could require the new X server. Remove the `IgnorePkg` line and run a full `sudo pacman -Syu` once a qubes-vm-gui built for the new ABI is in the R4.3 repository.

<details><summary>Versions and sources</summary>

- dom0: Qubes release 4.3.2, Xen 4.19.6-9, kernel 6.18.66-2, qubes-core-dom0 4.3.53-1, qubes-gui-daemon 4.3.20-1, qubes-core-admin-client 4.3.36-1. KSM was off in dom0, and no result here depends on timing or memory sharing. See [logs/versions-dom0.txt](logs/versions-dom0.txt).
- Template RPM: `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm`, sha256 `f3445c1c2dcca6f020e477fe6ce43c74c024368696be1b21109904f0d04ef6aa`. It was installed with `qvm-template --keyring /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community install <rpm>`, which checks the community signature. The template runs PVH with VM kernel 6.18.66-2.
- The template as installed: xorg-server 21.1.24-1, qubes-vm-gui 4.3.19-1, `dummyqbs` at ABI 25.2 and `qubes` at ABI 24.4 in its Xorg log, see [logs/template-as-installed.log](logs/template-as-installed.log).
- 17 Dec repositories: Arch archive `repos/2026/12/17` (core, extra, multilib) and `qubes-r4.3-current`, see [build/mirror-17-dec.log](build/mirror-17-dec.log) and [logs/base-update-to-17-dec.log](logs/base-update-to-17-dec.log).
- 18 Dec repositories: an Arch mirror with `lastupdate` 2026-12-18T09:35:13Z and the same `qubes-r4.3-current`, see [build/mirror-18-dec.log](build/mirror-18-dec.log). `qubes-r4.3-current.db` was the same file both days, sha256 `d09d2d585cc7daba3d760b65c97eae28e93e3d95fe899e28ef22a518220deaf8`.
- Arch's packaging history and package data for xorg-server and xf86-input-libinput: [build/arch-xorg-server-facts.txt](build/arch-xorg-server-facts.txt).
- Sources: `release4.3` a7528d157abea4fef71dacf64bb1981e24ef1a1d, #282 head b110a79a952d8e8898703efd4723004054622c09, test branch 8c56a5693d851b5c67305ea4502ebe0ccba8f76f, qubes-builderv2 a2cc57b26d265c51df23a500dfe864b2065951ec. See [build/source-commits.txt](build/source-commits.txt) and [build/release4.3-with-282.diff](build/release4.3-with-282.diff).
- Build inputs: xorg-server-devel 26.1.0-4 (`abi_videodrv=28.0`, `abi_xinput=26.0`, `abi_extension=11.0`), gcc 16.2.1, qubes-vm-gui-common 4.3.1-1 for the R4.3 build and 4.4.0-1.4 for the #282 head. See [build/release4.3-with-282-build.log](build/release4.3-with-282-build.log) and [build/pr282-head-build.log](build/pr282-head-build.log), with the full makepkg output next to them.

</details>

## Qubes in the logs

On the shared test machine, each throwaway qube has a common prefix and a unique role suffix. `archlinux` is the installed template, which no test started.

| Name ends in | Role |
|---|---|
| `-inspect` | copy of the template as installed |
| `-base` | copy updated to the 17 Dec state, the source of the copies below |
| `-repro` | the failure and both workaround variants |
| `-fix` | the rebuilt qubes-vm-gui |
| `-udd` | the old package forced onto xorg-server 26.1.0-4 |
| `-upd` | the Qubes updater, without and with the workaround |

## Not covered

- Downloads from the real Arch mirrors and the Qubes repository: pacman read local copies, with the checksums listed above.
- A qubes-vm-gui signed by Qubes: the test package is unsigned.
- The Qubes updater with the rebuilt package.
- Removing the `IgnorePkg` line once a rebuilt package is available, and a template image as installed upgraded straight to the rebuilt package. 
- Installing the head of #282 in a template.
- Audio: pipewire-qubes came from the same build and was upgraded, but it wasn't exercised.
- Arch updates after 18 Dec 09:35 UTC.

## Files

- [logs/repro-and-workaround.log](logs/repro-and-workaround.log): the failure, both `IgnorePkg` variants and the restart afterwards. [logs/ignorepkg-pacman-syu.log](logs/ignorepkg-pacman-syu.log) is the full pacman output of the working variant.
- [logs/fresh-install.log](logs/fresh-install.log): `pacman -Syu` in a copy of the template as installed.
- [logs/qubes-updater.log](logs/qubes-updater.log): the Qubes updater, without and with the workaround.
- [logs/fix.log](logs/fix.log), [logs/fix-pacman-syu.log](logs/fix-pacman-syu.log) and [logs/fix-Xorg.0.log](logs/fix-Xorg.0.log): the rebuilt package.
- [logs/forced-install.log](logs/forced-install.log) and [logs/forced-install-Xorg.0.log](logs/forced-install-Xorg.0.log): the old package forced onto xorg-server 26.1.0-4.
- [logs/gui.log](logs/gui.log) and [logs/fix-xev.log](logs/fix-xev.log): the GUI check of the rebuilt package and of the workaround, and the events `xev` recorded in the qube. [logs/gui-first-attempt.log](logs/gui-first-attempt.log) and [logs/gui-diagnostic.log](logs/gui-diagnostic.log): the failed first attempt and the check that found its cause.
- [screenshots/fix-screen.png](screenshots/fix-screen.png) and [screenshots/ignorepkg-screen.png](screenshots/ignorepkg-screen.png): the whole dom0 screen during the GUI checks.
- [logs/template-install.log](logs/template-install.log), [logs/rpmV-before.txt](logs/rpmV-before.txt) and [logs/rpmV-after.txt](logs/rpmV-after.txt): the template install. `rpm -V` of the dom0 packages gave the same two lines before and after.
- [build/](build/): the sources, generated PKGBUILDs, build logs and the logs of the repository copies. [scripts/](scripts/): the scripts that ran. Local paths are shortened in the scripts and logs.

<details><summary>Models used for each step</summary>

| Step | Model | Record |
|---|---|---|
| Duplicate check, reproduction, template and repository setup, builds, every test on this page, this page | Claude Opus 5.5 | every assistant message of the lane that did the work |
| Issue text | Claude Opus 5.5 | the writer's own record |
| Review of the issue plan, then two cut passes with a reader test on the issue text | GPT 6.3 Astra | three review rounds |
| A cut pass with a reader test on this page | GPT 6.3 Astra | one review round |
| Priority of the issue | a separate priority judge | its verdict, which names its model |

No refusal fallback answered in any of these steps.

</details>

Written with AI assistance: after the reporter hit the error on their own Arch Linux template, Claude Opus 5.5 ran every test on this page and wrote it from the logs in this folder.
