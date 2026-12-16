# Council DOCS-FRONT, round 10 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 27 cuts applied, 0 not found | - | - | 63 s |
| reader README.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 46 s |
| cut SECURITY.md: ai-gateway/gemini/gemini-4-neon | 4 cuts applied, 0 not found | - | - | 272 s |
| reader SECURITY.md: ai-gateway/gemini/gemini-4-neon | ok | 2 | not stated: 2, 3 | 228 s |
| cut advisories-README.md: openai/gpt-6.3-astra | 38 cuts applied, 0 not found | - | - | 55 s |
| reader advisories-README.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 29 s |

RESULT: blocking (4 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 10, so hold the item for the orchestrator with the reader's gaps.

## README.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-10/cut-README.md` (27 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", most important first"
- REPLACE "Each effect below was observed on a running system, and its trace lists the packages it ran with." WITH "Each trace lists the packages used."
- REPLACE "Each row links its advisory, which has the commits, measurements and test counts behind the row." WITH "Each linked advisory lists the commits, measurements and test counts."
- REPLACE "The states of issues and pull requests were checked on 15 December 2026." WITH "Issue and PR status checked 15 December 2026."
- REPLACE "after the microphone is detached (default install, after the microphone was attached)" WITH "after the microphone is detached (default install)"
- REPLACE "all 5.00 s of the 5.00 s of that audio played after the detach" WITH "all 5.00 s of audio played after the detach"
- REPLACE "User-made setups: fix them with the workarounds." WITH "Use the workarounds."
- REPLACE "Software in the qube keeps, with no time limit, access that the user granted for a few minutes, while Qubes shows it as blocked." WITH "Software in the qube keeps the temporary access indefinitely."
- REPLACE "After the firewall of a running qube was tightened, an ongoing `ping` kept getting replies." WITH "An ongoing `ping` kept getting replies."
- REPLACE "dom0 draws the title bar and colored frame so that the user can tell which qube a window belongs to." WITH "dom0 identifies each window's qube by its title bar and colored frame."
- REPLACE "Qubes has published four bulletins that fix issues described in this repository. Each of them says that all supported Qubes OS releases are affected." WITH "All four bulletins below say the issues affect every supported Qubes OS release."
- DELETE "None is an official Qubes bulletin."
- REPLACE "Each was tested on Qubes OS 4.3.2 nested under KVM, as its row describes." WITH "All five were tested on Qubes OS 4.3.2 nested under KVM."
- DELETE "The upgrade row compared the official and a patched upgrade tool, starting from R4.2.4, and the Btrfs row compared the system with and without an LVM devices file."
- DELETE "For both rows only a denial of service was shown."
- REPLACE "They are not in the ranked tables above, and the [advisory index][advisories] lists them all." WITH "All nine appear in the [advisory index][advisories], outside the ranked tables above."
- REPLACE "17 open security issues and PRs got a first paragraph that says on what grounds each one is a security issue." WITH "17 open issues and PRs now explain their security impact in the first paragraph."
- REPLACE "Each row links its advisory, which has the commits, versions and test counts behind the row." WITH "Each linked advisory lists the commits, versions and test counts."
- REPLACE "It needs a stubdomain that is already compromised, and the booted proof ran" WITH "The booted proof ran"
- REPLACE "Later, the fixes for qubes-shared-folders, shaker, ansible-qubes, qubes-pass, qubes-screenshooter and qubes-keepass ran end to end on bare-metal Qubes OS 4.3.2. Their proofs:" WITH "Six fixes later ran end to end on bare-metal Qubes OS 4.3.2:"
- DELETE "They gave three reasons."
- DELETE "Zero indirect branches in key binaries."
- REPLACE "Together: 204/204 + 34/34 = 238/238 audited repositories." WITH "All 238 repositories were audited."
- DELETE "A `git ls-remote` check on 5 Dec found only `qubes-gui-daemon` moved, to `4d8c2519ec`."
- REPLACE "All of these are code, build and model reviews. None of them is a live test." WITH "These are code, build and model reviews, not live tests."
- DELETE "The record below names the models, the rounds and the results."
- REPLACE "Round 2 gives code PASS for all six revised files, which are the published ones now." WITH "Round 2 passed all six published revisions."

### Reader

1. This is an independent security audit of Qubes OS 4.3.2. It ranks eleven problems reproduced on running systems, explains which ones Qubes has fixed, and points users to workarounds and maintainers to the evidence. It also covers optional components and community projects.

2. Qubes users can lose protections they think are still active. For example, a named disposable can lose its firewall rules after a reboot, and a compromised qube can keep receiving audio after the user disconnects its microphone. Other findings require particular configurations or a compromised component, which the individual reports describe.

3. The README brings together the findings, official updates, proposed fixes, workarounds and test results. What changed from the previous README is not stated.

4. The ranking puts the most important demonstrated problems first. The separate tables distinguish common installations from optional setups, and the evidence notes explain what the lab actually demonstrated. The rationale for keeping so much submission history on the front page is not stated.

5. I'd check the package availability and upstream status against the dates given. I'd also ask whether the nine reports added on 15 December have been considered for the ranked tables. The Windows storage finding, for example, is easy to miss under “Recent changes.” Finally, I'd check why the QEMU series is listed under “verified fix” when only 24 of 26 IDE tests passed.

6. I would have skipped these sentences:

   - “QSB-127 was revised and signed again on 7 December.”
   - “Both bulletins were checked on 8 December 2026 at commit `61a418d387ff` on the main branch of `QubesOS/qubes-secpack`, and two Qubes Security Team keys sign each of them.”
   - “The page `04-MEDIUM` keeps its file path in folder `02` so that existing links keep working.”
   - “17 open issues and PRs now explain their security impact in the first paragraph.”
   - “A script refreshes it from GitHub.”
   - “On the morning of 14 December it included eleven new PRs for bugs that users had reported.”
   - “For rank 1, we opened a duplicate of our declined PR qubes-vmm-xen#227, #228, on 11 December and closed it with an apology on 12 December.”
   - “The row of source fixes for the earlier linked issues covers several reports, among them one in folder `03` and one retracted, and links the advisory index instead.”
   - “All 33 Xen driver files were read line by line.”
   - “Dual review completed.”
   - “It produced no new item for folder `01` on that day.”
   - “It also says which published patch files were rebased when upstream moved.”

7. There is no collapsed section called “Testing and verification.” I'd open the package record and the individual proof links for the findings I was reviewing, especially where the tests used older packages or needed help from the lab.

## SECURITY.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-10/cut-SECURITY.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE "This audit sent every discovery, verification pass and patch through external AI APIs. After that, the audit cannot keep any finding confidential."
- DELETE "users can apply at once"
- DELETE "Each level establishes something different: a live test, a source-bound test, or a patch that only applies."
- DELETE "The submissions page has the current state of each issue and pull request this audit opened."

### Reader

1. This is the repository's `SECURITY.md` policy page for the Qubes OS security audit lab. It explains why all findings, workarounds, patches, and retractions are published openly without confidentiality (because commercial AI APIs were used), directs readers to the main index pages, and summarizes evidence boundaries, withdrawn or retracted material, upstream tracking, official Qubes Security Bulletins, and encrypted credential storage.

2. Not stated. The file is a standalone policy document (`SECURITY.md`) rather than a change description, so the text itself does not say what is wrong today or whom it affects.

3. Not stated in the text itself. Comparing this rendered page against the current `SECURITY.md` in the repository shows that it restructures the dense bulleted document into shorter sections and tables, adds links to `docs/submissions.md`, `advisories/retracted/README.md`, and `ops/secrets/README.md`, expands coverage to bare-metal Traces 57 to 66 and QSB-129, corrects the outdated claim that no credentials are committed in the repository by explaining `ops/secrets/resume-secrets.tar.gpg`, and adds a model-attribution and AI-assistance footer.

4. Not stated. The text justifies the audit's open-publication policy (an embargo would lag behind anyone with access to AI provider logs), but it does not explain why `SECURITY.md` itself is rewritten or organized this way.

5. Before merging, I would check or ask the following:
   - **Broken `README.md` anchor:** Both the opening paragraph and the "Official Qubes bulletins" section link to `README.md#1a-official-qubes-updates-for-issues-listed-here`, which does not exist in `HEAD:README.md` (currently `README.md` puts the QSB updates in top blockquotes and jumps from section 1 straight to `### 1b`). Because `verification/maintainer-triage/check_index.py` strips `#fragment` before validating local links, CI will not catch this. I would check whether a companion `README.md` change in the same PR adds that heading, or ask for both links to target an existing section.
   - **Stale snapshot and misleading wording in "Reports sent upstream":** The second paragraph links the older `github-issues-2026-12-10.json` snapshot and repeats the 11 December counts (37 issues, 38 PRs), even though `verification/maintainer-triage/README.md` already tracks `github-issues-2026-12-14.json` (which `check_index.py` enforces) and lists much newer totals at its top, while `docs/submissions.md` lists 113 issues and 176 PRs. Also, describing `#9717` and `#11308` as "the other linked issues" right after the 37-issue count is misleading because both are already counted inside those 37; what makes them distinct is that they were opened by other people and therefore do not appear on `docs/submissions.md`. I would ask to update the snapshot link and clarify that distinction (or drop the stale 11 December sub-counts).
   - **Missing link to `proofs/` and partial trace caveats:** The repository now contains over 300 per-item proof pages under `proofs/` for work after 12 December, yet neither "Where to start" nor "Evidence levels" mentions `proofs/`. Under "Evidence levels", the trace summary only covers Traces 26 to 66 and omits caveats on earlier traces (such as retracted Trace 20 and standalone-model Traces 18 to 22) as well as Trace 37's synthetic sysfs sandbox; I would check whether that omission is intentional and whether `Traces 40, 48 and 53` should be described more accurately given that Trace 48 is a QEMU `q35` boot of upstream `xen.git` `staging`.
   - **Disconnected antecedent across sections:** Under "Why everything is published", the first sentence refers back to "those providers", even though the entire "Where to start" table sits between the confidentiality callout and that heading. I would ask to make that section self-contained or fold the point directly into the confidentiality section to remove repetition.
   - **Whitespace glitches:** There is a leading space on the first line under "Why everything is published", a double space between "workarounds" and "and" in the next paragraph, a trailing space on the first line under "Evidence levels", and a double space before "For the other linked issues" under "Reports sent upstream".
   - **CI checks and attribution footer:** I would verify `verification/maintainer-triage/check_index.py`, `test_index.py`, and `secret_scan.py` pass on the branch (the `QubesOS/qubes-issues` URLs removed from `SECURITY.md` still exist in `verification/maintainer-triage/README.md`, so the issue-inventory check should stay green). I would also verify that the model names listed in the `Models used:` line (such as `GPT 6.3 Astra`) match the actual authoring and review records and follow the repository's intended AI-disclosure format for top-level docs.

6. Sentences I skimmed or would have skipped:
   - "So all verified findings, the workarounds  and minimal defensive patches are published here."
   - "The users and maintainers of Qubes OS, Xen, Linux and QEMU can apply mitigations immediately."
   - "Check the evidence level before you use a finding or a patch."
   - "Traces 57 to 66 ran on bare metal."
   - "Traces 40, 48 and 53 ran in isolated nested-Xen test machines, and 46 and 47 are harness runs on the build host."
   - "Traces 49 and 50 ran compiled Win64 and QEMU `master` binaries outside Qubes."
   - "It tracks 37 issues in `QubesOS/qubes-issues`, plus one linked only in its log, and 38 PGP-signed security and bug-fix pull requests to `QubesOS/*`."
   - "Many of them have changed state since."
   - "[Section 1a of the overview](README.md#1a-official-qubes-updates-for-issues-listed-here) shows how to check for these updates and install them."
   - "Models used: text of this page by Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5."

7. There is no "Testing and verification" section (or any collapsed section) in this file. Because this is the rendered `SECURITY.md` policy page rather than a PR description, I would not expect a "Testing and verification" fold inside it; I would look for link, anchor, and `check_index.py` verification in the pull request description instead.

## advisories-README.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-10/cut-advisories-README.md` (38 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These are the reports of an independent, AI-assisted security audit of Qubes OS 4.3.2, sorted into five folders." WITH "These reports come from an independent, AI-assisted security audit of Qubes OS 4.3.2."
- REPLACE "Every report separates what was shown live from what was verified in source code or in standalone models." WITH "Each report distinguishes live results from source checks and standalone models."
- REPLACE "69 reports outside folder `01`: hardening bugs outside the threat model, and issues in opt-in components. Some are inside the threat model but fall short of the evidence or impact that folder `01` needs. Others stayed here after the placement reviews. QSB-127 covers one of them, [04-MEDIUM][a2-04]." WITH "69 reports: hardening bugs outside the threat model, opt-in components and other findings excluded from folder `01`."
- REPLACE "7 pages that were once listed as advisories and were later retracted" WITH "7 former advisories"
- REPLACE "The counts were taken on 15 December 2026." WITH "Counts as of 15 December 2026."
- REPLACE "The nine reports of this folder are ranks 1 to 5 and 7 to 10 of the [ranked overview][ranked], which says for each one how it was shown and what fixes it." WITH "The [ranked overview][ranked] lists these nine reports at ranks 1 to 5 and 7 to 10, with evidence and fixes for each."
- REPLACE "A qube keeps receiving microphone audio after the microphone is detached." WITH "A qube keeps receiving audio after microphone detachment."
- REPLACE "It also holds some reports that passed all three checks of folder `01` but stayed here after the placement reviews, for the reasons in the [precedent mapping][readme-map]." WITH "Some reports passed all three checks for folder `01` but stayed here after review. The [precedent mapping][readme-map] explains why."
- REPLACE "That placement is the bar of this repository, not an assessment by Qubes: QSB-127 covers [04-MEDIUM][a2-04] of this folder." WITH "These are this repository's criteria, not Qubes' assessment. QSB-127 covers [04-MEDIUM][a2-04]."
- DELETE "The folder has 69 reports."
- REPLACE "The frontier, 124-repository saturation and post-saturation passes of 3 to 5 December 2026 produced part of them." WITH "Some reports came from the frontier, 124-repository saturation and post-saturation audits of 3 to 5 December 2026."
- REPLACE "Check the proof section of each report for what ran live, what ran in a harness and what came from source review." WITH "Each report's proof section distinguishes live tests, harness runs and source review."
- REPLACE "In a default dom0, and in qubes with passwordless root, members of `%qubes` can already run any command as root without a password. The rule is `NOPASSWD: ALL` in `/etc/sudoers.d/qubes`. This matters for the reports about bugs inside one qube." WITH "For bugs within one qube, remember that `%qubes` members already have passwordless root for all commands in default dom0 and qubes with passwordless root (`NOPASSWD: ALL` in `/etc/sudoers.d/qubes`)."
- REPLACE "The last one is in [Trace 45][t45]." WITH "See [Trace 45][t45] for `sys-dns`."
- REPLACE "This folder was added on 15 December 2026. It holds security findings in third-party and community projects that run on Qubes OS, not in Qubes OS itself, and rates each under the trust model of its own project." WITH "Added on 15 December 2026, this folder covers third-party and community projects running on Qubes OS, not Qubes OS itself. Each project's trust model determines the rating."
- REPLACE "Three of its four reports are about [qubes-mcp][qubes-mcp] 1.2.0. Each of those was shown live on bare-metal Qubes OS 4.3.2, and none is fixed upstream (checked 15 December 2026)." WITH "Three reports cover [qubes-mcp][qubes-mcp] 1.2.0. All three were shown live on bare-metal Qubes OS 4.3.2 and remained unfixed upstream on 15 December 2026."
- REPLACE "Seven pages were once listed as advisories and were later retracted:" WITH "The seven retracted advisories are:"
- REPLACE "They are kept unchanged for the record." WITH "They remain unchanged."
- REPLACE "They cover the analyzed findings of the 73 advisories of that time: the 66 older reports in folders `01` to `03` and the 7 pages retracted later." WITH "They cover findings from all 73 advisories at the time: 66 in folders `01` to `03` and 7 later retracted."
- REPLACE "The [runnable suite][pc-suite] and the [full ledger][pc-ledger] with its 12 obscure mechanisms `M1` to `M12` have the details." WITH "See the [runnable suite][pc-suite] and [full ledger][pc-ledger] for the 12 mechanisms `M1` to `M12`."
- REPLACE "The steps of the QWT chain were later shown one at a time in a live Windows 11 qube, not as a chain." WITH "Later live tests in a Windows 11 qube showed individual QWT steps, not the full chain."
- REPLACE "Three early claims of a complete attack chain were withdrawn. The source bugs behind them were confirmed and are fixed in the verified patch suite." WITH "Three early attack-chain claims were withdrawn. The verified patch suite fixes the confirmed source bugs."
- REPLACE "All 9 underlying C source bugs remain verified in upstream source." WITH "All 9 C bugs remain verified in upstream source."
- REPLACE "This covers the closed [#11327][i11327]." WITH "Closed issue: [#11327][i11327]."
- REPLACE "This covers [#11317][i11317] and [#11323][ar-19], both closed." WITH "Closed issues: [#11317][i11317] and [#11323][ar-19]."
- REPLACE "The claim of an unassisted chain from a malicious archive to a child qube, at bulletin level, is withdrawn" WITH "The bulletin-level claim of an unassisted chain from a malicious archive to a child qube is withdrawn"
- REPLACE "Other bulletins are close precedents for several more reports, for example:" WITH "Other close precedents include:"
- REPLACE "The current state of every issue and pull request this audit opened is on the [submissions page][submissions]. The [ranked overview][ranked] gives the current state of the findings it lists. The folds below keep the history: what changed upstream and in this repository on each day." WITH "See the [submissions page][submissions] for the current status of every issue and pull request this audit opened, and the [ranked overview][ranked] for finding status. The dated entries below track upstream and repository changes."
- REPLACE "So the `11322-*-main.patch` files of this repository are superseded on `main`. They are kept so that links keep working." WITH "The `11322-*-main.patch` files are superseded on `main` but remain available at their original links."
- REPLACE "On 8 December 2026 upstream released `v4.3.4` (`ec6e82998c`) on `main` and `release4.3`, so `release4.3` now has the fix too." WITH "Upstream released `v4.3.4` (`ec6e82998c`) on 8 December 2026, bringing the fix to both `main` and `release4.3`."
- REPLACE "On `main` that covers the limit part of the first commit in this repository's `s5b` patch for [42-MEDIUM][a2-42]. So the `main` file was rebased and keeps only the user-name check." WITH "On `main` this supersedes the limit checks in the first `s5b` commit for [42-MEDIUM][a2-42]. The rebased patch keeps only the user-name check."
- DELETE "The pull request does not change the user-name handling."
- DELETE "Non-blocking Fable notes: the `verify_hdr()` vs `sanitize_hdr()` typo in the message of `qubesdb` `s6` commit 2/2, and `rpm_spec/core-dom0.spec.in` `%files` if building an RPM from `pass2-unified/qubes-core-admin-main.patch`."
- REPLACE "Kernel: Qubes `stable-6.18` is kernel 6.18.66 since 5 December 2026." WITH "Qubes `stable-6.18` moved to 6.18.66 on 5 December 2026."
- REPLACE "The final pass of the day added four reports to folder `02`:" WITH "Four reports joined folder `02`:"
- REPLACE "Trace 64 tested the Devuan fail-open, but a same-build retest showed that its before-and-after comparison had used two different ways of stopping the daemon." WITH "A retest on the same build showed that Trace 64's Devuan fail-open comparison stopped the daemon differently before and after."
- REPLACE "The final completion wave added three reports to folder `02`, with their 24 patches in [`final-completion-20261212/`][p-final]." WITH "Folder `02` gained three reports and [24 patches][p-final]."
- REPLACE "Refuted in this wave:" WITH "Refuted:"

### Reader

1. This is an index of an independent security audit of Qubes OS 4.3.2 and community projects. It tells readers which findings were demonstrated on live systems, where to find fixes and workarounds, and which earlier claims were withdrawn.

2. Qubes users can lose firewall restrictions after a `qubesd` restart, receive audio in a qube after disconnecting its microphone, or see windows without their usual security markings. Users of certain community VPN and DNS configurations can leak traffic. The page also describes kernel crashes and isolation failures, with different prerequisites and levels of evidence. It doesn't consistently say which problems still affect fully updated systems.

3. The page groups reports into five folders, summarizes the nine findings in common Qubes configurations, links the evidence and fixes, and distinguishes official bulletins from the audit's assessments. What changed relative to the previous README is not stated.

4. The classification helps readers distinguish risks in common installations from those requiring optional components or unusual configurations. Separating live results, models and withdrawn claims helps readers judge what the evidence actually establishes.

5. I'd check whether each of the nine leading reports makes its current fix status clear. I'd also ask why `06` appears both in the live findings and the retraction list, which reports passed all three admission checks but stayed in folder `02`, and whether the four advisories accounting for five pre-fix paths are clearly identified. I'd verify the counts and links against the individual reports.

6. I would have skimmed these sentences:

   > Some reports came from the frontier, 124-repository saturation and post-saturation audits of 3 to 5 December 2026.

   > Advisories `32` to `36` are the frontier audits of 3 December 2026.

   > They cover fwupd, qubes-pciback, input-proxy, split-ssh, pdf-converter, imgconverter and video-companion.

   > They also cover Whonix onion-grater, sdwdate and qubes-whonix, and notification-proxy, pipewire-qubes, qubes-rpm-oxide and qubes-manager.

   > Advisories `51` to `57` came from the expansion of 9 and 10 December 2026 to 204 Qubes, Whonix, Kicksecure, contrib and Mirage repositories and 34 top-used third-party community repositories.

   > Advisories `58` to `65` followed from 10 to 12 December.

   > Five more came on 15 December: `67-LOW` and `67-MEDIUM-OPTIN`, which share the number 67, `69-LOW-OPTIN`, `75-LOW` and `76-MEDIUM-OPTIN`.

   > Other Xen advisories describe the same defects as more of them: XSA-542 as `11327-06`, XSA-548 as `11327-04`, XSA-550 as `11327-03` and, in part, XSA-551 as `11327-05` (mapping).

7. There is no “Testing and verification” section to open. I'd follow the individual evidence links for the findings I was checking, especially where the lab assisted the demonstration or only part of a chain was tested live.
