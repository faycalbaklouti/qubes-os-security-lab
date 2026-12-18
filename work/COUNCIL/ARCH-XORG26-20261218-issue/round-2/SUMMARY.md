# Council ARCH-XORG26-20261218-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 32 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/ARCH-XORG26-20261218-issue/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The issue reports a failure when updating an Arch Linux template. It identifies `xorg-server 26.1.0-4` as the affected version.

2. Arch Linux template updates fail for users updating to or running that package version. The exact failure is not stated.

3. Not stated.

4. Not stated.

5. What error does the update produce? Does the previous version work? Which Qubes package is involved, and what fix is proposed?

6. None. I read the entire title.

7. Yes, to see the failed update and confirm which package versions reproduce it. No such section is visible.

## body.md

Cut text: `/srv/lanes/council/ARCH-XORG26-20261218-issue/round-2/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Arch Linux template can't be updated since 18 Dec 2026: pacman and the Qubes updater both stop before they install anything." WITH "Since 18 Dec 2026, pacman and the Qubes updater both stop before installing anything in the Arch Linux template."
- REPLACE "The template still works, but it gets no updates at all." WITH "The template still works."
- REPLACE "Mine was a template that was up to date before 18 Dec, and it prints this instead:" WITH "A template up to date before 18 Dec prints this instead:"
- REPLACE "Changing the dependency lines is not enough. I forced the new server onto a throwaway copy of the template, and Xorg rejected both Qubes modules, so that qube had no GUI. The modules have to be rebuilt." WITH "Both Qubes modules need rebuilding. When I forced the new server onto a throwaway copy, Xorg rejected both modules and the qube had no GUI."
- REPLACE "As an interim workaround, add this line under `[options]` in the template's `/etc/pacman.conf`:" WITH "For now, add this under `[options]` in the template's `/etc/pacman.conf`:"
- REPLACE "It holds xorg-server and xorg-server-common at 21.1.26-1 and xf86-input-libinput at 1.5.0-1, and those three get no fixes while the line is there." WITH "Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1. All three miss fixes while held."
- REPLACE "xf86-input-libinput has to be held too, because 1.5.0-3 conflicts with the old server." WITH "Hold xf86-input-libinput too: 1.5.0-3 conflicts with the old server."
- REPLACE "Its description says Arch still had to correct xorg-server's provides. Arch did that in 26.1.0-2, so the versions the PR generates match what pacman sees." WITH "Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2, so the generated versions match what pacman sees."
- REPLACE "The PR cherry-picks cleanly onto `release4.3`, and I needed no other change." WITH "The PR cherry-picks cleanly onto `release4.3` without further changes."
- REPLACE "So R4.3 needs the PR on `release4.3` and a rebuilt qubes-vm-gui in the R4.3 repository." WITH "Backport the PR to `release4.3` and publish a rebuilt qubes-vm-gui in the R4.3 repository."
- REPLACE "First I updated the archlinux template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1). Then I ran `sudo pacman -Syu` against Arch's 18 Dec repositories and the current R4.3 repository." WITH "I updated the template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `sudo pacman -Syu` against Arch's 18 Dec and the current R4.3 repositories."
- REPLACE "The test qubes had no network, so pacman read a local copy of those repositories." WITH "The test qubes were offline, so pacman used local repository copies."

### Reader

1. The Arch Linux template on Qubes R4.3 can no longer install updates because Arch upgraded Xorg beyond the ABI versions supported by qubes-vm-gui. The report proposes backporting an existing PR and rebuilding the package, with a temporary workaround for users.

2. Anyone updating the affected Arch Linux template gets a dependency error from both pacman and the Qubes updater. The entire upgrade stops, including unrelated updates. Existing applications still work, but forcing the new Xorg version leaves the qube without a GUI.

3. The proposed backport of qubes-gui-agent-linux#282 generates exact ABI dependencies from the Xorg development package at build time. Rebuilding qubes-vm-gui against Xorg 26.1 produces compatible modules and matching package dependencies.

4. Relaxing the dependency limits alone would leave users with incompatible modules. The existing PR derives the requirements from the server used to build them, applies cleanly to `release4.3`, and passed the reported upgrade and GUI tests.

5. I’d check whether publishing the rebuilt package allows a clean upgrade from both a freshly installed template and a previously updated one. I’d also ask what will trigger future rebuilds when Arch changes the ABI again. The proof link still says `PROOF_URL`.

6. I would have skimmed these sentences:

   - “On `release4.3`, qubes-vm-gui accepts only video driver ABI up to 25.2, input ABI up to 24.4 and extension ABI 10.0 ([archlinux/PKGBUILD.in](https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/archlinux/PKGBUILD.in#L66-L68)).”
   - “Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1.”
   - “Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2, so the generated versions match what pacman sees.”
   - “Built against xorg-server-devel 26.1.0-4, the package requires exactly ABI 28.0, 26.0 and 11.0.”
   - “I updated the template to Arch's 17 Dec repositories (xorg-server 21.1.26-1, qubes-vm-gui 4.3.21-1), then ran `sudo pacman -Syu` against Arch's 18 Dec and the current R4.3 repositories.”
   - “Related: #7048 is the same break with xorg-server 21.1.1 in 2021.”
   - “#6333 is about rebuilding Arch packages when key dependencies are updated.”
   - “Written with AI assistance: I hit the error on my own Arch Linux template, and Claude Opus 5.5 reproduced it on Qubes OS 4.3.2, built and tested the PR and the workaround, and wrote this report, which GPT 6.3 Astra reviewed.”

7. There’s no collapsed “Testing and verification” section. The verification summary is already visible. I’d open “Decisive log lines” before approving the backport to check that Xorg actually loaded both rebuilt modules after the upgrade.
