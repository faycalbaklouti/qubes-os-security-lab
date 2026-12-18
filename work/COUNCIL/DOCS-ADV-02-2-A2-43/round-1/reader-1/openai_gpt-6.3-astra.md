1. This advisory covers qube popups appearing above the default Qubes 4.3 lock screen and a collection of smaller desktop and GUI bugs. The lock-screen fix is in an open upstream PR, but the patch in this repository fixes only part of the problem.

2. Users running Qubes 4.3 with the default xfce4-screensaver can see qube popups while their screen is locked. Users of `awesome` can also mistake a black-labelled qube's border for dom0's. The input proxy rejects devices numbered `event10` and higher. Several other fixes are listed without explaining what users experience.

3. The upstream PR adds missing screen lockers to the GUI daemon's list and searches the entire window stack before raising a popup. The repository also carries patches for window identification, input handling, markup escaping and other reliability problems across 11 repositories.

4. Adding the missing locker names alone still left popups above the lock screen in 6,486 of 15,001 samples. Searching the entire stack prevents the daemon from overlooking the locker when it encounters the popup first. The live test recorded no failures in 18,209 samples with both changes.

5. I'd ask why a qube displaying content above a locked screen falls outside the security threat model. The explanation about who writes window labels addresses a different finding. I'd also check whether the repository should carry the complete lock-screen fix, how readers can tell which installed versions are affected, and whether the other two screen lockers were tested.

6. I skimmed these sentences:

   > The patch also resets `static` `data` in `load_png()`, checks for a NULL `XGetImage()` in `trayicon.c`, and fixes the `shm_segsz_mfns()` underflow and the `!xc_hnd` check in `shmoverride.c`.

   > `qubes-gui-agent-linux` gets fixes for the enqueue order of the grant FIFO for oversized windows, an `atoms` leak, and short-read and `EINTR` handling in `process_request()`.

   > `qubes-desktop-linux-manager` (`qui`) escapes residual Pango markup in `VMWithIcon`, `AttachWidget`, `device_description()` and `DomainTray`, and fixes the `RemoteVM` `QubeClass` and `RowWrapper.__lt__`.

   > `qubes-manager` escapes `action_killvm_triggered`, `finish_changes` and `handle_exception`.

   > `qubes-desktop-linux-menu` fixes an `old_disable_recent` typo, and `qubes-video-companion` fixes the uninstalled dev script `WebcamFormats`.

   > The tests used real `Xorg 21.1.23` (`qubes_drv.so`), `xfwm4 4.18.0` and `4.20.0`, `qubes-guid` and `shmoverride.so` (`-O2 -Wall -Wextra -Werror`, `0` `-Wno-*` flags), ASan/UBSan `i3 4.25.1` (`9 -> 0` parse errors), `awesome 4.3`, `sudo 1.9.17` (`visudo -c`), GTK3/Pango, and PyQt6 (`24/24` pristine and stacked `git am --whitespace=error` combinations).

   > None corrupts memory or controls the instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`).

7. There is no collapsed “Testing and verification” section. I'd open the linked lock-screen proof to check how the samples were collected and whether ordinary popup behaviour still works after unlocking. The visible results already explain why the first fix was insufficient.
