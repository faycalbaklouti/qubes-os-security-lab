# Council DOCS-ADV-02-2-A2-43, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 41 s |
| reader 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-43/round-2/cut-43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md` (15 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The GUI daemon recognises only `xscreensaver` by default."
- REPLACE "The fix is the open pull request [qubes-gui-daemon#201][gd201]. This page's patch only extends the list, which isn't enough." WITH "The open [qubes-gui-daemon#201][gd201] fixes this. Extending the list alone, as this page's patch does, isn't enough."
- REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model." WITH "No security vulnerability was demonstrated under the Qubes threat model."
- REPLACE "The lock-screen test showed qube popups drawn over the lock screen, but not input reaching a qube or the screen unlocking, and the fix went upstream as a bug (`[bug:mid]`)." WITH "The test showed popups above the lock screen, but no input reaching a qube or screen unlock."
- REPLACE "For the other items, the hostile review found that only dom0's own `qubes-guid` writes" WITH "Only dom0's `qubes-guid` writes"
- REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like dom0's." WITH "A locked screen should hide every qube window."
- REPLACE "The default list had only `xscreensaver`, and left out Qubes 4.3's default `xfce4-screensaver`, as well as `i3lock` and `kscreenlocker_greet`. This page's patch adds the three names." WITH "The default list contained only `xscreensaver`. This page's patch adds Qubes 4.3's default `xfce4-screensaver`, `i3lock` and `kscreenlocker_greet`."
- REPLACE "The lock-screen problem concerns Qubes OS 4.3 with its default xfce4-screensaver." WITH "This affects Qubes OS 4.3 with its default xfce4-screensaver."
- REPLACE "The patches are the `22` files in" WITH "The `22` patches are in"
- REPLACE "The hostile review caught four regressions in the first version of the patches:" WITH "The first patches had four regressions:"
- REPLACE "[qubes-gui-daemon#201][gd201] is open. It was opened on 13 December 2026, and its rebased branch was tested on 17 December ([proof][p201])." WITH "[qubes-gui-daemon#201][gd201] remains open since 13 December 2026. The rebased branch was tested on 17 December ([proof][p201])."
- REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found that they affect window borders or clipboard state, or cause a clean `exit(1)`, and that none of them corrupts memory or controls `RIP`, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "These GUI daemon and window-manager bugs affect window borders or clipboard state, or cause a clean `exit(1)`. None corrupts memory or controls the instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "The proof files its result as Class A1, which means that `PC` control is structurally absent." WITH "Class A1 means `PC` control is structurally absent."
- REPLACE "To re-run it from a clone of this repository:" WITH "To repeat the check from a clone:"
- REPLACE "The first version's claim of a 3-byte out-of-bounds read in `i3` was retracted, because `libxcb` pads replies to at least 36 bytes." WITH "We retracted the original claim of a 3-byte out-of-bounds read in `i3` because `libxcb` pads replies to at least 36 bytes."

### Reader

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
