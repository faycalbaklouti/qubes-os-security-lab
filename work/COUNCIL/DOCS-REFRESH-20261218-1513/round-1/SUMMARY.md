# Council DOCS-REFRESH-20261218-1513, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 62 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-1513/round-1/cut-docs.patch` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In the window managers and the dom0 tools, which a second model family checked, it confirmed two `bug:low` bugs and no security issue." WITH "A second model family checked the window managers and dom0 tools. The audit confirmed two `bug:low` findings and no security issue there."
- REPLACE "The findings on the GUI daemon and Xorg had no check by a second model family, so the page lists them without details and claims no impact." WITH "No second model family checked the GUI daemon or Xorg findings, so the page omits details and claims no impact."
- REPLACE "Updates of the community Arch Linux template have failed since 18 December. Both pacman and the Qubes updater stop before installing anything, because" WITH "Since 18 December, pacman and the Qubes updater stop before installing anything in the community Arch Linux template because"
- REPLACE "the regression test that marmarek asked for on" WITH "the regression test marmarek requested on"
- REPLACE "the test failed in 5 of 5 runs on the kernels 7.3.9-1 and 6.18.66-2, and passed in 5 of 5 with the fix" WITH "the test failed all five runs on each kernel (7.3.9-1 and 6.18.66-2) and passed all five with the fix"
- REPLACE "Updates of the community Arch Linux template stop before installing anything, with pacman and with the Qubes updater." WITH "Both pacman and the Qubes updater stop before installing anything in the community Arch Linux template."
- REPLACE "The template keeps working, but it gets no updates." WITH "The template still works."
- REPLACE "In the Arch Linux template, run the update. When you are affected, it installs nothing. When you aren't, it updates the template:" WITH "Run this in the Arch Linux template. It updates the template unless the dependency check fails:"
- REPLACE "A template that you haven't updated since you installed it prints three" WITH "A template never updated since installation prints three"
- REPLACE "All three packages are needed. With only the two server packages, pacman stops with" WITH "If you hold only the two server packages, pacman stops with"
- REPLACE "This was tested on a template that was up to date on 17 December." WITH "The test used a template current on 17 December."
- REPLACE "The held packages stay at the versions you have, 21.1.26-1 and 1.5.0-1 in the test, and get no fixes while they are held." WITH "Held packages stay at their installed versions (21.1.26-1 and 1.5.0-1 in the test) and get no fixes."
- REPLACE "So keep this temporary: it worked on 18 December 2026, but later Arch updates could require the new X server." WITH "Use this temporarily. It worked on 18 December 2026, but later Arch updates may require the new X server."
- REPLACE "This was not tested: on 18 December 2026 the R4.3 repositories had no such package." WITH "Undo was untested: the R4.3 repositories had no such package on 18 December 2026."
- REPLACE "The open pull request [qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) targets `main`." WITH "Open PR [qubes-gui-agent-linux#282](https://github.com/QubesOS/qubes-gui-agent-linux/pull/282) targets `main`."
- REPLACE "In the window managers and the dom0 tools, which a second model family checked, the audit confirmed two `bug:low` bugs and no security issue." WITH "A second model family checked the window managers and dom0 tools. The audit confirmed two `bug:low` findings and no security issue there."
- REPLACE "The GUI daemon and Xorg tracks still lack that check, because the safety filters of both other providers declined or stopped their verifiers." WITH "The GUI daemon and Xorg still lack that check because both other providers' safety filters declined or stopped verification."
- DELETE "This page holds the measurements, the change and its tests."
- REPLACE "The new test in qubes-core-admin's integration tests" WITH "The new qubes-core-admin integration test"
- REPLACE "The test ran from the RPM built from the branch, with the runner of the repository." WITH "The repository's runner ran the test from the branch-built RPM."
- REPLACE "The maintainer asked on that PR for a test in the repository. The pull request with the test is [QubesOS/qubes-core-admin#1048](https://github.com/QubesOS/qubes-core-admin/pull/1048)." WITH "The maintainer requested an in-repository test on that PR. [QubesOS/qubes-core-admin#1048](https://github.com/QubesOS/qubes-core-admin/pull/1048) adds it."
- DELETE " (QubesOS/qubes-issues#2055)"

### Reader

1. This is the 18 December update to the Qubes OS security audit. It documents a workaround for blocked Arch Linux template updates, reports the results and limits of the dom0 input audit, and connects test records to their upstream issues and pull requests.

2. Community Arch Linux template users can't install updates because the new X server provides newer module ABIs than `qubes-vm-gui` accepts. Xfce users who enable focus stealing prevention can still have new qube windows take focus in three cases. The device attachment prompt interprets device names as markup. The text also mentions Whonix qubes shutting down without warning.

3. It adds instructions to recognize the Arch update failure, temporarily hold three packages, verify that updates work and remove the hold once a compatible package ships. It corrects the audit coverage statement, documents the Whonix regression test results and replaces internal identifiers in the proof index with repository names and issue or PR numbers.

4. Holding only the two X server packages leaves a dependency conflict with `xf86-input-libinput`. Holding all three let both update methods complete and the GUI work after restarting. The audit limits its conclusions to the two areas that received independent review.

5. I'd check whether the workaround also works on a template never updated since installation. The text describes that failure but reports a workaround test only on a template current on 17 December. How can users tell when the repository has a compatible build and it's time to remove the hold? I'd also check that the new links resolve and ask what “Item 06 (c)” refers to now that the index no longer identifies its parent audit.

6. I would have skimmed these sentences:

   > A second model family checked the window managers and dom0 tools.

   > The audit confirmed two `bug:low` findings and no security issue there.

   Both recur in the coverage update after the README.

   > This page holds the measurements, the change and its tests.

   > The test ran from the RPM built from the branch, with the runner of the repository.

   > Models used: text and undo tests by Claude Fable 5.2, revisions by Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, findings and patches by the models named in the linked records.

   > The boot tests in section 15 and the lines about them by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

   > Section 26 by Claude Opus 5.5 from its linked record, reviewed by GPT 6.3 Astra.

7. There is no “Testing and verification” section in the supplied text. I'd open the linked Arch test record because the workaround deliberately leaves three packages without fixes, and I'd want to see exactly which starting versions and GUI functions were tested.
