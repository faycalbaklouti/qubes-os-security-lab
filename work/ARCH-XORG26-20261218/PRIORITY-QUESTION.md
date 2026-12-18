# Priority question: Arch Linux template can't update after xorg-server 26.1.0-4

Question for the skeptical priority judge: which `[bug:<priority>]` tag (and so which qubes-issues template) fits the planned QubesOS/qubes-issues report? The lane's provisional choice is `[bug:mid]` with the Bug report (Markdown template); `[bug:low]` would switch to the Minor bug report template. The kind is `bug`: there is no security claim.

## Facts (all checked in this lane on 18 Dec 2026)

- Who is affected: every user of the Qubes Arch Linux template on R4.3 who updates it. The template is community-supported and ships from `qubes-templates-community-testing` (archlinux 4.3.0-202608190001 is the newest build there).
- Since when: Arch moved xorg-server 26.1.0-4 to its stable `[extra]` repository on 18 Dec at 01:36 UTC (archlinux.org package data). Arch's archived `[extra]` of 16 and 17 Dec still had 21.1.26-1, so stable users never got the earlier 26.1.0-1 that advertised the old ABIs.
- What fails: `sudo pacman -Syu` in the template stops with three "installing xorg-server (26.1.0-4) breaks dependency ... required by qubes-vm-gui" lines and `error: failed to prepare transaction`. The Qubes updater (`qubes-vm-update`, which runs `pacman --noconfirm -Syu` in the template) stops the same way and exits 24. So the template gets no updates at all, security updates for its other packages included, until a rebuilt qubes-vm-gui reaches the R4.3 repository or the user applies a workaround.
- What still works: the template and the qubes based on it keep their GUI, because pacman refuses the whole transaction. Data is not affected.
- What a user must not do: forcing the update (`pacman -Udd` or `-Sdd`) installs Xorg 26.1 next to the old modules; Xorg refuses both Qubes modules (`module ABI major version (25) doesn't match the server's version (28)`) and the qube has no GUI at all (tested).
- Recovery without a fix: `IgnorePkg = xorg-server xorg-server-common xf86-input-libinput` in `/etc/pacman.conf` lets pacman and the Qubes updater update everything else (tested end to end; xorg-server and xorg-server-common alone are not enough, because xf86-input-libinput 1.5.0-3 conflicts with the old server).
- Fix: QubesOS/qubes-gui-agent-linux#282 (open, by besendorf, no review yet) derives the ABI dependencies from `xorg-server.pc`. Built from `release4.3` with #282 cherry-picked, against xorg-server 26.1.0-4, the update completes and the GUI works (both modules load with ABI 28.0/26.0). R4.3 users need the change on `release4.3` and a rebuilt package; nothing more in the source.
- Maintainer awareness: marmarek saw the module ABI error in openQA against Arch testing on 16-17 Dec (QubesOS/openqa-tests-qubesos#69) and wrote "I guess that means gui-agent-linux package needs to be rebuilt soon-ish". No qubes-issues issue exists for it.
- Not a regression in Qubes code: Arch changed the X server ABI; the same class of break is QubesOS/qubes-issues#7048 (xorg-server 21.1.1, 2021) and #7166, both labelled `P: default`, `C: Arch Linux`, `community template`; #6333 (open, `P: default`) tracks rebuilds after key dependency updates.

## Signals for the judge (from qubes-description-quality D4.4 and issues-qubes.md section 5)

- Up: every user of the template is blocked from all updates, with no automatic recovery.
- Down: community template; maintainers already know a rebuild is needed; a PR exists; a tested workaround exists; no data loss and the GUI keeps working unless the user forces the update.
- Calibration: the two earlier reports of this exact break got `P: default`.
