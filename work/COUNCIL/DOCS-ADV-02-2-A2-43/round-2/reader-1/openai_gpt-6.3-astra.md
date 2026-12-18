1. This advisory covers qube popups appearing over the Qubes lock screen and several smaller dom0 GUI bugs. It corrects an earlier description of the lock-screen problem and explains why the proposed upstream fix goes further than the patch in this repository.

2. On Qubes OS 4.3 with the default xfce4-screensaver, a qube can display a popup over the locked screen. The test showed no keyboard or mouse input reaching the qube and no screen unlock. Other problems include indistinguishable window borders in `awesome`, configuration errors in `i3`, and the input proxy rejecting devices numbered 10 and above.

3. The repository patch adds three screen lockers to the GUI daemon's list. The open upstream PR also searches the entire window stack so the daemon finds the locker even when the popup starts below it. The advisory describes another set of window-manager, GUI, input and markup fixes.

4. Adding locker names alone still left the popup above the locker in 6,486 of 15,001 samples. Searching the entire stack reduced that to 0 of 18,209. The reason for grouping the other fixes with the lock-screen problem is not stated.

5. I'd check that the linked proof covers the current PR and that readers can tell which patch actually fixes the lock-screen problem. I'd also ask how to interpret the package versions printed by the affected-system check, and what evidence supports the blanket claim that none of the bugs corrupts memory.

6. I skimmed these sentences:

   - “A locked screen should hide every qube window.”
   - “The patch also resets `static` `data` in `load_png()`, checks for a NULL `XGetImage()` in `trayicon.c`, and fixes the `shm_segsz_mfns()` underflow and the `!xc_hnd` check in `shmoverride.c`.”
   - “`qubes-desktop-linux-manager` (`qui`) escapes residual Pango markup in `VMWithIcon`, `AttachWidget`, `device_description()` and `DomainTray`, and fixes the `RemoteVM` `QubeClass` and `RowWrapper.__lt__`.”
   - “`qubes-manager` escapes `action_killvm_triggered`, `finish_changes` and `handle_exception`.”
   - “`qubes-desktop-linux-menu` fixes an `old_disable_recent` typo, and `qubes-video-companion` fixes the uninstalled dev script `WebcamFormats`.”
   - “The tests used real `Xorg 21.1.23` (`qubes_drv.so`), `xfwm4 4.18.0` and `4.20.0`, `qubes-guid` and `shmoverride.so` (`-O2 -Wall -Wextra -Werror`, `0` `-Wno-*` flags), ASan/UBSan `i3 4.25.1` (`9 -> 0` parse errors), `awesome 4.3`, `sudo 1.9.17` (`visudo -c`), GTK3/Pango, and PyQt6 (`24/24` pristine and stacked `git am --whitespace=error` combinations).”

7. There is no collapsed “Testing and verification” section in this rendering. I'd open the linked lock-screen proof because the difference between the repository patch and the upstream fix determines whether users are protected.
