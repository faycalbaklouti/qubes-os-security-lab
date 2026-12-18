# DOCS-PROOFS-03-A2: 26 proof READMEs rewritten

All 26 pages are rewritten in docs.patch, against tracker main 6bf3647f (BASE.txt). Each page now leads with what was shown and where the raw logs are, and its status is current to 18 December 2026. All three council rounds were clean. Every verbatim trace and the three pipeline "Models used for each step" sections are unchanged byte for byte, and no file was renamed, added or removed.

Writer: Claude Opus 5.5. The writer gate fell back from Fable 5.2 at the start (family.note, 2026-12-18T02:19:24Z). Skills loaded 2026-12-18T02:20:57Z: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council (loaded again after the context compaction, before the style edits).

## In this folder

| File | What it is |
|---|---|
| docs.patch | `git diff 6bf3647f -- <26 files>`, 333 KB, 26 README.md files |
| BASE.txt, FILES.txt | the base commit and the 26 paths |
| renders/<page>/ | before-desktop-light.png, after-desktop-light.png, after-phone-light.png for each page |
| PLAN.md | the options and the page shape chosen before the rewrite |
| RESPONSES.md | an answer to every council cut (133 in three rounds) and to each reader point |
| anchors.txt | the heading anchors of the old pages that the new pages don't have, and the search that found no link to them |
| style-final.txt | the full style-check output for the final pages |

The council records are in ../COUNCIL/DOCS-PROOFS-03-A2/round-1 to round-3.

For the publisher: tracker main is now 759bdc74, 14 commits after the base, and `git log 6bf3647f..HEAD -- <26 files>` on the lab host lists none of them, so the patch applies to today's main as well. `git apply --check -R docs.patch` passes on the working clone.

## What changed per file

Every page now has the same shape: an H1 that says what the record shows, a lead with what breaks, what was shown, when and where the raw log is, a dated status paragraph with links to newer records, then Result, How it was tested (or Environment), Not covered and a Files table. Decisive log lines are quoted in folds whose summary says what they prove; every older fenced block is still in the page byte for byte. The pipeline's "Models used for each step" sections (251, 253, 1010) are unchanged byte for byte. Each page ends with a "Models used:" line for the page text and "Written with AI assistance."

| File | What changed, and facts corrected |
|---|---|
| core-admin-client 545 | Title and lead state the result (two damaged backups verified with exit 0 on stock; the first PR version refused all three). Result table, the four refusal lines from the log, the scrypt message in its own section. Status: PR narrowed on 16 Dec to one fix for qubes-issues#11402, links to the 553dbb36 record and the rework record (GitHub snapshot, PR body). Corrected: after the full restores the script's own start, firewall and removal steps printed usage errors (log lines 51 to 66 and 116 to 131), so the page no longer says the restored test qubes were removed by the script; the original claim is kept as the original record's. |
| firewall-zero-prefix-9323 | Plain title and lead (an IPv6-only rule let IPv4 through). nft rule and packet-count lines from the logs in folds, regression checks, unit-test counts. Status: no PR; held on 14 Dec when non-security submissions stopped (JUDGE-QUEUE held IF5-9323). Made exact from the logs: the backup-compatibility run is 22 tests OK with 14 skipped; stock was not run live with the IPv4-only rule. |
| pool-ephemeral-volatile | Result table and the two property lines from each log; KSM line tied to "nothing depends on timing or memory". Status: not sent upstream. |
| qvm-device-ls-s-filter | Lead in plain words; one test environment section instead of two. Status: tested commit a266483 = first commit 55c13757 of #548 (same tree c0b242f4, checked with git fetch); on 16 Dec the PR was rebuilt with another implementation (548-rework record), so the current PR code is not the tested code. Full-suite numbers made exact (892 and 893 tests, 11 failures and 1 error on both). |
| qvm-pool-list-broken-pool | Plain title and lead, numbered setup steps, result table, the patched output block. Status: no PR; held on 14 Dec (JUDGE-QUEUE held IF7-8188). |
| qvm-template-regular-files | Title names #546; new sections on why it happens and who can do it (attacker grounds first). Status: first commit 1657a8a4 has the tested tree 39ab247f (git fetch); rebuilt on 16 Dec as a fix and a test commit; a later test found the tested version still follows a link inside a mode-0300 directory (546-r3 record). |
| template-download-overrun | Sections for what happens, why it is not submitted, the live check and the environment; whole first-run log kept in a fold. No fact changed. |
| vm-klass-dom0 | Lead in plain words, cause and reproducer paragraph, test sections. Status: first commit c12b4e7f of #547 has the tested tree 7a5823df (git fetch); on 16 Dec rebased and split into fix and test commits with the same code change (547-rework record). |
| core-admin-linux 250 | Title says what breaks; how the test stands in for a bad template. Status: tested head c8d37420; on 16 Dec revised into two commits that change only which values count as progress (250-progress-values record). |
| core-admin-linux 251 | Title and lead in plain words. Status: f2ca1b27 replaced on 16 Dec by d3fa16b4 with the same tree (251-repeated-hide-pci record). Corrected: the stock log doesn't list the drivers of the three devices that are not hidden, and the earlier page gave baseline drivers that the published logs don't show. |
| core-admin-linux 253 | Title says withdrawn. Status: the audit closed the PR on 16 Dec (comment 7767331136, JUDGE-QUEUE done RESUBMIT-V3-core-admin-linux-2-PR-253) and points to qubes-core-admin#1016. Added after the council reader asked: f2120f69 is the next commit after a2ff2c3b2864, changes only dom0-updates/qubes-dom0-update, and neither tree mentions xen_gntalloc (upstream clone, git log and git grep), so the stock result holds for both. |
| core-admin-linux 254-keyring | Title says merged; what the commit does first, then the stand-in UpdateVM results in two tables. Status: tested cda98ad went on the PR on 14 Dec as signed 07d3c732 with the same tree 50ac86da, merged by marmarek on 15 Dec (GitHub API and git); qubes-issues#11404 closed as completed. Corrected: the sentence "An option outside the allow-list can only leave a key out, never add one" claimed more than the record shows; the page now states what the 15-line container check shows. The old page cited logs/versions.txt, which is not in the folder; the versions now come from the log headers, and the page says the package listing is not in the folder. After the council readers asked: the lead now states the two shown cases separately (a devel-signed package during an update, S2; packages sent while no update ran, S1), 'dnf installs them' became 'dnf would install them' because the test shows acceptance and an upgrade listing, and R1 now says the keyring existed during the downgrade and the `-y` run, with no keyring line for the check-only call (logs/e2e-rework-real.log lines 37 to 39 and 87 to 89). |
| core-admin-linux 255-uki | Result first, environment later. Status: 7f5491d4 never went on the PR; marmarek's 13 Dec comment on no-hostonly images; since 15 Dec the PR is one commit 42fdf229 (255-no-hostonly record); first commit 696df560 has tree 7f32a55a (git fetch). Corrected after the council reader asked: "with this PR" and "this PR's build" now say "the tested commits", because one of them was never on the PR. |
| core-admin-linux 7000-stale-loop-export | Result table first, setup later; partition and #805 results kept. Status: the audit posted its results as a review on the open draft #246 on 14 Dec (review 6324499544, inline suggestion r4908161024). Heading anchors used by older notes (the-steps, the-tests-of-805, partitions, not-covered) are unchanged. The KSM sentence added in this rewrite first said nothing depends on timing; after the round 2 reader it says KSM can change timing and memory use but not the device lists checked, and that the one race was forced by pausing udev's queue, not timed. |
| apt-partial-sandbox-perms | Plain title and lead; what the fix does; result table. Status: held on 13 Dec while five audit PRs waited, then the 14 Dec non-security stop (JUDGE-QUEUE held IF6-10392). |
| dracut-lvm-system-devices-dom0-built | Plain title and lead; runs A, B and C with the decisive serial-console lines. Status: since 15 Dec the PR is one commit 42fdf229 (255-no-hostonly record). |
| dracut-lvm-system-devices | First record of #255, as the issue links it. Status: first commit 696df560 has the tree of the tested patch (git fetch); later records linked. Corrected: l01-kvm-boot.log has four boots; the fourth is a separate check that was not sent (docs/uncovered-territories-coverage-2026-12-12.md line 119). The anchor rerun-on-a-uefi-install-14-december-2026 is unchanged. |
| receive-updates-lock | Result, disk-space reasoning, environment. Status: #254 started as the lock-only commit fd8c3383 and was replaced and merged on 15 Dec; its record shows the one-transfer check as case S3. |
| vmupdate-agent-archive-cleanup | Result and environment. Status: not sent, because no user reported it (qubes-devel msg06016). The two other parts of the original report are not new. |
| xen-efi-install-efibootmgr18 | Who is affected first, result table, step list. Status: held on 12 Dec for three stated reasons, then the 14 Dec non-security stop. |
| core-admin 1000 | Title marks the first live test; result with the decisive firewall lines; normal-use checks. Status: revised after this run; r2 record (14 Dec) and r3 record after ben-grande's 16 Dec review (GitHub snapshot). |
| core-admin 1005 | Title says merged; result as two narrow tables (failing and normal template) instead of one four-column table. Status: marmarek merged 5e6c1d25 on 12 Dec at 18:13 UTC, with the tree 8f47b737 of the tested build (GitHub API, upstream clone). Lab qube names removed from the prose (the logs keep them). |
| core-admin 1006-maxmem-latency | Result, the raises table, how it was run. Corrected after the council reader asked: "on main an update arrives within about 0.1 s of any change" stated an average as a bound; it now gives the mean waits 0.090 s and 0.126 s and the longest gaps 2.789 s and 4.153 s from the trace on the page (the old page had the same sentence). |
| core-admin 1006 | Title says withdrawn; result table; the slower raise in its own section. Status: the audit closed the PR on 16 Dec (comment 7770035908, withdrawal record). |
| core-admin 1007 | Title says withdrawn; result table. Status: the audit closed the PR on 16 Dec (comment 7767307899) with the reason. |
| core-admin 1010 | Title says withdrawn; result and normal use. Status: the audit closed the PR on 16 Dec (comment 7767313801); qubes-issues#11317 closed as not planned. |

## Sources for the corrected facts

- PR states, merges, trees and heads: GitHub snapshot INDEX.json and item files (taken 2026-12-18T01:29Z and 03:36Z), the anonymous API for #254 and #1005, and `git fetch` of the PR heads into the upstream clones on the lab host (first-commit trees of #546, #547, #548 and #255, merged trees of #254 and #1005).
- Closures and their reasons: the audit's closing comments linked on each page, and the JUDGE-QUEUE done notes RESUBMIT-V3-core-admin-3-PR-1006-withdraw, RESUBMIT-V3-core-admin-5-PR-1007, RESUBMIT-V3-core-admin-5-PR-1010 and RESUBMIT-V3-core-admin-linux-2-PR-253.
- Holds and the non-security stop: the JUDGE-QUEUE held notes IF5-9323, IF7-8188, IF6-10392, EXP-U1b and EXP-U3, and docs/submissions.md.
- Log facts (usage errors in the 545 script, unit counts, boot counts, keyring lines, gap statistics): the log files in each proof folder, with line numbers on the pages.
- The 253 stock-commit question: `git log` and `git grep xen_gntalloc` in the upstream qubes-core-admin-linux clone.

## Kept as written, not verified

These come from the original records and no file in the folder shows them, so they stay as the record's statements:

- 545: the 32 GiB machine size, and that the restored test qubes were removed afterwards.
- pool-ephemeral-volatile: that the throwaway qubes were removed and were based on Fedora 44 (the swap-out log ends before the removal and still lists three of them).
- qvm-pool-list-broken-pool: Fedora 41, Python 3.13.9 and pylint 3.3.7 of the unit-test container.
- qvm-template-regular-files: the `rpm -V` result and the five-template check (no log in the folder; the page says so).
- 250: KSM off in that dom0, and the xen-hypervisor package version.
- 253: that the earlier state was restored after the test.
- apt-partial-sandbox-perms: the 100% patch coverage on `_prepare_archive_dir()`.
- 1000: the dom0 boot_id `7f0f933a`.
- 1005: the cause of the disturbed stock arm (a policy file with an invalid name) and that `qvm-run` was killed by hand; the logs list `disp257` and `disp7031` as left over while the record says all test disposables were removed (the page says both).
- 1006: `rec.py` is not in the folder (the follow-up record has it).
- 255-uki: that the second disk's root is mounted before the passphrase is typed.
- dracut-lvm-system-devices-dom0-built: whether KSM was on.
- vmupdate-agent-archive-cleanup: the exit code of the update agent.

## Checks

- Verbatim blocks: a script compared every fenced block of each old page (saved from the base commit) with the new page, and all are present unchanged. The three "Models used for each step" sections (251, 253, 1010) are byte-identical. Every line of a new excerpt was found in the log it cites before the council, and no council cut touched a block.
- Links and layout: `render_md.py --check` exits 0 on all 26 pages with no errors. Its 16 WARN lines say that a table cell has a long unbreakable run: they count the Markdown source of a link, text plus target, in the Files tables. Measured on the rendered HTML at phone width (390 px viewport, 324 px column), no table on any page is wider than the column, because the file names wrap at hyphens. Two tables that were too wide (1005, 1006) were reshaped.
- Screenshots looked at, final text: 545 desktop light, 1005 phone light, 254 desktop dark, 1006 phone dark, 7000 desktop light, 255-uki phone dark. All 26 pages were rendered at desktop and phone width, light and dark, with folds closed and open.
- Anchors: the old headings of 22 pages gave 59 anchors that no longer exist (anchors.txt). No tracker page, no JUDGE-QUEUE or lane text on the lab host and no item of the GitHub snapshot links to any of them. The only anchor links into these pages are the line ranges #L33-L37 (1000) and #L38-L45 (254) inside internal council files, which point to their review inputs. Anchors that older notes use were kept: the-steps, the-tests-of-805, partitions and not-covered on 7000, rerun-on-a-uefi-install-14-december-2026 on the first dracut record, why-not-under-uefi on 255-uki.
- style-check `--kind issue` on every page: 176 FAIL and 186 WARN, against 187 FAIL and 282 WARN before the style pass. Every FAIL is in one of four places that must stay as they are: 89 lab qube names inside verbatim log blocks, 55 model names inside the pipeline's models sections (kept byte for byte, as the brief asks), 30 lab qube names inside log file names used as link text or paths (the files can't be renamed), and 2 times 'nested lab' inside the verbatim log header quoted in vm-klass-dom0. No FAIL is in prose.
- WARN answers: 185 are W11 identifier density. These are proof pages, and the versions, hashes, file names and commands are what a reader checks; the prose around them was cut in three council rounds. 1 is S11 in 254 line 148, which gives two test environments with their versions in parentheses.

## Council

| Round | Cut pass and reader | Result | Cuts |
|---|---|---|---|
| 1 | GPT 6.3 Astra | clean, lead restated | 61: 30 taken, 21 taken with changes, 10 refused |
| 2 | GPT 6.3 Astra | clean, lead restated | 28: 7 taken, 11 taken with changes, 10 refused |
| 3 | GPT 6.3 Astra | clean, lead restated | 44: 20 taken, 10 taken with changes, 14 refused |

council.py accepts a critic only when every answering message came from the requested model, so all six passes ran on openai/gpt-6.3-astra. Refused cuts would have removed a fact or an attribution, put code or a file path before plain English in a lead (the user's rule 1), or broken a style-check rule; RESPONSES.md gives the reason for each. Questions from the readers led to six fact corrections, listed per page above (253, 255-uki and 1006-maxmem-latency after round 1, 254 and 7000 after round 2, 254 again after round 3). Round 3 is the last round councils allow, and it was clean.

## Models

| Step | Model |
|---|---|
| reading the pages, logs, snapshot and queue notes; fact checks | Claude Opus 5.5 |
| writing all 26 pages, adopting the council cuts, the fact corrections | Claude Opus 5.5 |
| running render_md.py, the phone check, style-check and the block checks | Claude Opus 5.5 |
| council cut passes and readers, rounds 1 to 3 | GPT 6.3 Astra |
| PLAN.md, RESPONSES.md, SUMMARY.md | Claude Opus 5.5 |

This lane's transcript has 276 assistant messages, all from anthropic/claude-opus-5-5, so no refusal-fallback model answered. Each page ends with "Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra" (with ", other steps as in the table above" on the three pages that have the pipeline table) and "Written with AI assistance."

## Predecessor

DOCS-PROOFS-03 left drafts and a patch on an older base. I read them but didn't reuse them, because most pages had changed since 15 December, and its 13 council rounds never came out clean.
