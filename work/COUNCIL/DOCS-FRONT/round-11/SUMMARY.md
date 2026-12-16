# Council DOCS-FRONT, round 11 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 29 cuts applied, 1 not found | - | - | 59 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut SECURITY.md: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 0 not found | - | - | 313 s |
| reader SECURITY.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 257 s |
| cut advisories-README.md: openai/gpt-6.3-astra | 34 cuts applied, 0 not found | - | - | 52 s |
| reader advisories-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-11/cut-README.md` (29 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The fix for a fourth (rank 11) is in a `qubes-db` update that is still in R4.3 `current-testing`." WITH "A fourth fix (rank 11) is in a `qubes-db` update still in R4.3 `current-testing`."
- DELETE "Sections 1b and 1c add the findings of 12 and 14 December."
- REPLACE "If you run Qubes OS, install the [official updates](#1a-official-qubes-updates-for-issues-listed-here) first." WITH "Install the [official updates](#1a-official-qubes-updates-for-issues-listed-here) first."
- REPLACE "For the rest, the [self-checks and workarounds][workarounds] show whether you are affected and give a tested workaround where one exists." WITH "For other issues, see the [self-checks and tested workarounds][workarounds] where available."
- REPLACE "Each trace lists the packages used. Most traces of 4 to 10 December ran on a lab that had not yet installed the newer `security-testing` packages of those days, as the [package record](#package-versions-behind-the-live-tests) explains." WITH "Each trace lists its packages. Most runs from 4 to 10 December lacked the newer `security-testing` packages available then (see the [package record](#package-versions-behind-the-live-tests))."
- REPLACE "dom0 draws the title bar and colored frame so that the user can tell which qube a window belongs to." WITH "dom0's title bar and colored frame identify the qube."
- REPLACE "The panel button keeps the qube's colored icon, and no window was made to look like a window of another qube or of dom0." WITH "The panel button keeps the qube's colored icon. The test did not impersonate another qube or dom0."
- REPLACE "To protect your system now, use the [self-checks and tested workarounds][workarounds]. They need no rebuilt packages, but not every finding has a workaround." WITH "The [self-checks and tested workarounds][workarounds] need no rebuilt packages. Not every finding has a workaround."
- REPLACE "All four bulletins below say the issues affect every supported Qubes OS release." WITH "All four bulletins say every supported Qubes OS release is affected."
- REPLACE "The fixed kernels and GUI daemon had not reached it yet. They were in `current-testing` and `security-testing`." WITH "The fixed kernels and GUI daemon were still in `current-testing` and `security-testing`, not `current`."
- REPLACE "The page `04-MEDIUM` keeps its file path in folder `02` so that existing links keep working. It is there only because this repository showed the bug in a test harness and not live. That is the bar of this repository, not an assessment by Qubes." WITH "`04-MEDIUM` keeps its path in folder `02` to preserve links. Its placement reflects this audit's harness-only evidence, not a Qubes assessment."
- REPLACE "QSB-130 of 15 December 2026 covers the Xen advisories XSA-537 and XSA-538, which no report in this repository describes. No bulletin has come out after it (checked 15 December 2026)." WITH "QSB-130, the latest bulletin as of 15 December 2026, came out that day and covers XSA-537 and XSA-538. Neither is reported here."
- REPLACE "These were submitted on 12 December. They are hardening-class problems in the installer, early boot and build system." WITH "The 12 December submissions concern hardening the installer, early boot and build system."
- REPLACE "A related pull request of this audit, [qubes-core-admin-linux#254][pr-qubes-core-admin-linux-254], was merged into `main` on 15 December." WITH "Our related PR [qubes-core-admin-linux#254][pr-qubes-core-admin-linux-254] merged into `main` on 15 December."
- REPLACE "These went out early on 14 December. All five were tested on Qubes OS 4.3.2 nested under KVM." WITH "All five went out early on 14 December and were tested on Qubes OS 4.3.2 nested under KVM."
- DELETE "This affects users who restore an untrusted backup this way and later run `qubesctl` for that qube."
- REPLACE "Three reports were added to folder `02`, all rated LOW. They appear in the [advisory index][advisories], outside the ranked tables above." WITH "Folder `02` gained three LOW reports, listed in the [advisory index][advisories] but not ranked above."
- REPLACE "Nine reports were added: five to folder `02` and four to the new folder `04` for community projects. All nine appear in the [advisory index][advisories], outside the ranked tables above." WITH "The [advisory index][advisories] gained nine reports not ranked above: five in folder `02` and four in the new community projects folder `04`."
- REPLACE "The new [submissions page][submissions] lists every issue and PR the audit opened, with its current state. On the morning of 14 December it included eleven new PRs for bugs that users had reported." WITH "By the morning of 14 December, the new [submissions page][submissions] included eleven new PRs for user-reported bugs."
- DELETE "The most relevant come first."
- REPLACE "One advisory often bundles several fixes. Each row names the main one and says how far the proof goes. The advisory has the rest." WITH "For advisories with several fixes, each row gives the main fix and the limits of the proof."
- REPLACE "On 11 December 2026 the audit added hardware runs on bare-metal Qubes OS 4.3.2 ([Traces 57 to 65][traces]) and deep audits of community projects." WITH "The bare-metal runs used Qubes OS 4.3.2 ([Traces 57 to 65][traces])."
- REPLACE "Six open upstream Qubes PRs were run live on bare-metal Qubes OS 4.3.2 before and after ([Trace 66][t66]). Each stock build showed the problem and each PR fixed it in the paths exercised." WITH "On bare-metal Qubes OS 4.3.2, all six open upstream Qubes PRs fixed the problems seen in the stock builds on the tested paths ([Trace 66][t66])."
- REPLACE "Some claims were refuted or downgraded in that round and are kept visible in those pages." WITH "Those pages retain the refuted and downgraded claims."
- REPLACE "Several items in folder `02` belong to kinds of bug that Qubes has issued bulletins for. They stay in folder `02` because a matching precedent is not enough for folder `01` of this repository. That folder also needs a default or very common setup, a live before-and-after run on Qubes OS 4.3.2, and a finished hostile review by both review models." WITH "Several folder `02` reports have Qubes bulletin precedents. Precedent alone does not meet the folder `01` requirements listed in section 2."
- REPLACE "The same mapping for more reports is in the [bulletin table of the folder 02 index][a2-index-bulletins]." WITH "The [folder 02 bulletin table][a2-index-bulletins] covers more reports."
- REPLACE "These runs, [Trace 46][t46] and [Trace 47][t47] of 9 and 10 December, covered the 73 advisories of that time, not the reports added since." WITH "[Trace 46][t46] and [Trace 47][t47] of 9 and 10 December covered only the 73 advisories available then."
- REPLACE "The [coverage ledger of 12 December 2026][coverage] says which repositories were audited, and which were not and why. It has 369 records, and by its count every component that Qubes OS R4.3 ships was audited." WITH "The [coverage ledger of 12 December 2026][coverage] lists 369 records, including reasons for exclusions. It reports coverage of every component shipped in Qubes OS R4.3."
- REPLACE "The record below names the runs that did use newer packages, either installed or as signed binaries run from a temporary directory." WITH "The record identifies runs with newer packages installed or signed binaries run from a temporary directory."

### Reader

1. This is the public record of an independent security audit of Qubes OS 4.3.2. It ranks eleven findings reproduced on running systems, explains which fixes users can install, and links to evidence, workarounds and upstream submissions. It also covers optional components and community projects.

2. Qubes users can lose protections they believe are still active. For example, named disposables can lose firewall rules after a restart, and a compromised qube can continue receiving microphone audio after the user detaches it. Some findings affect default installations; others require particular hardware, optional software or a compromised component. Three of the eleven ranked findings have official bulletin fixes.

3. The README presents the findings alongside their impact, evidence, fix status and available workarounds. The 16 December entry adds three LOW reports. What else changed relative to the previous README is not stated.

4. The ranking helps users decide what to address first. Separating official updates from proposed patches and distinguishing live tests from simulations helps readers judge what protection they have and how much confidence to place in each result.

5. I'd check whether the package availability and upstream status still match the linked sources. I'd also ask why some default-installation findings appear outside the main ranking, particularly the stale firewall rules for preloaded disposables. The folder criteria explain part of that distinction, but I couldn't readily tell how the eleven were selected. Finally, I'd check that readers can distinguish a patch marked “verified” from one tested end to end without having to remember the opening definition.

6. I skimmed the following sentences because they repeated information, described the audit process, or gave historical details I would look up only when reviewing that particular finding:

   - “Each linked advisory lists the commits, measurements and test counts.”
   - “The DoS-only XSA-547 follows Linux `stable`.”
   - “QSB-127 was revised and signed again on 7 December.”
   - “Both bulletins were checked on 8 December 2026 at commit `61a418d387ff` on the main branch of `QubesOS/qubes-secpack`, and two Qubes Security Team keys sign each of them.”
   - “`04-MEDIUM` keeps its path in folder `02` to preserve links.”
   - “Both Qubes issues are closed as completed: `#11315` on 10 December and `#11328` on 12 December.”
   - “Neither is reported here.”
   - “By the morning of 14 December, the new submissions page included eleven new PRs for user-reported bugs.”
   - “Each linked advisory lists the commits, versions and test counts.”
   - “Dual review passed `0001` to `0018`.”
   - “The later `0019` came from one of the two review models and passed a separate review by the other, after a fix to its commit message.”
   - “Dual review passed this commit.”
   - “All 33 Xen driver files were read line by line.”
   - “Code review: 18/18 PASS in round 2, after round 1 found 4 patches needing changes.”
   - “Dual review: 12/12 PASS.”
   - “Dual review, round 3: 8/8 PASS.”
   - “Dual review completed.”
   - “14 newly audited repositories, 7 of them clean.”
   - “15 patches across 38 repositories.”
   - “Dual review, round 3: 7/7 PASS.”
   - “Dual review, round 3: 15/15 PASS.”
   - “Dual review, round 3: 11/11 PASS.”
   - “Dual review, round 3: 12/12 PASS.”
   - “Dual review: 10/10 PASS.”
   - “The package record below gives the exact builds.”
   - “The last hostile review round produced Advisories 63 to 65 and 24 patches in `patches/verified/final-completion-20261212/`.”
   - “Those pages retain the refuted and downgraded claims.”
   - “Section 1a has their details.”
   - “One item moved to folder `01` on 8 December 2026: the title-bar issue, now `08-MEDIUM`.”
   - “It moved after live Trace 42 (the installed 4.3.18, and the signed 4.3.20 binary run from a temporary directory) and after two placement reviews that both said "promote, MEDIUM".”
   - “All 238 repositories were audited.”
   - “It produced no new item for folder `01` on that day.”
   - “On 8 December 2026 one of its items, the title-bar issue, moved to folder `01` after live Trace 42 (08-MEDIUM, rank 9).”
   - “The 405 verified patch files of 10 December are in `patches/verified/`, beside the later bundles.”

7. There is no collapsed section called “Testing and verification” in this README. I'd open the package record because the introduction says most early runs lacked newer security-testing packages. For an individual fix, I'd follow its proof link to check the before-and-after results and whether the tested package was actually installed.

## SECURITY.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-11/cut-SECURITY.md` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "There is no confidentiality guarantee for any finding of this audit."

### Reader

1. This is the security and publication policy page (`SECURITY.md`) for `faycalbaklouti/qubes-os-security-lab`. It explains that every finding, trace, patch, and retraction in the repository is published openly with no confidentiality guarantee because the audit ran on third-party AI APIs, points readers to the main indexes and evidence boundaries, and highlights withdrawn patches, refuted claims, upstream submissions, and the four official Qubes Security Bulletins that take precedence over parts of the repo. It also states the bar for contacting the Qubes security team and clarifies that credentials appear only in an encrypted GnuPG archive whose passphrase is not stored in the repository.

2. Not stated. This file is the rendered `SECURITY.md` page itself rather than a change description, so it does not say what is wrong with the current `SECURITY.md` in the repository or whom that affects.

3. Not stated in the text itself, since it is only the rendered `SECURITY.md` page. Comparing it against the current `SECURITY.md` in the repository shows a restructure from long bullet lists into shorter headed sections and tables, updating the trace range from `26-56` to `26-66` and adding `QSB-129`, `docs/submissions.md`, `advisories/retracted/README.md`, the 14 December status note, the `ops/secrets/resume-secrets.tar.gpg` explanation, and the AI model-disclosure footer, while dropping the old inline counts of 35 issues and 36 PRs and the explicit list of withdrawn patch numbers.

4. Not stated. The page gives the reason for the repository's open-publication policy, not why `SECURITY.md` itself was rewritten or organized this way.

5. Before merging, I would check or ask about six things:

   First, the opening link to `README.md#1a-official-qubes-updates-for-issues-listed-here` points to an anchor that does not exist in `README.md` right now (`## 1.` goes straight to `### 1b.` and `### 1c.`, while the QSB updates sit in top blockquotes). Because `verification/maintainer-triage/check_index.py` strips `#` fragments when checking links, automated checks will not catch this. I would confirm whether a companion `README.md` change is adding that heading or ask for the link to point to an existing target.

   Second, the footer credits cuts on this page to Gemini 4 Neon. Repository policy in `ops/RESUME.md` and `ops/agents/` states that Gemini models never write or edit user-facing docs such as `SECURITY.md` or `README.md`. I would ask whether a Claude model actually made those edits or whether Gemini edited the file directly against repo policy, and confirm whether the `Models used:` format still matches the current disclosure convention for tracker pages.

   Third, neither "Where to start" nor "Evidence levels" mentions `proofs/README.md`, even though `README.md` explicitly sends readers there for real-system end-to-end runs and `proofs/` now holds over 300 PR and issue proof folders. Stopping the evidence summary at Traces 26 to 66 leaves out the post-12 December proof records.

   Fourth, "Reports sent upstream" links `verification/maintainer-triage/github-issues-2026-12-10.json` even though `verification/maintainer-triage/README.md` and `check_index.py` already use `github-issues-2026-12-14.json`. That section also covers only GitHub issues and PRs without mentioning mailing-list reports tracked in `docs/audit-completion-and-submission-manifest-2026-12-11.md`, which `docs/submissions.md` notes are listed separately.

   Fifth, "Withdrawn patches" frames `patches/WITHDRAWN.md` around only the 18 historical third-pass and fourth-pass bundles plus the two second-pass patches, while `README.md` and `verification/verified-patches/expansion/README.md` record newer withdrawals (such as the advisory 20 `@dispvm` patch and the bridge-device patch). Similarly, the "Where to start" entry for `patches/verified/README.md` leads with the 10 December count of 405 patch files without noting that `patches/verified/` now holds over 500 `.patch` and `.diff` files across later bundles, and without repeating the `README.md` caveat that "verified" includes build and harness checks rather than only live end-to-end runs.

   Sixth, the issue numbers `#9717`, `#11308`, `#11315`, `#11316`, and `#11328` appear as bare unlinked numbers without naming `QubesOS/qubes-issues`. In a repo that tracks issues across many upstream projects, qualifying or linking them would avoid ambiguity.

6. Sentences I skimmed or would have skipped:

   - "An embargo would only leave users and maintainers behind anyone who can read the logs of the AI providers this audit used."
   - "Three pages keep live Qubes OS 4.3.2 tests apart from source-bound compiler and sanitizer proofs: the [workaround index](advisories/WORKAROUNDS.md), the [reproducers](reproducers/README.md) and the [verified patch suite](patches/verified/README.md)."
   - "Traces 57 to 66 ran on bare metal."
   - "Traces 40, 48 and 53 ran in isolated nested-Xen test machines, and 46 and 47 are harness runs on the build host."
   - "Traces 49 and 50 ran compiled Win64 and QEMU `master` binaries outside Qubes."
   - "All 18 historical third-pass and fourth-pass bundles there are withdrawn in full, and so are the two second-pass patches that it lists as still withdrawn."
   - "The same page lists the repaired patches that are back in `patches/`."
   - "The verified patch suite replaces the historical [third-pass](patches/third-pass/README.md) and [fourth-pass](patches/fourth-pass/README.md) drafts."
   - "The [submissions page](docs/submissions.md) lists every issue and pull request this audit opened, with its current state."
   - "The [issue and PR tracker for maintainers](verification/maintainer-triage/README.md) holds the inventory of 11 December 2026 ([JSON snapshot of 10 December](verification/maintainer-triage/github-issues-2026-12-10.json)), with a newer count of 14 December at its top."
   - "For linked issues that this audit did not open, such as `#9717` and `#11308`, follow the links in the tracker."

7. There is no "Testing and verification" section (or any collapsed section) in this text, so there is nothing to open. If this were submitted in a pull request, I would open a testing section only to check whether links and heading anchors were validated against the current `README.md` and whether `check_index.py` passed.

## advisories-README.md

Cut text: `/srv/lanes/council/DOCS-FRONT/round-11/cut-advisories-README.md` (34 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These reports come from an independent, AI-assisted security audit of Qubes OS 4.3.2. They are lab reports, **not official Qubes Security Bulletins**." WITH "These independent, AI-assisted Qubes OS 4.3.2 audit reports are **not official Qubes Security Bulletins**."
- REPLACE "To protect your system, install the [official Qubes updates][readme-1a] first, then [check your system and apply tested workarounds][workarounds-here]." WITH "Install the [official Qubes updates][readme-1a] first, then [check your system and apply tested workarounds][workarounds-here]."
- REPLACE "The [ranked overview][ranked] lists these nine reports at ranks 1 to 5 and 7 to 10, with evidence and fixes for each." WITH "See the [ranked overview][ranked], ranks 1 to 5 and 7 to 10, for evidence and fixes."
- REPLACE "Evidence: the [pre-fix Qubes 4.3.2 traces][traces], each with the package versions it ran on." WITH "The [pre-fix Qubes 4.3.2 traces][traces] list the package versions tested."
- REPLACE "That placement is the bar of this repository, not an assessment by Qubes: QSB-127 covers [04-MEDIUM][a2-04]." WITH "Placement reflects this repository's criteria, not Qubes' assessment: QSB-127 covers [04-MEDIUM][a2-04]."
- REPLACE "The [Xen IO-APIC crash][a2-45] is here too. It lets a compromised HVM qube stop the whole computer" WITH "The [Xen IO-APIC crash][a2-45] lets a compromised HVM qube stop the whole computer"
- DELETE ", which share the number 67,"
- REPLACE "In a default dom0, and in qubes with passwordless root, members of `%qubes` can already run any command as root without a password. The rule is `NOPASSWD: ALL` in `/etc/sudoers.d/qubes`. This matters for the reports about bugs inside one qube." WITH "For bugs within one qube, note that `%qubes` members already have passwordless root for all commands in a default dom0 and qubes with passwordless root (`NOPASSWD: ALL` in `/etc/sudoers.d/qubes`)."
- REPLACE "Four leaks were confirmed live, in forum topics 35168, 19141 with its GUI method, 3354 with its OpenVPN GUI method, and 13749 for `sys-dns`. See [Trace 45][t45] for `sys-dns`." WITH "Live tests confirmed four leaks: topics 35168, 19141 (GUI), 3354 (OpenVPN GUI) and 13749 (`sys-dns`, [Trace 45][t45])."
- REPLACE "Added on 15 December 2026, this folder covers third-party and community projects running on Qubes OS, not Qubes OS itself. Each project's trust model determines the rating." WITH "Added on 15 December 2026, this folder covers third-party and community projects, not Qubes OS itself."
- REPLACE "Three reports cover [qubes-mcp][qubes-mcp] 1.2.0. All three were shown live on bare-metal Qubes OS 4.3.2 and remained unfixed upstream on 15 December 2026." WITH "All three [qubes-mcp][qubes-mcp] 1.2.0 findings were shown live on bare-metal Qubes OS 4.3.2 and remained unfixed upstream on 15 December 2026."
- REPLACE "The fourth, [01-MEDIUM][a4-01], is about the first two tester drops of the community OpenBSD 8.0 template, which ship without OpenBSD's fix for a buffer overflow in the DNS resolver." WITH "[01-MEDIUM][a4-01] covers the first two tester drops of the community OpenBSD 8.0 template, which lack OpenBSD's fix for a DNS resolver buffer overflow."
- REPLACE "The seven retracted advisories are: `00b`, `00c`, `00e`, `00f`, `03` and `06` from folder `01`, and `19` from folder `02`. They remain unchanged." WITH "The seven retracted advisories remain unchanged: `00b`, `00c`, `00e`, `00f`, `03` and `06` from folder `01`, and `19` from folder `02`."
- REPLACE "They cover the analyzed findings of the 73 advisories of that time: the 66 older reports in folders `01` to `03` and the 7 pages retracted later." WITH "They cover the findings analyzed in the 73 advisories then available: 66 in folders `01` to `03` and 7 later retracted."
- REPLACE "Each of the 66 older reports links to its check, which uses standalone C and Python harnesses and ELF disassembly." WITH "Each of the 66 older reports links to its check using standalone C and Python harnesses and ELF disassembly."
- REPLACE "The [overview][readme-pc] describes the five paths in detail." WITH "The [overview][readme-pc] details all five paths."
- REPLACE "All 9 C bugs remain verified in upstream source. Their fixes in [`patches/verified/`][patches] were built with `-Werror` and tested under ASan and UBSan." WITH "All 9 C bugs are verified in upstream source. The [fixes][patches] were built with `-Werror` and tested under ASan and UBSan."
- REPLACE "Other Xen advisories describe the same defects as more of them:" WITH "Other Xen advisories match these defects:"
- REPLACE "The [recorded traces][traces] and the [reproducers][reproducers] document the exact scope of each test." WITH "The [traces][traces] and [reproducers][reproducers] document each test's scope."
- REPLACE "The newest, QSB-130, covers the Xen advisories XSA-537 and XSA-538, which no report here describes." WITH "The newest, QSB-130, covers XSA-537 and XSA-538, neither reported here."
- REPLACE "Four of these bulletins cover issues described here:" WITH "Four bulletins match these reports:"
- REPLACE "The full mapping is in the [overview][readme-map] and in the [index of folder `02`][a2-index-bulletins]." WITH "See the [overview][readme-map] and [folder `02` index][a2-index-bulletins] for the full mapping."
- REPLACE "See the [submissions page][submissions] for the current status of every issue and pull request this audit opened, and the [ranked overview][ranked] for finding status." WITH "The [submissions page][submissions] tracks every issue and pull request this audit opened. The [ranked overview][ranked] tracks findings."
- DELETE "The dated entries below track upstream and repository changes."
- REPLACE "The `11322-*-main.patch` files are superseded on `main` but remain available at their original links." WITH "The original links still serve the `11322-*-main.patch` files superseded on `main`."
- REPLACE "Both were rebased onto `73933dd1f5` on 8 December 2026 and replace the older files." WITH "Both were rebased onto `73933dd1f5` on 8 December 2026, replacing the older files."
- REPLACE "Rebased, re-authored and passed by both reviewers:" WITH "Rebased and re-authored:"
- REPLACE "That verification used container builds and tests, not live runs." WITH "Builds and tests ran in containers, not live."
- REPLACE "**[Traces 48 to 50][traces]: booted Xen, Windows binaries under Wine, and QEMU object tests.**" WITH "**[Traces 48 to 50][traces].**"
- REPLACE "Found and verified live: [58-HIGH-OPTIN][a2-58]" WITH "Verified live: [58-HIGH-OPTIN][a2-58]"
- REPLACE "The empirical research on `/dev/xen/*` permissions for [#9717][i9717] was published with a booted Stage-1 `IOCTL_EVTCHN_STATUS` prototype" WITH "The published study of `/dev/xen/*` permissions for [#9717][i9717] included a booted Stage-1 `IOCTL_EVTCHN_STATUS` prototype"
- REPLACE "All 54 weak-evidence repositories were reviewed as well ([summary][doc-baremetal])." WITH "All 54 weak-evidence repositories were reviewed ([summary][doc-baremetal])."
- REPLACE "The final completion wave added three reports to folder `02`, with their 24 patches in [`final-completion-20261212/`][p-final]." WITH "Folder `02` gained three reports with 24 patches in [`final-completion-20261212/`][p-final]."
- REPLACE "For `qubes-core-admin-client#545` the test used a hand-port to 4.3.36." WITH "`qubes-core-admin-client#545` was tested with a hand-port to 4.3.36."

### Reader

1. This is an index of an independent security audit of Qubes OS 4.3.2. It directs users to official updates and tested workarounds, distinguishes live findings from modeled results, and records which earlier claims the audit withdrew.

2. Qubes users can lose inherited firewall restrictions, continue transmitting microphone audio after detaching the microphone, or see windows without their identifying borders. Some custom VPN configurations leak traffic. The page doesn't consistently say which problems remain on a fully updated installation.

3. The page organizes reports into five folders, summarizes the strongest live evidence, links fixes and workarounds, and distinguishes the audit's findings from official Qubes bulletins. What changed from the previous version is not stated.

4. The classification helps readers distinguish problems demonstrated on common installations from findings that require optional components, have weaker evidence, or concern third-party projects. Keeping retractions visible lets readers check which earlier claims still stand.

5. I'd check why `06` appears among both the active and retracted reports, and whether the links make clear that these are different findings. I'd also check whether the qualifications on the instruction-pointer results are prominent enough: 22 newer reports weren't covered, and some earlier results came from models. Finally, I'd check that users can tell which fixes have shipped and which are still patches in this repository.

6. I skimmed or would have skipped these sentences:

   > Five reports were added on 15 December: 67-LOW and 67-MEDIUM-OPTIN 69-LOW-OPTIN, 75-LOW and 76-MEDIUM-OPTIN.

   > Three more were added on 16 December: 77-LOW, 78-LOW and 79-LOW-UPSTREAM.

   > See the runnable suite and full ledger for the 12 mechanisms `M1` to `M12`.

   > Other Xen advisories match these defects: XSA-542 as `11327-06`, XSA-548 as `11327-04`, XSA-550 as `11327-03` and, in part, XSA-551 as `11327-05` (mapping).

   > XSA-546 credits Jiwoo Kim, and XSA-544 lists no credit.

   > XSA-544 says its issue "was disclosed in public" and XSA-546 that its issue "was (also) reported in public".

   > Models used: text of this page by Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5 and cuts by GPT 6.3 Astra.

   > Review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

7. There's no “Testing and verification” section to open. I'd follow the linked traces for the highest-ranked findings and the instruction-pointer ledger to check that the summaries match the evidence.
