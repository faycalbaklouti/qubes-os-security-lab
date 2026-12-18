# Council ARCH-XORG26-20261218-proof, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 56 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/ARCH-XORG26-20261218-proof/round-1/cut-README.md` (27 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Since 18 Dec 2026, the Qubes OS Arch Linux template can't be updated. Both pacman and the Qubes updater stop before they install anything." WITH "Since 18 Dec 2026, both pacman and the Qubes updater stop before installing anything in the Arch Linux template."
- REPLACE "The cause is in qubes-vm-gui 4.3.21-1, which accepts only the Xorg module ABIs of xorg-server 21.1" WITH "qubes-vm-gui 4.3.21-1 accepts only the Xorg module ABIs of xorg-server 21.1"
- REPLACE "This page records the failure on Qubes OS 4.3.2. It also records a test of [QubesOS/qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) rebuilt for R4.3, what happens when the old package is forced onto the new X server, and a tested interim workaround." WITH "Tests on Qubes OS 4.3.2 covered the failure, [QubesOS/qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) rebuilt for R4.3, the old package forced onto the new X server and an interim workaround."
- REPLACE "So new dependency lines are not enough on their own. The modules must be rebuilt against the new Xorg, and the packaging change in #282 is all that rebuild needs: no source change was required." WITH "Changing the dependencies alone isn't enough. Both modules need rebuilding against the new Xorg. The packaging change in #282 sufficed without source changes."
- DELETE "The whole dom0 screen during the GUI check of the rebuilt package."
- REPLACE "The terminal runs in the test qube and prints the installed versions and the module lines of its Xorg log." WITH "The test qube's terminal shows the installed versions and module lines from its Xorg log."
- REPLACE "The white window at the bottom right is `xev`, which recorded the keyboard, mouse and resize events. The notification at the top right is dom0's report of the clipboard paste into the qube." WITH "The white `xev` window at bottom right recorded keyboard, mouse and resize events. At top right, dom0 reports the paste into the qube."
- REPLACE "The same check with the workaround in place: [screenshots/ignorepkg-screen.png](screenshots/ignorepkg-screen.png)." WITH "[The same check with the workaround](screenshots/ignorepkg-screen.png)."
- REPLACE "Each test used its own copy of the template, made with `qvm-clone`." WITH "Each test used a separate `qvm-clone` copy of the template."
- REPLACE "For the tests, only the server lines in `/etc/pacman.d/mirrorlist` and the Qubes repository file changed, to point at the local copy. The rest of the pacman configuration stayed stock, and the stock server lines were restored after each run." WITH "Only the server lines in `/etc/pacman.d/mirrorlist` and the Qubes repository file changed to point at local copies. Each run restored the original lines."
- DELETE "Two repository states were used."
- REPLACE "It brought a copy of the template to the state of a template updated on 17 Dec, which took 345 packages: 315 upgrades and 30 new ones." WITH "Updating a template copy to 17 Dec took 345 packages: 315 upgrades and 30 new ones."
- REPLACE "The rebuilt package is `release4.3` with #282 cherry-picked onto it. The cherry-pick applied without conflicts." WITH "The rebuild used `release4.3` with #282 cherry-picked without conflicts."
- REPLACE "The package then requires exactly ABI 28.0, 26.0 and 11.0, which are the values in that `xorg-server.pc` and the values the installed xorg-server provides." WITH "The package requires exactly ABI 28.0, 26.0 and 11.0, matching both `xorg-server.pc` and the installed xorg-server."
- REPLACE "The head of #282 itself (4.4.2, on `main`) was built the same way against the devel repositories and gets the same three dependencies, but it was not installed." WITH "The same build against the devel repositories gave #282's `main` head (4.4.2) the same three dependencies. It wasn't installed."
- REPLACE "The GUI check ran on the real dom0 screen, with input sent from dom0 by `xdotool`, the path a person's keyboard and mouse take to a qube." WITH "The GUI check used the real dom0 screen and `xdotool` in dom0 to send input through the normal keyboard and mouse path."
- DELETE "In the copy with the rebuilt package, a terminal and `xev` opened and drew."
- REPLACE "For the clipboard, text set in the qube went to the dom0 global clipboard with Ctrl+Shift+C. Ctrl+Shift+V then put it back into the qube after the qube's own clipboard had been overwritten." WITH "Ctrl+Shift+C copied text from the qube to the dom0 global clipboard. After the qube's clipboard was overwritten, Ctrl+Shift+V pasted the text back."
- REPLACE "R4.3 asks before a paste between qubes by default, so during the run a policy line allowed the paste from the test qube to itself, and it was removed afterwards." WITH "R4.3 prompts by default for pastes between qubes. A temporary policy line allowed the test qube to paste to itself and was removed afterwards."
- DELETE "In the copy with the workaround, a terminal opened and drew as well."
- REPLACE "The first attempt at this check failed for reasons in the test itself. The dom0 screen was locked, and the script looked windows up by the title with the qube name in front, which the title bar shows but the window's name property doesn't carry." WITH "The first GUI check failed because dom0 was locked and the script looked for the qube name prefix shown in the title bar but absent from the window's name property."
- REPLACE "The workaround keeps three packages at the versions installed before 18 Dec, so they get no fixes while it is in place. It is a temporary partial upgrade." WITH "This temporary partial upgrade holds three packages at their pre-18 Dec versions, so they get no fixes."
- REPLACE "It worked with the repositories of 18 Dec, and a later Arch update could need the new X server too." WITH "It worked on 18 Dec, but later Arch updates could require the new X server."
- REPLACE "The logs come from a shared test machine, so the throwaway qubes there have unique names: a common prefix followed by a role." WITH "On the shared test machine, each throwaway qube has a common prefix and a unique role suffix."
- REPLACE "The Qubes updater with the rebuilt package, which ran only on the stock and workaround states." WITH "The Qubes updater with the rebuilt package."
- DELETE "The upgrade with the rebuilt package started from the 17 Dec state."
- REPLACE "The head of #282 installed in a template: it was only built." WITH "Installing the head of #282 in a template."

### Reader

1. Arch Linux's Xorg 26 update blocks package upgrades in the Qubes Arch template. The report shows that rebuilding `qubes-vm-gui` with the packaging change from #282 restores updates and a working GUI on Qubes OS 4.3.2.

2. Arch template users can't install any updates through pacman or the Qubes updater because the installed Qubes GUI package requires older Xorg module ABIs. Forcing the new X server past those checks leaves the qube without a GUI.

3. The packaging change lets both Qubes Xorg modules build against the new server and makes the resulting package require the matching ABIs. No driver source changes were needed.

4. The forced installation demonstrates that the incompatibility is real. Relaxing the dependencies alone would let users install a server that rejects both modules. Holding back three packages works temporarily but leaves them without fixes.

5. I'd check whether the Qubes updater can install the rebuilt package from the signed R4.3 repository, both on a fresh template and after removing the workaround. I'd also check whether the change as proposed on `main` works in a running qube, since only the R4.3 backport was installed.

6. I'd have skipped these sentences:

   - “The Whonix windows in the task bar belong to another test on the same machine.”
   - “Each run restored the original lines.”
   - “The 17 Dec update of the first copy used a temporary pacman configuration with the same repositories instead.”
   - “Updating a template copy to 17 Dec took 345 packages: 315 upgrades and 30 new ones.”
   - “The first GUI check failed because dom0 was locked and the script looked for the qube name prefix shown in the title bar but absent from the window's name property.”
   - “[logs/gui-first-attempt.log](logs/gui-first-attempt.log) and [logs/gui-diagnostic.log](logs/gui-diagnostic.log) keep that record, and [logs/gui.log](logs/gui.log) is the run reported here.”
   - “On the shared test machine, each throwaway qube has a common prefix and a unique role suffix.”
   - “`archlinux` is the installed template, which no test started.”
   - “Local paths are shortened in the scripts and logs.”

7. There's no collapsed “Testing and verification” section on this page. I'd read the visible results table and “Not covered” first. I'd open “Versions and sources” to check exactly which revision was built and how it relates to the proposed merge.
