# Council DOCS-REFRESH-20261218-1513, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 49 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-1513/round-2/cut-docs.patch` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The [audit of input diversion in dom0][input-div] asked whether a qube can divert keyboard or pointer input from the window you meant." WITH "The [dom0 input audit][input-div] asked whether a qube can divert keyboard or pointer input from the intended window."
- REPLACE "Xfce's opt-in focus stealing prevention lets new qube windows take the focus in three cases, and the device attachment prompt reads device names as markup." WITH "New qube windows bypass Xfce's opt-in focus stealing prevention in three cases. The device attachment prompt reads device names as markup."
- REPLACE "The audit reported it as [#11425][i11425], and [WORKAROUNDS.md §26][w-26] has the tested workaround." WITH "The audit reported [#11425][i11425]. See [WORKAROUNDS.md §26][w-26] for the tested workaround."
- REPLACE "the test failed in all five runs on each of the kernels 7.3.9-1 and 6.18.66-2, and passed in all five with the fix" WITH "the test failed all five runs on each kernel (7.3.9-1 and 6.18.66-2) and passed all five with the fix"
- REPLACE "Proof, from bare-metal Qubes OS 4.3.2: [record](../proofs/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/README.md)." WITH "[Test record on bare-metal Qubes OS 4.3.2](../proofs/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/README.md)."
- REPLACE "Run this in the Arch Linux template. It updates the template unless the dependency check fails:" WITH "Run this in the Arch Linux template. It updates it unless the dependency check fails:"
- REPLACE "You are affected if it stops with these three `breaks dependency` lines:" WITH "You're affected if it stops with these three errors:"
- REPLACE "Then run `sudo pacman -Syu` or the Qubes updater again." WITH "Rerun `sudo pacman -Syu` or the Qubes updater."
- REPLACE "The test used a template that was up to date on 17 December, not one that was never updated." WITH "The test used a template up to date on 17 December, not a never-updated one."
- REPLACE "Use this temporarily. It worked on 18 December 2026, but later Arch updates may require the new X server." WITH "This temporary workaround worked on 18 December 2026. Later Arch updates may require the new X server."
- REPLACE "If it stops with the three `breaks dependency` lines again, no fixed `qubes-vm-gui` is in the R4.3 repository yet, so put the line back." WITH "If the three `breaks dependency` lines return, the R4.3 repository still lacks a fixed `qubes-vm-gui`. Put the line back."
- REPLACE "Removing the line once a fixed package is out was not tested: the R4.3 repositories had none on 18 December 2026." WITH "Removal after a fix was untested: the R4.3 repositories had no fixed package on 18 December 2026."
- REPLACE "The GUI daemon and Xorg tracks still lack that check, because the safety filters of both other providers declined or stopped verification." WITH "The GUI daemon and Xorg tracks still lack that check because both other providers' safety filters declined or stopped verification."
- REPLACE "The pull request is" WITH "PR:"

### Reader

1. This is the 18 December update to the Qubes OS security lab documentation. It covers blocked Arch Linux template updates, the results of the dom0 input audit, and a regression test for unexpected Whonix shutdowns. It also connects existing test records to their upstream pull requests.

2. Users of the community Arch Linux template can't install updates because the new Xorg server provides ABI versions that `qubes-vm-gui` rejects. Whonix qubes can shut down without warning. In dom0, new qube windows can bypass Xfce's optional focus protection, and the device attachment prompt interprets device names as markup. The audit established no security impact for those two findings.

3. The documentation adds a tested workaround for Arch users, including how to recognize the failure, verify the workaround and undo it. It corrects the audit coverage statement, reports the Whonix regression test results and replaces internal identifiers in the proof index with repository names and upstream references.

4. Holding three packages lets Arch users install other updates while waiting for a rebuilt GUI package. Holding only the two Xorg server packages leaves an input driver conflict. The audit distinguishes independently checked findings from those still awaiting review so readers can tell which conclusions the evidence supports.

5. I'd check three things before merging:
   - Does the workaround apply to a template that has never been updated? The diagnosis covers that case, but the workaround was tested only on a previously updated template.
   - Does the permanent fix section still describe the R4.3 repository accurately, and do the undo instructions cover both dependency error formats?
   - Is the Xfce finding correctly attributed to `qubes-gui-daemon` in the proof index? The coverage page says the window manager review was completed but the GUI daemon review was not.

6. I would have skimmed these sentences because they repeat information already given or describe the document itself:

   > The audit reported [#11425][i11425].

   > The [audit notes](audits/input-diversion-2026-12-18.md) of 18 December cover all four tracks.

   > A second model family checked the window managers and dom0 tools.

   > The audit confirmed two `bug:low` findings and no security issue there.

   > This page holds the measurements, the change and its tests.

   > The maintainer asked on that PR for a test in the repository.

7. No “Testing and verification” section is visible in the supplied text. I'd open the linked Arch test record because the workaround deliberately leaves three packages without fixes, and I'd want to confirm exactly which updates and GUI operations succeeded.
