# DOCS-PROOFS-09-A2: 26 proof READMEs rewritten

All 26 pages are rewritten in docs.patch, against tracker main `e9d24e08` (BASE.txt). Each page now leads with what was shown, when, and where the raw logs are, and a dated status paragraph says what happened to the pull request or issue up to 18 December 2026. All three council rounds were clean, and a separate review of the four corrections made after round 3 was clean as well. Every fenced block and every pipeline "Models used for each step" section is copied byte for byte from the base page by a script, and no file was renamed, added or removed.

Writer: Claude Opus 5.5. The writer gate fell back from Fable 5.2 at the start (family.note, 2026-12-18T04:21:38Z). Skills loaded 2026-12-18T04:22Z: clear-human-communication, qubes-description-quality, qubes-code-quality, qubes-submission-council. No context compaction happened in this lane.

The predecessor DOCS-PROOFS-09 left no folder on the lab host, so nothing of it could be reused.

## In this folder

| File | What it is |
|---|---|
| docs.patch | `git diff e9d24e08 -- <26 files>`: 26 README.md files, 1,089 insertions and 711 deletions |
| BASE.txt, FILES.txt | the base commit and the 26 paths |
| renders/<page>/ | before-desktop-light.png, after-desktop-light.png and after-phone-light.png for each page |
| PLAN.md | the options and the page shape chosen before the rewrite |
| RESPONSES.md | an answer to every council cut and every reader point, rounds 1 to 3 and the post-round review |
| postfix-review.md, postfix-review-2.md | the artifacts of the review of the corrections made after round 3 |
| anchors.txt | the heading anchors of the old pages that the new pages don't have, and the search that found no live link to them |
| checks/ | the final render check, style-check and phone-width table measurement of the 26 pages |
| NOTES.md | lane notes |

The council records are in ../COUNCIL/DOCS-PROOFS-09-A2/round-1 to round-3 and ../COUNCIL/DOCS-PROOFS-09-A2-postfix/round-1 and round-2.

For the publisher: `git apply --check` of docs.patch passes on the base, and on today's tracker main `12c74076`, 7 commits later, none of which touches the 26 files.

## What changed per file, and facts corrected

Every page now has the same shape as the published DOCS-PROOFS-03-A2 pages: an H1 that says what the record shows, a lead, a dated status paragraph with links to newer records, then Result, How it was tested or Environment, Not covered and Files. Tables were reshaped to fit a 390 px phone. Lab qube names, the lab host name, "L0", "Evidence tier" and the internal status "DRAFT_NEEDED" are gone from the prose; the logs keep them, and the pages say so where the names matter. Each page ends with "Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra" (with ", other steps as in the table above" where a pipeline table exists) and the disclosure sentence.

| Page | What changed, and facts corrected |
|---|---|
| mgmt-salt unique-disp-mgmt-qube | Corrected "PR planned": the tested tree `4a8501ba` went on qubes-mgmt-salt#50 on 14 Dec as `81774bc7`; on 16 Dec the PR was replaced by `68feb57d` (tree `2875bb75`), a different fix that keeps the name and fails on an existing qube; the newer record tests that tree. The "Am I affected" text now says that the random name belongs to the tested fix and that an existing `disp-mgmt-<target>` qube makes the current PR fail. Issue qubes-issues#11412 linked. The `#environment` anchor is kept. |
| notification-proxy 24 | Issue qubes-issues#11355 added; the tested commit `c2bb0bf0` went on the PR as `350494ef` with the same tree `259f669e`. Results table merged into three columns (stock and reverted gave the same results); the full error strings are quoted below it. The `#first-head-ba5b801d-12-dec-2026` and `#the-same-failure-on-main` anchors are kept. |
| extra-rpm-keys | Status added: qubes-qubes-release#38 and qubes-anaconda#42 closed by marmarek on 16 Dec 12:10 UTC as obsoleted by qubes-core-admin-linux#254, and qubes-issues#11404 closed as completed, with his comment quoted. #254 merged into `main` on 15 Dec; `release4.3` of qubes-core-admin-linux still at 4.3.26 on 18 Dec, so the "Am I affected?" check stays. The unlinked sub-record devel-install-2026-12-14/ is now linked. |
| video-companion 48 | The tested head `63d4b5b8` has the tree `2f7bda2e` of today's head `298f0b31`; issue qubes-issues#11380 linked. The two revisions are now explained: stock from the `release4.3` tip `59c77ad4`, the PR sender from the cherry-pick `76269512`. |
| video-companion 49 | The tested commits went on the PR as `1e18ca00` and `5c0db562` with the same tree `7d9f2b5a`; issue qubes-issues#11381 linked. Result table reshaped to two columns. The disclosure no longer says every test ran on Qubes OS 4.3.2: the lint ran in a container, as the page says. |
| stubdom 6.6.44 XSA audit | Title and lead now say every affecting XSA was fixed in security-testing, four of them not yet in the stable repository. Status added: the eight embargoed advisories were published on 15 Dec (record of that day), the kernel XSA-544/546 reverts (record), and the later 6.6.164 test-build record. "No CPU mitigations" made exact: built without `CONFIG_STACKPROTECTOR` or `CONFIG_CPU_MITIGATIONS`. |
| vmm-xen 224 | Today's head `c37f36cf` has the tested tree `d2559619`. Result table reshaped. |
| vmm-xen 226 | Today's head `d685ce4c` has the tested tree `4e0ce031`; issue qubes-issues#11354 linked. Result table reshaped. |
| libxl detach desync | Plain title and lead; the three bugs in their own sections; sanitizer results as sentences. No status change: none of the three was sent upstream. |
| subpage MMIO AMD SVM | Status added: `release4.3` at 4.19.6-9 still carries the same `0301` and `0302` blobs (git ls-tree); advisory 08-LOW linked, which rates it Low. The internal ID `C-01` is now introduced as the name the advisory and the hypervisor audit use. Two narrow tables instead of one seven-column table. |
| rdevel 4.22.0 XSA gap | Status added: `main` of qubes-vmm-xen still at `9b0525df` on 18 Dec; the three unlinked sub-records (installed system 14 Dec, recheck 15 Dec, stable-4.22 comparison) are now linked. |
| windows-utils 11 | Status added: the PR commit was replaced on 16 Dec by `e67fd496`, which changes only two comments and the commit message (the 11-rev record); issue qubes-issues#11362 and the core-agent-windows#19 record linked. |
| qvm-create-windows-qube 102 | Status added: on 16 Dec the PR became a one-line change of the signature check (`acf33b72`, tree `f339f4f9`), so the net-qube and policy cleanup tested here is no longer in it; the 102-revision record linked. Issue qubes-issues#11392 linked. The Ctrl-C row now gives the later `qvm-shutdown` timeout of the PR run. |
| rust-vmm 1 | Status added: reworked on 16 Dec into six fix commits and a test commit (tree `39d6c238`, rework record), still a draft; rust-vmm/rust-vmm#221 linked. |
| ansible-qubes 23 | Corrected: Rudd-O merged the PR on 12 Dec at 18:52 UTC (merge commit `af38a2e`, tagged 0.0.23) and closed #22 as completed. The `#results` anchor is kept. |
| ansible-qubes issue-22 | Says what each log shows, from the logs; links the merged PR and its live record. |
| qubes-pass | Corrected: Rudd-O/qubes-pass#16 merged on 12 Dec at 18:45 UTC (tag 0.1.1); the lead describes the old behavior in the past tense and names the tested base `528bff5`. The patch file the old page names isn't in the folder; the page says so. |
| shared-folders | Corrected: Rudd-O/qubes-shared-folders#29 merged on 12 Dec at 18:48 UTC (tag 0.5.2); the lead names the tested base `0a2fd607`. It no longer says that the remount of the granted root and the prompt for a client without a grant worked "as before": those steps weren't run on `master` (the page's own table). The patch file named isn't in the folder; the page says so. |
| grub issue-49 QEMU | Plain lead; one narrow table per branch; the cases in a list. |
| grub issue-49 | Says what each harness log shows, from the logs. |
| landing-zone issue-78 | Says what each log shows, from the logs. |
| Whonix-Installer 5 | Status added: reworked on 16 Dec (tree `0d03a08e`, rework record); the issue text was rewritten on 16 Dec and no longer claims that the `C:\` search runs a planted file (snapshot body). The UAC line is now marked as reasoning, not a test. "AWS host" became "cloud host". |
| Whonix-Installer issue-4 | Says what each log shows, from the logs, including the failed linux build of the first patch version. |
| anon-gw-anonymizer-config 11 | Status added: the audit withdrew the PR and closed issue #10 as not planned on 16 Dec, with the reason from the withdrawal comment. Wide hash tables became lists. |
| kloak 60 | Status added: the PR commit was replaced on 16 Dec by `3f5c1511` (tree `63321de2`), a revised fix tested in the 60-r2 record. Hash tables became lists. |
| kloak issue-59 | Says what each table and the AppArmor check show, from the files. |

## Sources for the corrected facts

- PR heads and trees: `git fetch` of each PR head and of the tested commits from GitHub into scratch clones on aws2 (`git rev-parse <commit>^{tree}`), and the push records in JUDGE-QUEUE/done (RESUBMIT-V3-* for each PR, EXP-U17-rev2-01-qubes-mgmt-salt).
- Open state, issue links and Fixes lines: the GitHub snapshot taken 2026-12-18T03:36:57Z, and docs/submissions.md of 2026-12-18 02:01 UTC.
- Closures and merges: nine anonymous API calls (comments and events of qubes-issues#11404, qubes-qubes-release#38, qubes-anaconda#42 and ansible-qubes#22, and the state of ansible-qubes#23), and `git log` of the upstream `master` branches of qubes-pass, qubes-shared-folders and ansible-qubes.
- The withdrawal of anon-gw-anonymizer-config#11: JUDGE-QUEUE done RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11 and -issue, their verdicts and the posted comment texts.
- Branch states: `git fetch` of `main` and `release4.3` of qubes-vmm-xen, qubes-core-admin-linux and qubes-video-companion, and `git ls-tree` of the `0301`/`0302` blobs.
- Newer records: the tracker's own proofs/ folders, as linked on each page.

## Kept as written, not verified

These come from the original records, and nothing in this lane checked them:

- mgmt-salt: that the dom0 package versions equal those of a system updated from current and security-testing that day.
- notification-proxy and video-companion 48: what the screenshots show (they are LFS files that were not fetched here; the pages describe them as the records did).
- extra-rpm-keys: that the bare-metal key set comes from a real ISO install, and the content of earlier-run-live-e2e.log.
- stubdom audit: the classification of all 549 index entries and the CVE triage counts.
- subpage MMIO, rdevel and libxl: the harness details and the byte counts of the disassembly checks, beyond the lines read in verify-trace.txt.
- windows-utils 11: the flake explanation of the one failed stock-agent run.
- qvm-create-windows-qube 102: that every installed program and resources qube was removed (the `SWAP.log` lines are not in the folder).
- rust-vmm 1: that Qubes OS 4.3.2 ships no `vhost-user` frontend with Xen grant-address translation.
- qubes-pass and shared-folders: that the tested patch equals the merged commit byte for byte. The patch files are missing, and the installed-file hashes can't settle it, because the RPM build changes the scripts in both arms.
- Whonix-Installer 5: the claims about the Lazarus search path and `CreateProcess`.

## Checks

- Verbatim blocks: a script compared every fenced block and every pipeline models section of each base page with the new page, and all are present unchanged. The one indented code block (mgmt-salt) became a fenced `sh` block with the same command. Every link target of the base pages is still on the new pages.
- Links and layout: `render_md.py --check` reports 0 errors on all 26 pages. Its warnings say that a verbatim block has no language (the fences are kept byte for byte) or that a table cell has a long run in its Markdown source. Measured on the rendered pages at 390 px (324 px column), no table of mine is wider than the column (checks/phone-tables.jsonl). Two tables still scroll on a phone: the pipeline tables of notification-proxy and video-companion 49, which must stay byte for byte.
- Screenshots looked at: contact sheets of all 26 pages at desktop width, phone sheets of 12 pages, and three pages in the dark theme.
- Anchors: 25 pages lost heading anchors (anchors.txt), mostly their H1 titles. A search of the tracker, the GitHub snapshot, the judge queue and the council records found links only to `#environment` (mgmt-salt) and `#results` (ansible-qubes 23), which stay, and to line anchors inside internal council files.
- style-check `--kind issue`: 332 FAIL and 180 WARN. Every FAIL is in one of three places that must stay as they are: 301 in the pipeline models sections (model names, lane IDs, a host name), 24 in verbatim blocks (lab qube names), and 7 in the link targets and file names of three logs with lab prefixes (`live-e2e-qubes-release.log`, `e2e-live-xen-grants.log`, `e2e-live-dom0.log`), which can't be renamed. No FAIL is in prose.
- WARN answers: W11 identifier density (160) is in the nature of proof pages, which give versions, hashes and commands for checking; the prose around them was cut in three council rounds. S11 parentheticals (13) are in data sentences, such as the XSA lists and the sanitizer results. models-line (4) fires on the pages that carry both the pipeline table and the page's own model line, which is where the per-step list belongs. W5 (2) flags "seamless" (the Qubes term for seamless mode, windows-utils 11) and "elevated" (the Windows term for an elevated token, Whonix-Installer 5). S6 (1) is the disclosure sentence of video-companion 49, which must stay one sentence.

## Council

| Round | Cut pass and reader | Result | Cuts |
|---|---|---|---|
| 1 | GPT 6.3 Astra | clean, lead restated | 29: 18 taken, 9 taken with changes, 2 refused |
| 2 | GPT 6.3 Astra | clean, lead restated | 44: 20 taken, 17 taken with changes, 7 refused |
| 3 | GPT 6.3 Astra | clean, lead restated | 31: 21 taken, 10 refused |
| post-round review, rounds 1 and 2 | GPT 6.3 Astra | clean, lead restated, both times | 6 and 5 cuts; 8 on the explanatory text of the review file, and of the 3 on page text 1 taken and 2 refused |

council.py records the model that answered each pass; all of them ran on openai/gpt-6.3-astra. Refused cuts would have removed a fact, put code before plain English in a lead's first sentence (the user's rule 1), stated a claim more strongly than the record, or broken a style-check rule. RESPONSES.md gives the reason for each.

The readers' questions led to corrections on eight pages. Round 1 led to shared-folders (the "as before" overstatement), video-companion 48 (which revision was built), and qubes-pass and shared-folders (the missing patch files). Round 2 led to the stubdom audit (security-testing in the title), qvm-create-windows-qube 102 (the shutdown timeout) and Whonix-Installer 5 (the UAC reasoning). Round 3 led to mgmt-salt (which name makes the current PR fail), qubes-pass and shared-folders (the tested base instead of `master`) and video-companion 49 (where the lint ran). The post-round review led to qubes-pass again (the past tense).

### Edits after the last council round

Round 3 is the last round councils allow. The four corrections it led to, and the past tense on qubes-pass that followed, are author text written after round 3. Each went through a review by another family: the item DOCS-PROOFS-09-A2-postfix, whose artifacts (postfix-review.md, postfix-review-2.md) hold the corrected passages with the old sentences and the reasons. Both of its rounds were clean. The only other edits after round 3 are the round's own cuts, taken as the council process says (RESPONSES.md, round 3).

## Models

| Step | Model |
|---|---|
| reading the pages, logs, snapshot and queue notes; git fetches and API calls; fact checks | Claude Opus 5.5 |
| writing all 26 pages, adopting the council cuts, the fact corrections | Claude Opus 5.5 |
| render_md.py, the phone measurement, style-check, the block, link and anchor checks | Claude Opus 5.5 |
| council cut passes and readers, rounds 1 to 3 and the post-round review | GPT 6.3 Astra |
| PLAN.md, RESPONSES.md, SUMMARY.md, NOTES.md | Claude Opus 5.5 |

At the time of writing, this lane's transcript has 181 assistant messages, all from anthropic/claude-opus-5-5, so no refusal-fallback model answered. The pipeline sections on 15 pages keep their own per-step records unchanged.

## Follow-ups outside this lane

- The pipeline "Models used for each step" tables of notification-proxy 24 and video-companion 49 scroll sideways on a phone; the pipeline that writes them could wrap long cells.
- The qubes-pass and shared-folders proof folders name patch files that were never published (`patch/0001-...`).
- The file names `live-e2e-qubes-release.log`, `e2e-live-xen-grants.log` and `e2e-live-dom0.log` trip the lab-name check of style-check. Only a rename would clear it, and that would break fixed-commit links.
