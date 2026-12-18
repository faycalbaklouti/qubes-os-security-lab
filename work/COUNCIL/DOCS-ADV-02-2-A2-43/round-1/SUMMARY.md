# Council DOCS-ADV-02-2-A2-43, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 37 s |
| reader 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-43/round-1/cut-43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.3, a qube's popups, such as its menus, can appear above the xfce4-screensaver lock screen." WITH "On Qubes OS 4.3, qube popups can appear above the xfce4-screensaver lock screen."
- REPLACE "The GUI daemon keeps qube popups below the lock screen only for screen lockers on its list, and that list names only `xscreensaver`." WITH "The GUI daemon recognises only `xscreensaver` by default."
- REPLACE "The fix is the open pull request [qubes-gui-daemon#201][gd201]. This page's own patch, which only extends the list, is not enough." WITH "The fix is in the open [qubes-gui-daemon#201][gd201]. This page's patch only extends the list, which isn't enough."
- DELETE "The other fixes cover the optional `i3` and `awesome` window managers, `xfwm4`, the GUI agent, the input proxy and markup escaping in the Qubes tools."
- REPLACE "None of these is a security vulnerability under the Qubes threat model, as the hostile review found." WITH "The review found no security vulnerability under the Qubes threat model."
- REPLACE "They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like dom0's." WITH "A locked screen should hide every qube window. In `awesome`, a `black`-labelled qube's border looks like dom0's."
- DELETE "| Shown by | Real compiled Xorg, `xfwm4`, `qubes-guid`, `i3` and `awesome`, and a live test on the Qubes OS 4.3.2 lock screen for the pull request |"
- DELETE "The first audit saw only a brief popup flicker of up to 2 ms."
- REPLACE "The live test for [qubes-gui-daemon#201][gd201], on Qubes OS 4.3.2 on real hardware with `xfwm4` and the xfce4-screensaver lock screen, found more. A qube mapped a popup every 100 ms and kept it for 50 ms." WITH "The live test for [qubes-gui-daemon#201][gd201] ran on real hardware with Qubes OS 4.3.2, `xfwm4` and xfce4-screensaver. A qube mapped a popup for 50 ms every 100 ms."
- REPLACE "The pull request's second commit searches the whole stack, and with it the popup was above in none of 18,209 samples ([proof][p201])." WITH "With the second commit's full-stack search, the popup was above the locker in 0 of 18,209 samples ([proof][p201])."
- REPLACE "The sudoers rule of `qubes-input-proxy` (`qubes-app-linux-input-proxy`) rejected input devices from `event10` up." WITH "The `qubes-input-proxy` sudoers rule (`qubes-app-linux-input-proxy`) rejected `event10` and higher."
- REPLACE "The fix permits multi-digit `/dev/input/event10`–`event999`, together with fixes in `src/common.c`." WITH "The patch permits `/dev/input/event10`–`event999` and fixes `src/common.c`."
- REPLACE "The patches are the `22` files in [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/), in 11 repositories." WITH "The [22 patches](../../patches/verified/saturation/s4-dom0-wm-gui/) cover 11 repositories."
- REPLACE "A separate check asked whether these GUI daemon and window-manager bugs could give control of an instruction pointer (`RIP`). It found that they affect window borders or clipboard state, or cause a clean `exit(1)`, and that none of them corrupts memory or controls `RIP`, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "These GUI daemon and window-manager bugs affect window borders or clipboard state, or cause a clean `exit(1)`. None corrupts memory or controls the instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "<summary>What the check found, the proof files and the command to re-run it</summary>" WITH "<summary>Results, proof files and command to repeat the check</summary>"
- REPLACE "The proof files its result as Class A1: `PC` control is structurally absent, before and after the fixes (`PC_CONTROLLED = 0`)." WITH "Class A1 means `PC` control is structurally absent."
- REPLACE "On 18 December 2026 the page was corrected. It described the lock-screen problem as a brief popup flicker of up to 2 ms." WITH "Correction, 18 December 2026: this page described the problem as a popup flicker of up to 2 ms."
- DELETE "It found that only dom0's own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, and caught the four regressions of the first version."

### Reader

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
