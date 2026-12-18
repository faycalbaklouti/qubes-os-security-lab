# Council ARCH-XORG26-20261218-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/ARCH-XORG26-20261218-issue/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports an update failure in the Arch Linux template. It identifies `xorg-server` version `26.1.0-4` as the affected package version.
2. Users updating an Arch Linux template encounter a failure. The exact error is not stated.
3. Not stated.
4. Not stated.
5. What error does the update produce? Can it be reproduced on a clean template, and does the proposed fix allow the update to complete without breaking GUI applications?
6. None.
7. Yes. I'd want to see the failed update and a successful retry with the fix. No such section is visible here.

## body.md

Cut text: `/srv/lanes/council/ARCH-XORG26-20261218-issue/round-3/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That day Arch's `[extra]` repository got xorg-server 26.1.0-4, which provides newer X ABI versions than qubes-vm-gui accepts." WITH "Arch added xorg-server 26.1.0-4 to `[extra]` that day. Its X ABIs exceed qubes-vm-gui's limits."
- REPLACE "pacman refuses the whole update:" WITH "On a fresh install:"
- REPLACE "When I forced the new server onto a throwaway copy, Xorg rejected both modules and the qube had no GUI." WITH "Forcing the upgrade on a throwaway copy left the qube without a GUI: Xorg rejected both modules."
- REPLACE "After that, `sudo pacman -Syu` and the Qubes updater update everything else." WITH "`sudo pacman -Syu` and the Qubes updater then update everything else."
- REPLACE "This is a partial upgrade, so keep it temporary." WITH "Keep this partial upgrade temporary."
- REPLACE "Hold xf86-input-libinput too: 1.5.0-3 conflicts with the old server." WITH "xf86-input-libinput 1.5.0-3 conflicts with the old server."
- REPLACE "Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2, so the generated versions match what pacman sees." WITH "Arch fixed xorg-server's ABI provides in 26.1.0-2, so the generated versions match what pacman sees."
- REPLACE "The PR cherry-picks cleanly onto `release4.3` without further changes. So R4.3 needs the PR on `release4.3` and a rebuilt qubes-vm-gui in the R4.3 repository." WITH "The PR cherry-picks cleanly onto `release4.3`. R4.3 needs that backport and a rebuilt qubes-vm-gui in its repository."
- REPLACE "First I updated the archlinux template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1). Then I ran `pacman -Syu` as root against Arch's 18 Dec repositories and the current R4.3 repository. The test qubes were offline, so pacman used local repository copies." WITH "I updated the template to Arch's 17 Dec packages (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `pacman -Syu` as root against Arch's 18 Dec repositories and the current R4.3 repository. The offline qubes used local repository copies."
- REPLACE "With the rebuilt package, the upgrade completed." WITH "The upgrade succeeded with the rebuilt package."
- REPLACE "With the `IgnorePkg` line, the updater exited with status 0, and a terminal opened after a restart." WITH "With `IgnorePkg`, the updater exited with status 0 and a terminal opened after a restart."
- REPLACE "Related: #7048 is the same break with xorg-server 21.1.1 in 2021. #6333 is about rebuilding Arch packages when key dependencies are updated." WITH "Related: #7048 covers the same failure with xorg-server 21.1.1 in 2021. #6333 covers rebuilding Arch packages when key dependencies change."

### Reader

1. Arch Linux’s Xorg update on 18 December broke upgrades in Qubes 4.3 Arch templates. The report asks for an existing GUI agent PR to be backported and the rebuilt package published for R4.3.

2. Users of both fresh and previously updated Arch templates cannot install updates through pacman or the Qubes updater. The existing GUI still works, but forcing the upgrade leaves the qube without a GUI.

3. PR #282 derives the three X ABI dependencies from the Xorg version used at build time and requires an exact match. The proposed backport and rebuild would let R4.3 users upgrade to Xorg 26.1.

4. Xorg rejected both existing Qubes modules when the upgrade was forced, so relaxing the dependency limits alone would leave users with a broken GUI. Deriving the dependencies at build time keeps them consistent with the modules actually built.

5. Can the R4.3 repository publish the rebuilt package in time for users to upgrade both together? I’d also check that a fresh template and a template using the temporary package holds can both complete a full upgrade with the published package and retain a working GUI. The proof link still reads `PROOF_URL`.

6. I skimmed these sentences:
   - “On `release4.3`, qubes-vm-gui accepts only video driver ABI up to 25.2, input ABI up to 24.4 and extension ABI 10.0 ([archlinux/PKGBUILD.in](https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68)).”
   - “Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1.”
   - “I updated the template to Arch's 17 Dec packages (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `pacman -Syu` as root against Arch's 18 Dec repositories and the current R4.3 repository.”
   - “Related: #7048 covers the same failure with xorg-server 21.1.1 in 2021.”
   - “#6333 covers rebuilding Arch packages when key dependencies change.”

7. There is no “Testing and verification” fold. The visible testing paragraph answers my main questions. I’d open “Decisive log lines” before approving the backport to confirm that Xorg loaded both rebuilt modules after the upgrade.
