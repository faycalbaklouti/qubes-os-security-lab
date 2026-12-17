# Council FINDINGS-UPSTREAM-STATUS-20261217, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 50 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 53 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217/round-3/cut-docs-prose.patch` (11 cuts applied, 0 not found in the text).

### Cuts

- DELETE "dom0's title bar and colored frame identify the qube."
- REPLACE "Shown live on the dom0 display with `qubes-gui-daemon` 4.3.18 and with 4.3.20, the update that fixed QSB-128:" WITH "Shown live on the dom0 display with `qubes-gui-daemon` 4.3.18 and 4.3.20 (the QSB-128 fix):"
- REPLACE "The Qubes Security Team issued [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt) for this issue on 17 December 2026." WITH "The Qubes Security Team issued [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt) on 17 December 2026."
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "The audit's confirmed security findings still awaiting an upstream fix appear first, by descending priority, with each project's response."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "We sent two pull requests that night. Neither has been reviewed yet." WITH "Neither of the two pull requests we sent that night has been reviewed yet."
- REPLACE "On Linux 6.12 the race showed up only with bridged vifs, not with the routing a Qubes net qube does." WITH "On Linux 6.12 the race appeared only with bridged vifs, not with Qubes net qube routing."
- DELETE "No reply yet. "
- REPLACE "The fwupd pull request is written and waits for its final check before posting. fwupd, " WITH "The fwupd pull request is written and awaits its final check before posting. "
- REPLACE "The report never had an advisory page, so the answer is at the top of its [proof page](../../proofs/xen__x86-fred-pv-ibpb-entry/README.md)." WITH "The report had no advisory page, so the answer heads its [proof page](../../proofs/xen__x86-fred-pv-ibpb-entry/README.md)."
- DELETE "The original description and runs below remain unchanged as the record of the report."

### Reader

1. This updates the audit’s record of which security findings have been reported, which maintainers have answered and which fixes users can install. It records the QSB-132 fix and retracts a separate Xen FRED finding that Xen considers intended behaviour.

2. The tracker gives Qubes users and maintainers outdated information. It still says the window-frame fix is awaiting review and several reports haven’t been sent. Readers could also mistake the retracted Xen finding for a confirmed security issue.

3. It updates the status of 101 findings, including 12 fixed upstream and two still unreported. It records that `qubes-gui-daemon` 4.3.21 contains the QSB-132 fix but hasn’t reached stable, updates the related advisories and indexes, and adds the Xen team’s response to the affected proof page.

4. Grouping unresolved findings by priority and maintainer response makes it easier to see what still needs attention. Distinguishing a merged fix from an installable one helps users decide whether they still need a workaround.

5. I’d check three things before merging:
   - The Split GPG entry sits under “Maintainer reaction, no fix,” defined as no fix in progress, although it links a submitted fix awaiting review. Which category should cover that case?
   - The Windows PV entry says there’s been no `xenvbd` commit since November, but the verification note says the repository was inaccessible. When was that claim last verified?
   - Does the rest of the retracted FRED proof page still present its original security interpretation as current? The opening paragraph after the correction appears to do so.

6. I would have skimmed these sentences:

   > The fixed findings follow at the end.

   > The revision he asked for and our answer went out on 16 December.

   > We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.

   > The issues the index linked that day, with their states, are in [`github-issues-2026-12-14.json`](github-issues-2026-12-14.json).

   > Claude Opus 5.5 wrote the note on the Xen security team's answer, and GPT 6.3 Astra reviewed it.

7. There’s no “Testing and verification” fold in the supplied text. I would read “How this was checked” because the reliability of the status counts and the limits of the upstream checks are what matter for this update.
