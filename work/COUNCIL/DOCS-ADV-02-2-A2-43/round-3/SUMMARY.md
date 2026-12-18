# Council DOCS-ADV-02-2-A2-43, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | 14 cuts applied, 1 not found | - | - | 37 s |
| reader 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-43/round-3/cut-43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md` (14 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The open pull request [qubes-gui-daemon#201][gd201] fixes this. Extending the list alone, as this page's patch does, isn't enough." WITH "[qubes-gui-daemon#201][gd201] fixes this. This page's patch only extends the list, which isn't enough."
- REPLACE "For the other items, the hostile review found that only dom0's own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, so the window-manager items are dom0 defence in depth." WITH "Only dom0's `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, so the window-manager fixes are dom0 defence in depth."
- REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like dom0's." WITH "A locked screen should hide every qube window. In `awesome`, a `black`-labelled qube's border looks like dom0's."
- REPLACE "| Shown by | Real compiled Xorg, `xfwm4`, `qubes-guid`, `i3` and `awesome`, and a live test on the Qubes OS 4.3.2 lock screen for the pull request |" WITH "| Shown by | Compiled components and a live Qubes OS 4.3.2 lock-screen test for the pull request |"
- DELETE "The default list contained only `xscreensaver`."
- REPLACE "The live test for [qubes-gui-daemon#201][gd201] ran on real hardware with Qubes OS 4.3.2, `xfwm4` and xfce4-screensaver." WITH "[qubes-gui-daemon#201][gd201] was tested on real hardware running Qubes OS 4.3.2, `xfwm4` and xfce4-screensaver."
- REPLACE "A remapped popup is often already below the locker, `restack_windows()` stops at the popup and misses the screensaver, and `handle_map()` then raises the popup above the lock screen." WITH "A remapped popup is often already below the locker. `restack_windows()` stops at the popup and misses the locker. `handle_map()` then raises the popup above it."
- REPLACE "The `22` patches are in [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/), in 11 repositories." WITH "The [22 patches](../../patches/verified/saturation/s4-dom0-wm-gui/) cover 11 repositories."
- REPLACE "The hostile review caught four regressions in the first version of the patches:" WITH "Review found four regressions in the first patches:"
- REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found that they affect window borders or clipboard state, or cause a clean `exit(1)`, and in no tested case did they corrupt memory or control `RIP`, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "These GUI daemon and window-manager bugs affect window borders or clipboard state, or cause a clean `exit(1)`. No tested case showed memory corruption or control of the instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "The proof files its result as Class A1, which means that `PC` control is structurally absent." WITH "Class A1 means `PC` control is structurally absent."
- REPLACE "To re-run it from a clone of this repository:" WITH "From a repository clone, run:"
- REPLACE "Correction, 18 December 2026: this page described the problem as a popup flicker of up to 2 ms." WITH "18 December 2026: this page previously described a popup flicker of up to 2 ms."
- REPLACE "The first version's claim of a 3-byte out-of-bounds read in `i3` was retracted, because `libxcb` pads replies to at least 36 bytes." WITH "The 3-byte out-of-bounds read claimed in `i3` was retracted because `libxcb` pads replies to at least 36 bytes."

### Reader

1. The advisory covers qube popups appearing above the default Qubes OS 4.3 lock screen and several smaller GUI and window-manager problems. The live test showed visible popups, but no input reaching a qube or unlocking of the screen.

2. Users running the default `xfce4-screensaver` can see qube content while their screen is locked. Users of `awesome` can also mistake a black-labelled qube's border for dom0's, and the input proxy rejects devices numbered 10 or higher.

3. The repository patch extends the list of recognised screen lockers. The open upstream PR also searches the entire window stack for the locker, which stopped popups appearing above it in the live test. The remaining patches address window borders, configuration errors, input handling, markup escaping and reliability problems.

4. Adding the locker to the list alone still left popups above it in 6,486 of 15,001 samples. The existing search stops at the popup before finding the locker, so the daemon can raise the popup above it. Searching the full stack addresses that cause.

5. I'd check whether readers following the repository's patch link can obtain the complete lock-screen fix. I'd also ask what the `rpm -q` output tells users about affected versions, and whether the full-stack search preserves existing `xscreensaver` behaviour.

6. I would have skimmed these sentences:

   - “The patch also resets `static` `data` in `load_png()`, checks for a NULL `XGetImage()` in `trayicon.c`, and fixes the `shm_segsz_mfns()` underflow and the `!xc_hnd` check in `shmoverride.c`.”
   - “`qubes-desktop-linux-manager` (`qui`) escapes residual Pango markup in `VMWithIcon`, `AttachWidget`, `device_description()` and `DomainTray`, and fixes the `RemoteVM` `QubeClass` and `RowWrapper.__lt__`.”
   - “`qubes-manager` escapes `action_killvm_triggered`, `finish_changes` and `handle_exception`.”
   - “`qubes-desktop-linux-menu` fixes an `old_disable_recent` typo, and `qubes-video-companion` fixes the uninstalled dev script `WebcamFormats`.”
   - “The tests used real `Xorg 21.1.23` (`qubes_drv.so`), `xfwm4 4.18.0` and `4.20.0`, `qubes-guid` and `shmoverride.so` (`-O2 -Wall -Wextra -Werror`, `0` `-Wno-*` flags), ASan/UBSan `i3 4.25.1` (`9 -> 0` parse errors), `awesome 4.3`, `sudo 1.9.17` (`visudo -c`), GTK3/Pango, and PyQt6 (`24/24` pristine and stacked `git am --whitespace=error` combinations).”

7. Yes, to check the live lock-screen evidence and regression coverage before merging. There is no collapsed “Testing and verification” section here. The main results are already visible, so I'd follow the linked proof for the details.
