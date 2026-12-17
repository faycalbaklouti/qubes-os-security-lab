# Council FINDINGS-UPSTREAM-STATUS-20261217-DELTA, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut delta2.patch: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader delta2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## delta2.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217-DELTA/round-2/cut-delta2.patch` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "This page lists the audit's confirmed security findings still open upstream, highest priority first, and each project's response."
- REPLACE "the mail of this audit and the code of the projects" WITH "the audit's mail and the projects' code"
- REPLACE "Reported, and no maintainer has answered yet." WITH "Reported, but no maintainer has answered."
- REPLACE "The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git." WITH "The xenbits.xen.org website showed a bot check, so we read the Windows PV driver repositories via Git."
- REPLACE "Every issue and PR the audit opened, with its state, is on the generated [submissions page](../../docs/submissions.md)." WITH "The generated [submissions page](../../docs/submissions.md) lists every audit issue and PR and its state."
- REPLACE "The [14 December snapshot](github-issues-2026-12-14.json) lists the issues the index linked that day and their states." WITH "The [14 December snapshot](github-issues-2026-12-14.json) lists the index's linked issues and their states."
- REPLACE "It rejects links to any other issue there." WITH "It rejects all other issue links there."
- REPLACE "is a separate, runnable example of a limited but honest before/after test." WITH "is a separate, runnable before/after test with limited scope."

### Reader

1. This updates the audit’s upstream status page after the fwupd firmware verification report was submitted. It also clarifies how the maintainer tracker checks issue links and which files it skips.

2. Maintainers reading the tracker would still see the fwupd finding as unreported, even though the pull request is open. The underlying flaw lets a compromised UpdateVM stage firmware in dom0, but the shipped Qubes OS 4.3.2 package already has a protective patch.

3. It links fwupd/fwupd#11617, moves the finding from “Not reported yet” to “No reaction yet,” and adjusts the counts while keeping the total at 101. It records that the Windows PV driver repositories were checked through Git and moves the link-check rules next to the instructions for running the check.

4. Git provided access when the Xen website presented a bot check. The text doesn’t say why the link-check documentation moved, though it’s easier to find beside the command.

5. I’d check that fwupd/fwupd#11617 still had no maintainer response at the stated time, that the counts match the individual entries, and that `check_index.py` implements the documented exceptions. Does the opening sentence mean to exclude merged but unreleased fixes, which the table still includes?

6. I would have skimmed these sentences:

   > The fixed findings follow at the end.

   > The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository.

   > Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories.

   > Patch 26's real-source regression is a separate, runnable example of a limited but honest before/after test.

7. There’s no “Testing and verification” section in the supplied text. I’d read “How this was checked” and look for the link-check result, since those are the relevant checks for this documentation update.
