# Council DOCS-REFRESH-20261221-0343, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round1.patch: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 92 s |
| reader docs.round1.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round1.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261221-0343/round-1/cut-docs.round1.patch` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Since 20 December 2026 the R4.3 `current` repository of dom0 has the fixes of every bulletin above except QSB-132." WITH "Since 20 December 2026, the R4.3 dom0 repository `current` has had all the fixes above except QSB-132."
- REPLACE "The stable `current` repository still has 4.3.21-1, so templates that use it still can't update" WITH "Templates using the stable `current` repository still can't update because it has 4.3.21-1"
- REPLACE "A source check on 12 December 2026 found no fix in Xen, and on 21 December 2026 the list of Xen advisories, up to XSA-552, still had none for this bug" WITH "The 12 December 2026 Xen source check found no fix. On 21 December 2026, no Xen advisory through XSA-552 covered this bug"
- DELETE "It doesn't change the ioreq code either."
- REPLACE "Of the two netback fixes, only XSA-546 was applied in the three QSB-129 packages, so a net qube on any of them, such as 6.18.66-2, still has the hash cache panic." WITH "The three QSB-129 packages include only the XSA-546 netback fix, so net qubes running any of them still have the hash cache panic."
- REPLACE "Upstream, XSA-546 was applied in the three QSB-129 kernel packages, such as `6.18.66-2`, built from `qubes-linux-kernel`." WITH "The three [QSB-129][qsb129] kernel packages built from `qubes-linux-kernel`, including `6.18.66-2`, contain the XSA-546 fix."
- DELETE "The Qubes bulletin is [QSB-129][qsb129]."
- REPLACE "No Qubes package carried XSA-549 at the check of 21 December 2026" WITH "As of 21 December 2026, no Qubes package carried XSA-549"
- REPLACE "Xen 4.19.6-9, which has the fix, reached the stable current repository on 20 December 2026." WITH "Xen 4.19.6-9 brought the fix to the stable current repository on 20 December 2026."
- REPLACE "If `rpm -q xen-hypervisor` still shows a version older than 4.19.6-8 after the update, name the testing repository:" WITH "If `rpm -q xen-hypervisor` still shows a version below 4.19.6-8, use the testing repository:"
- DELETE ", the bug this page describes"
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "This page lists the audit's confirmed security findings still unfixed upstream, highest priority first, with each project's response."
- REPLACE "Qubes kernels with the fix have been in the R4.3 testing repositories since 10 December, and in stable since 20 December" WITH "Fixed R4.3 kernels have been in testing since 10 December and in stable since 20 December"
- REPLACE "Kernels with the fix reached the R4.3 stable repositories on 20 December." WITH "Fixed kernels reached R4.3 stable on 20 December."
- REPLACE "Since 20 December 2026 the default dom0 repository, `current`, has the fixes of every update in the table below except QSB-132." WITH "Since 20 December 2026, the default dom0 repository, `current`, has had all the fixes below except QSB-132."
- REPLACE "It depends on exactly the X ABI versions that xorg-server 26.1.0-4 provides." WITH "Its X ABI requirements match xorg-server 26.1.0-4 exactly."

### Reader

1. This updates the security advisories and workaround instructions for Qubes OS 4.3 after the December 20 package releases. It distinguishes fixes available through normal updates from those still in testing or not yet packaged.

2. The existing instructions tell R4.3 users they need testing repositories for Xen and kernel fixes that are now available in stable. Arch Linux template users still can't update from stable, despite a rebuilt GUI package reaching testing.

3. It updates the package versions, repository status and installation advice across the README, advisories and workarounds. It also records the Arch package's arrival, recent Xen fixes and the unresolved fwupd review discussion. It doesn't change any software.

4. Users need to know whether a normal update protects them, whether they need a testing repository and which problems remain unresolved. An upstream fix, a packaged fix and a successfully tested update are different things.

5. I'd check the repository metadata against the stated versions and dates. I'd also ask about four apparent inconsistencies:
   - The README's verification step requires GUI daemon 4.3.21, but a normal stable update still installs 4.3.20.
   - The workarounds table says the other two netback bugs remain open, although the newer stable kernels fix XSA-547.
   - Advisory 45's table says “State on 17 December 2026” but contains a December 21 check.
   - The Arch proof page opens with a present-tense failure and only afterwards explains that the evidence predates the rebuilt package. Has anyone tested the actual 4.3.22-1 package yet?

6. I'd skim these sentences, particularly where the same history appears on several pages:

   > GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, on 20 December at 09:53, 15:53 and 21:56 UTC, and on 21 December at 04:15 UTC.

   > On 15 December 2026 the `stable-6.18` branch of qubes-linux-kernel moved to 6.18.68, and the package 6.18.68-1 was in current-testing.

   > Linux [7.3.9][cl739] and [6.12.122][cl612122] contain both fixes too, and their packages 7.3.9-1 and 6.12.122-1 were also in current-testing that day.

   > The Qubes bulletin is [QSB-129][qsb129].

   > On 16 December 2026 at 01:16 UTC, 4.19.6-8 and 4.19.6-9 were in the security-testing and current-testing repositories.

   > The current repository still had 4.19.6-7 ([log][fixstate]).

   > The 21 December fix state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

7. There is no “Testing and verification” section in the supplied text. I'd open one to check the repository evidence and see whether the rebuilt Arch package was tested. For this documentation change, I wouldn't need another reproduction of the underlying vulnerabilities.
