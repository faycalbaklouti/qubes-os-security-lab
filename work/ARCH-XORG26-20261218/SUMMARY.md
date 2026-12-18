# ARCH-XORG26-20261218: xorg-server 26.1.0-4 blocks updates of the Arch Linux template

## Outcome

Reproduced the user's error on real Qubes OS 4.3.2 hardware: in an Arch Linux template that was up to date on 17 Dec, `pacman -Syu` (as root, with `--noconfirm`) against the 18 Dec repositories prints the same three `installing xorg-server (26.1.0-4) breaks dependency ... required by qubes-vm-gui` lines and installs nothing. The Qubes updater (`qubes-vm-update`) fails the same way (exit 24). A freshly installed template image prints the same three dependencies as `unable to satisfy dependency`.

QubesOS/qubes-gui-agent-linux#282 is the right packaging fix, and nothing more is needed in the source: cherry-picked onto `release4.3` (clean), built against xorg-server-devel 26.1.0-4 the way builderv2 builds Arch packages, the package requires ABI 28.0/26.0/11.0, `pacman -Syu` completes, and Xorg 26.1 loads both Qubes modules (dummyqbs ABI 28.0, qubes ABI 26.0). On the real dom0 screen, a terminal and `xev` opened and drew in that qube. Keystrokes, a mouse click, a resize, and a clipboard copy out and paste back all reached it (logs/t-gui2.log, screenshot in the proof folder).

What #282 does not do by itself: it targets `main` (4.4.x). R4.3 users run qubes-vm-gui 4.3.21 from `release4.3`, so they need the change on `release4.3` and a rebuilt package in the R4.3 Arch repository. #282's body says Arch still had to correct xorg-server's provides; Arch did that in 26.1.0-2 ("dynamically define ABI provides"), and 26.1.0-4's provides equal the values in its `xorg-server.pc`.

A rebuild is needed, not only new dependency lines: forcing xorg-server 26.1.0-4 onto the unfixed 4.3.21-1 with `pacman -Udd` makes Xorg reject both modules (`module ABI major version (25) doesn't match the server's version (28)`, 24 against 26), `no screens found`, and qubes-gui-agent fails, so the qube has no GUI.

Interim workaround, tested end to end: `IgnorePkg = xorg-server xorg-server-common xf86-input-libinput`. The two-package variant from the brief is not enough: xf86-input-libinput 1.5.0-3 conflicts with the old server (`X-ABI-XINPUT_VERSION<26`). With three packages, pacman and the Qubes updater update everything else; the three stay at 21.1.26-1/1.5.0-1 (no fixes while held); Xorg 21.1.26 loads both modules after a restart.

No source fix was needed (step 4 of the brief): both modules compile against the 26.1 SDK without warnings or errors and load.

## Results table

| Case | Result | Log (lane dir on aws) |
|---|---|---|
| 17 Dec state, `pacman -Syu`, 18 Dec repos | 3 `breaks dependency` lines, rc 1 | proof `logs/repro-and-workaround.log` |
| 17 Dec state, `qubes-vm-update` | same lines, exit 24 | proof `logs/qubes-updater.log` |
| fresh template image, `pacman -Syu` | 3 `unable to satisfy dependency` lines | proof `logs/fresh-install.log` |
| rebuilt 4.3.21-1.1 (release4.3 + #282) | `pacman -Syu` rc 0, 9 packages incl. xorg-server 26.1.0-4; modules load at ABI 28.0/26.0 | proof `logs/fix.log`, `logs/fix-Xorg.0.log` |
| GUI checks on the fixed copy | terminal and xev open and draw; xev saw KeyPress `q u b e s`, ButtonPress 1, MotionNotify, ConfigureNotify 420x260 then 640x380; Ctrl+Shift+C put the text into the dom0 clipboard, Ctrl+Shift+V put it back after the qube clipboard was overwritten; workaround copy: terminal opens | proof `logs/gui.log`, `logs/fix-xev.log`, `screenshots/fix-screen.png`; first attempt (locked screen, wrong window lookup) in `logs/gui-first-attempt.log` |
| unfixed 4.3.21-1 + 26.1.0-4 via `pacman -Udd` | Xorg rejects both modules, no screens, gui agent failed | proof `logs/forced-install.log`, `logs/forced-install-Xorg.0.log` |
| IgnorePkg xorg-server xorg-server-common | conflict with xf86-input-libinput 1.5.0-3, rc 1 | proof `logs/repro-and-workaround.log` |
| IgnorePkg + xf86-input-libinput | pacman and updater rc 0; Xorg 21.1.26 loads modules | proof `logs/repro-and-workaround.log`, `logs/qubes-updater.log` |
| builds | release4.3+#282 and #282 head build, no compiler diagnostics in the driver dirs, exact deps 28.0/26.0/11.0 | proof `build/` |

Evidence tier: live, bare metal (Qubes OS 4.3.2, KSM off), packages built as shipped by builderv2's own scripts in a clean Arch container; pacman read local copies of the 17 Dec and 18 Dec repositories (the test qubes have no network on that host), with database checksums recorded.

## Issue

- Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ARCH-XORG26-20261218-issue.json` (kind `new-issue`, target QubesOS/qubes-issues, Bug report (Markdown template)).
- Title: `Arch Linux template updates fail with xorg-server 26.1.0-4 [bug:mid]`. The tag is provisional: the priority judge hasn't run. /srv/qubes-lab/runs/completion-20261212/ARCH-XORG26-20261218/PRIORITY-QUESTION.md has the facts. If the verdict is `bug:low`, change the suffix and switch to the Minor bug report template; the body stays the same.
- Body: /srv/qubes-lab/runs/completion-20261212/ARCH-XORG26-20261218/issue/body.md (sha256 19646c79...). It has the six template headings: what fails since 18 Dec, tested steps, both error wordings (fresh install and up-to-date template), the cause with the `release4.3` permalink, the forced-install result, the tested workaround with what it holds back, what #282 does and what R4.3 still needs, a Tested paragraph with PROOF_URL, and one fold with the decisive log lines. Related: #7048, #6333. It ends with the one-sentence disclosure.
- Proof folder for the publisher: /srv/qubes-lab/runs/completion-20261212/ARCH-XORG26-20261218/proof-for-publish/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/ (51 files, README by Claude Opus 5.5, style-check 0/0, render check 0/0, no ignored files). The publisher replaces the one PROOF_URL in the body with the README permalink.
- Not done on purpose: no comment on #282 (the brief; the issue link appears there by itself), no second PR, no source fix (none needed).

## Duplicate check

Not a duplicate (logs/dup-check.log, 18 Dec 09:12-09:19Z): no qubes-issues issue about xorg-server 26 or X-ABI since 2021; #282 has no comments, reviews or cross-references; our submissions list, judge queue and GitHub snapshot have nothing on it. Context: QubesOS/openqa-tests-qubesos#69, where marmarek saw the ABI errors against Arch testing and wrote that gui-agent-linux needs a rebuild.

## Models per step

| Step | Model | Record |
|---|---|---|
| Duplicate check, reproduction, template and repository setup, builds, all tests, proof README, plan, responses, fact sheet, mechanical text fixes | Claude Opus 5.5 | this lane's transcript: every assistant message on anthropic/claude-opus-5-5 (174 of 174 at 10:45Z, 8 of them ended in provider errors and were retried on the same model); no refusal fallback answered; Fable unavailable at start (family.note) |
| Issue text, first draft | Claude Opus 5.5 | prose_writer.py MODEL.txt: claude-opus-5-5 |
| Plan critique, two cut passes and reader tests on the issue, one on the proof README | GPT 6.3 Astra | COUNCIL/ARCH-XORG26-20261218-issue rounds 1-3, COUNCIL/ARCH-XORG26-20261218-proof round 1 (actual model recorded as gpt-6.3-astra) |
| Priority | pending | the orchestrator's priority judge (PRIORITY-QUESTION.md) |

No Gemini or GPT model wrote any submitted text or code. The test packages are builds of upstream code (release4.3 with #282 cherry-picked) and were not written by any model.

## Style-check warnings and answers

- Issue body (/srv/qubes-lab/runs/completion-20261212/ARCH-XORG26-20261218/checks/style-issue.txt): 0 failures, 1 warning. S6 long_sentence on the disclosure line: the disclosure must stay one sentence and names every step and model, so it stays as is.
- Proof README (/srv/qubes-lab/runs/completion-20261212/ARCH-XORG26-20261218/checks/style-proof-readme.txt): 0 failures, 0 warnings.
- Warnings fixed along the way: W11 identifier density in two sentences (rephrased before round 2), W12 possessives (cuts rejected in rounds 2 and 3), the lead naming a command (rewritten after round 1).

## Follow-ups (not in this issue)

- The template image 4.3.0-202608190001 has no pacman secret key, so upgrading archlinux-keyring prints `There is no secret key available to sign with` and new Arch packager keys are not locally signed (seen in logs/base-update-to-17-dec.log). This is the area of our QubesOS/qubes-issues#11350 and its fix PRs; worth checking there whether the template's first boot runs `pacman-key --init`.
- R4.3's default policy asks before `qubes.ClipboardPaste` between qubes (`90-default-gui-daemon.policy`); the GUI test used a temporary allow line for the test qube only.

## Cleanup

- perf2bm: the throwaway qubes e2e-archxorg26-inspect, -base, -repro, -fix, -udd and -upd are removed (0 qubes, 0 volumes left). The template `archlinux` was removed under /root/e2e/LOCK with SWAP.log lines (rpm -V unchanged; the first removal attempt removed nothing and has a NOTE line). The temporary policy file 29-e2e-archxorg26.policy was removed by the GUI script. The screen lock was restored to locked. The run folder /root/e2e/ARCH-XORG26-20261218 is removed.
- aws2: the scratch clones, worktrees, repository copies and downloads are deleted (see the last step of the lane notes).
- Lane dir on aws: logs/, issue/, checks/, scripts/, artifacts/ (the test packages, not for publishing), proof-for-publish/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/.

STATUS: done
