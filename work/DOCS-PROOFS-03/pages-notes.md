# Per-page notes (source for SUMMARY.md)

## core-admin-client 545
- Structure: H1 says what breaks; lead; status with tested commit; result table with short cells (fits 390 px); log lines of the refusals quoted from raw/run-c545.log; scrypt message note; what was tested; environment table; not covered; file table with links.
- Corrected: the page said "head c2630eef"; the PR now has a second commit 553dbb36 (snapshot 2026-12-14T19:17Z: commits c2630eef, 553dbb36 of 2026-12-12T17:14Z), which has its own record (proofs/QubesOS__qubes-core-admin-client__545-truncated-chunks). The page now says it tested the first commit and links the other record.
- Table cell map: the cell texts "exit 0, Done." became "exit 0" plus the sentence "Every verify run that exits 0 ends with Done." (log lines 24, 29, 34, 39, 88, 93); the messages "Backup is missing expected files: vm37/private.img", "Failed to extract: .../vm37/firewall.xml.000", "Comment too big found", "Failed to extract: qubes.xml.000" left the cells and are shown as the log's own lines (the firewall path in full); "marker sha256 matches, firewall rule restored" became a sentence that points at the last fold of traces.md, where that check is (the main log's own check printed usage errors).
- New excerpts: raw/run-c545.log lines 30,34-35,39-40,44-45 and 94,98-99,102,104,107,109,111.
- Model record: lane L1-e2e-dom0 names no model.

## core-admin-client firewall-zero-prefix-9323
- Structure: bold-label bullet list and em dashes removed; lead; status; result table (5 short rows) with the stored rules, nft chains and packet counters quoted from the logs; IPv4-only rule; regression list; what was tested; environment header quoted from before.log; not covered; file table.
- Corrected (source: unit-after.log line 434 "OK (skipped=14)"): "22/22 backupcompatibility tests pass" -> 22 tests OK with 14 skipped ('scrypt not installed'); the R2 and qubes.xml tests ran.
- Corrected (source: before.log has only the dst6 run): the old table gave a stock result for dst4=0.0.0.0/0 ("Drops dst4=0.0.0.0/0 (action=accept proto=tcp)"); no live stock run of that rule is in the logs. The page now says stock wasn't run live for it and cites the unit test that fails on main (unit-before.log line 78: None != 'dst4=0.0.0.0/0').
- Corrected (source: before.log lines 25-36): the old cell said stock loads "ip protocol tcp accept in both IPv4 and IPv6 nftables chains"; the IPv6 chain has "ip6 nexthdr tcp accept". The page shows both chains as logged.
- Status added (source: JUDGE-QUEUE held/IF5-9323-pr-spaced.md, 2026-12-14T17:57Z): no PR; non-security submissions stopped on 14 Dec.
- Could not verify / follow-up: the patch (commit 75080fe1) is not published in the tracker; the page says so. It is in the IF5 lane dir (artifacts/patches).
- "69/69 unit" -> "the run of 69 tests is OK", "3 of 68 fail on main" (unit-before.log line 127-129, unit-after.log 82-84); both runs list 2 expected failures.
- Lab qube names (e2e-if5-client, e2e-if5-fw) were only in logs; page uses client qube / firewall qube / upstream qube and says the logs use longer lab names.
- New excerpts: before.log 22-23,25-36,64-65 and 2-12; after.log 21-22,24-35,53-54; 62-75,91-92; 10-12.
- Model record: IF5 SUMMARY.md line 4: executed end to end on google/gemini-4-carbon.

## core-admin-client pool-ephemeral-volatile
- Structure: lead (what a script sees, cause), no-security statement, status, result table (3 columns), the property lines quoted from both logs, unit test, environment with the log header quoted, file table.
- Status reworded (same fact): "held in the tracker, no upstream PR for now (see the lane notes ...)" -> "Not sent upstream. The fix is correct, but nothing in the Qubes repositories uses the property, and the maintainers asked for fewer pull requests of higher value." "lane notes" removed (internal).
- Lab names: e2e-u2v-* (test pool and qubes) -> "test pool", "throwaway app qubes"; sentence added that the logs show longer lab names. "AppVMs" -> "app qubes".
- Table cell map: column "qvm-pool info" value kept in the row label ("vm-pool, False"); cells True/False unchanged.
- New excerpts: bare-metal/f05-before-stock.log 13-14 and 1-5; bare-metal/f05-after-patched.log 13-14.
- Model record: EXP-U2-ver names no model.

## core-admin-client qvm-device-ls-s-filter (#9890)
- Structure kept (it was already clear); lead sentence without code; status paragraph added; result table with short cells; the six unchanged commands in a text block; "What was tested" replaces the long Environment bullets; environment table; unit tests as shorter items; file table added.
- Status added (sources: JUDGE-QUEUE done/IF1-9890-pr.md; snapshot 2026-12-14T19:17Z; my own git check): opened as QubesOS/qubes-core-admin-client#548 on 13 Dec 2026; PR commit 55c13757 is the tested a266483 re-signed; applying the folder's patch to 9bd168a gives tree c0b242f49bf5a6f79ed7b76ed9e46a5c6a87f119, equal to the PR head's tree.
- Lab names: e2e-if1-pci / e2e-if1-blk -> "the PCI test qube" / "the block test qube"; mapping sentence added. The table cells that quoted the output line with the lab name now say "the assignment of the PCI test qube"; the exact lines stay in the diff block (unchanged, 6 lines).
- "nested lab (QEMU/KVM on an AWS host, KSM on at L0)" -> "as a QEMU/KVM guest on a cloud host" + "KSM was on in the outer host. The listing only reads the stored assignments, so timing and memory sharing don't affect it." (checker treats "AWS" as a lab host alias).
- PR numbers #427... linked.
- style-check FAIL (exempt): lab qube names inside the unchanged verbatim diff block (3).
- Model record: IF1 SUMMARY.md line 5: resumed session on anthropic/claude-opus-5-5; the first run (model not named) wrote the code part of the #9890 fix.

## core-admin-client qvm-pool-list-broken-pool (#8188)
- Structure: lead; status; the scenario as numbered steps (a real sequence); result table with short cells (fits 390 px) and the decisive output quoted from both logs; regression and unit tests; what was tested; environment quoted from the log headers; not covered; file table with links. Em dashes and the bullet lists of versions removed.
- Status added (source: JUDGE-QUEUE held/IF7-8188-pr-spaced.md, 2026-12-14T16:01Z): no PR; non-security submissions stopped on 14 Dec. "Commit (unsigned, ready for judge signing)" -> "unsigned" (queue wording removed).
- Table cell map: "exit 1, stdout empty, qvm-pool: error: cannot open 'testpool': no such pool" -> "exit 1, no list" + sentence + the log lines; "exit 0, lists varlibqubes, linux-kernel, vm-pool, test-zfs (error); warning on stderr" -> "exit 0, list" + sentence + the log lines; "unhandled StoragePoolException traceback" -> "exit 1, traceback" + sentence; info rows "(unchanged; explicit query still fails)" -> sentence under the table.
- Lab name: the scratch pool e2e-if7-file is only in regression-8188.log; one sentence says so.
- Could not verify from the published log: "Fedora 41", "Python 3.13.9" and "pylint 3.3.7" (unit-8188.log shows python3.13 paths and the 10.00/10 rating, but prints no version of Python, pylint or the distribution). Kept as they were.
- New excerpts: before-8188.log 27-36,63-65 and 2-21; after-8188.log 21-30 and 11-15.
- Model record: lane IF7 SUMMARY.md names no model (IF7-fix, which names Opus 5.5, was about another issue).

## core-admin-client qvm-template-regular-files (#546)
- Structure: security grounds first (attacker, what they control, boundary, precondition, what was shown), status, why it happens, who can do this, result table (A, B, normal) with the log lines quoted, compatibility, unit tests, environment with the log header quoted, not covered, file table.
- Corrected (sources: JUDGE-QUEUE done/EXP-U1b-ver-qvm-template-regular-files-pr.md; docs/submissions.md row 145; snapshot): "fix ready (planned PR ..., not posted yet)" -> opened on 12 Dec 2026 as QubesOS/qubes-core-admin-client#546. PR commit 1657a8a4 has the same tree as the tested 2d45db8 (39ab247f98295af088c79b27359d6f737234e2d9; I applied the folder's patch to 9bd168a and compared with the PR head).
- Table cell map: the symlink notation "root.img.part.00 -> ~/u1bver/canary-a (1984 bytes)" became "package A" with a sentence that says what it points at; "canary" -> "scratch file"; '"not a regular file or directory"' moved to the sentence under the table; "first 1 MiB of its root volume equals the canary" and "root volume sha256 c6156fde... as built" moved to sentences. The paths with the lab directory name are only in the quoted log lines.
- Could not verify from the published log: "Fedora 41 container" and "pylint 4.0.4" (f01-unit.log shows the 10.00/10 rating, no versions). Kept.
- Not added: KSM state and whether the dom0 was nested; the page and its logs don't say, and I did not guess (docs/uncovered-territories-coverage-2026-12-12.md calls it "Nested lab dom0").
- New excerpts: logs/f01-before.log 12-13,21-23,25,34-38 and 1-10; logs/f01-after.log 12-13,15-20,22,25-30.
- Model record: lane EXP-U1b-ver names no model.

## core-admin-client template-download-overrun (not submitted)
- Structure: lead (what happens, confirmed live, downgraded and why, no security impact demonstrated), a line that no fix was tested, what happens, why it is not submitted (three parallel reasons), live check with a 3-column table, the whole 12-line log of the first run and the end of the second quoted, environment, file table.
- Table cell map: column "Result" (No space left on device (os error 28) / same) became the sentence "Both runs end with ..."; "(announced 8388608)" moved from the header to that sentence.
- "No security impact was demonstrated" is the tracker's own wording for a downgraded check (workspace rules, section 4); the old page said "downgraded, not sent upstream" and gave the same reasons.
- New excerpts: logs/f03-before-4336.log 1-12; logs/f03-before-main.log 9-12.
- Model record: lane EXP-U1b-ver names no model.

## core-admin-client vm-klass-dom0 (#10926)
- Structure kept; lead sentence without code; status paragraph added; result table with short cells and role names; the decisive log lines quoted; regression list as four parallel items; the regression diff block unchanged (14 lines, now tagged text); "What was tested" and an environment table replace the long Environment bullets; file table added.
- Status added (sources: JUDGE-QUEUE done/IF1-10926-pr.md; snapshot; my own git check): opened as QubesOS/qubes-core-admin-client#547 on 13 Dec 2026; PR commit c12b4e7f is the tested 3fbec7c re-signed; tree 7a5823df38ae151edcee460e01a5cecd286c7a8c on both.
- Lab names: e2e-if1-t1..t4, e2e-if1-app -> t1..t4, "the app qube"; mapping sentence added. Table cells that quoted output with lab names now say 'the "in use" message'; the message itself is quoted from the log.
- The one-line reproducer (inline code in the old text) is now shown as its log line inside the stock excerpt.
- "Our open #541" -> "The audit's open #541" (linked).
- style-check FAIL (exempt, verbatim): 3 lab qube names in quoted log lines (the removal messages contain the qube names); 2 x 'nested lab' inside the unchanged regression diff block.
- New excerpts: logs/10926-before-stock.log 43-47,66,71-75; logs/10926-after-if1klass.log 12-13,34-36,39-40.
- Model record: IF1 SUMMARY.md line 5: the resumed session ran on anthropic/claude-opus-5-5 (the first run had written only the code part of the #9890 fix).

## core-admin-linux 250
- Structure: lead without code in sentence 1; status (head, base, date of the run from the trace); result with a 3-column table that fits a phone; the tqdm crash quoted from trace-1-before.txt; how the test stands in for a bad template; how the code was loaded; environment table; not covered; file table with links.
- Lab names: e2e-l2-upd / e2e-l2-upd2 -> template A / template B, with a mapping sentence. Quoted output lines that carried the names are given as the part without the name ("updating nan" nine times, then "done error").
- Table cell map: column header held the command (moved to the sentence above the table); "24 lines, e2e-l2-upd updating nan x9, e2e-l2-upd done error, exit 26" -> "24 lines, exit 26" + sentence; "11 lines, e2e-l2-upd 0/20/40/100 then done no_updates, exit 0" -> "11 lines, exit 0" + sentence; "ValueError ... in tqdm, exit 1" -> "crash in tqdm, exit 1" + the quoted log line; "no updates"/"done no_updates" -> sentence under the table.
- Moved: "Package freshness ... was not checked" from Environment to Not covered. Date of the run (12 Dec 2026) added from trace-1-before.txt line 5.
- New excerpt: trace-1-before.txt 27-29,35.
- Model record: lane L2-e2e-gui names no model.

## core-admin-linux 251
- Structure: H1 says what breaks; lead; status with head, base, date and the linked issue; result: the command line and procedure in two sentences, a 3-column table that fits a phone, the lspci and dmesg lines quoted from both logs; environment; not covered; file table. The old 4-column table scrolled sideways even on desktop (render --check ERROR: 905 px in 861 px).
- Table cell map: the "Baseline" column became sentences (ahci / i801_smbus before any option; USB controller on pciback in the baseline too; the three other devices on bochs-drm and virtio-pci in the baseline and with both builds); the dmesg quotes in the cells ("pciback 0000:00:1f.2: xen_pciback: seizing device" ...) are shown as the log's own lines.
- Added (source: snapshot, closingIssuesReferences of the PR): the PR is for QubesOS/qubes-issues#11359. Date of the run (12 Dec 2026) from the log header.
- Could not verify from the published logs (kept as on the old page): the baseline driver of 00:03.0 and the drivers of 00:01.0/00:02.0/00:04.0 in the baseline and stock runs. The logs show them only for the PR run (after log lines 29-41) and show 00:03.0 seized in the stock and PR runs.
- "Nested ... lab, KSM on at L0" -> "as a QEMU/KVM guest ... KSM was on in the outer host. The test reads driver bindings after a reboot, so timing and memory sharing don't affect it."
- style-check FAIL (exempt): the two log file names e2e-pr251-*.log match the lab-qube-name pattern; they are published file names in link targets and can't be renamed (4 hits). The link text doesn't show them.
- New excerpts: e2e-pr251-before-stock.log 37-46,52-53; e2e-pr251-after.log 19-28,47-49.
- Model record: no lane record names a model for this run.

## core-admin-linux 253
- Structure: H1 says what breaks; lead; status with head, base, date and the related issue; result table with short cells and the details in sentences; log lines quoted; environment; not covered; file table (the old page listed no files although the folder has five).
- Added (source: PR body in the snapshot): the reason the PR gives (stalled dom0-to-qube calls can fill the pool, new qubes then fail to start), marked as the PR's reason, and "related to QubesOS/qubes-issues#11373". Date of the run from the log (2026-12-12T11:45:12Z).
- Table cell map: paths, the ioctl name, the udev command line, the rule name, "ENOSPC: No space left on device", "READY base_gref=2100 count=2048", "131072 after udev trigger, %post, and modprobe -c" moved to the paragraph under the table and to the quoted log lines.
- Stock udev cell: "Remained 1024" -> "stays 1024, no rule installed" (log line 22: the rules file doesn't exist on stock; the published log shows no udevadm trigger on stock, so "stays 1024" itself can't be checked there; kept).
- Could not resolve: the stock RPM is named ...stock.a2ff2c3b2864..., while the old page's table header said "Stock RPM (f2120f6)" and the log says "Stock base SHA: f2120f69...". The page now states both facts in one sentence without choosing.
- Could not verify from the published log: "restored after test". Kept ("the earlier state was restored after it").
- style-check FAIL (exempt): file name e2e-live-dom0.log in a link target (1 hit).
- New excerpts: trace-before-stock.log 19-23; trace-after-pr253.log 19-24,26-28,30-34.
- Model record: no lane record names a model for this run.

## core-admin-linux 254-keyring
- Written by: a memory-reflection fork of this session (Claude Opus 5.5) drafted it unsupervised; this session (Claude Opus 5.5, refusal fallback after Fable declined this page) reviewed it against the old page and the logs and edited it.
- Structure: H1 says what breaks; the lead gives the security grounds (compromised UpdateVM, what it sends, dom0 package install, keys already in dom0's RPM database, shown on main); status; what the commit does and why the draft was replaced; result: case table, test packages table, two 4-column tables with all 11 rows, the messages behind the cells as a list, two excerpts; normal use (R1-R4) as a short table plus one paragraph per run; key selection; how keys are picked; unit tests; builds and environment folded; backport; not covered; file table.
- Corrected status (sources: snapshot headRefOid and commits, JUDGE-QUEUE done/R1-254-keyring-revision-v2.md): old "head when this was recorded: fd8c3383" -> fd8c3383 replaced on 14 Dec 2026 by 07d3c73234f7..., the tested cda98ad with a signature, same tree 50ac86da3f338e0751bb4390529821f17635e397.
- Corrected reference: logs/versions.txt is not in the folder (deleted in tracker c3e94171). The four versions that the logs' environment blocks carry are cited there; the dom0 kernel, qubes-core-dom0 and qrexec versions are kept and said to come from the run's unpublished listing.
- Table cell map: the old 6-column arms table became table 1 (stock 4.3.26, this commit, main after this commit) and table 2 (held draft, this commit, held draft after this commit); every cell is there as yes/no/count/exit, and its text (refusal messages, keyring contents and modes, qfile-dom0-unpacker counts, FileNotFoundError, "dnf lists it as an upgrade", S6 keyring gone) is in the list under the tables. "accepted/refused" did not fit 4 columns at 390 px (measured 373 px in 324 px), so the cells say yes/no with a legend. The 5-column builds table became 2 columns (build and version; the three sha256 prefixes in a stated order). The R1-R4 table cells moved to one paragraph per run.
- Internal words removed: PROOF-RULES "Three-arm proof and regression list" -> "These checks were listed before the runs"; "AWS host", "L0" -> QEMU/KVM guest, outer host.
- New excerpts: logs/e2e-main-again-fake.log 42-44,54-57,69-73; logs/e2e-rework-fake.log 43-47,51-55.
- style-check: 15 FAIL, all exempt: published log file names e2e-*.log in link targets. 13 W11 WARN on sentences whose identifiers are the options, commands or key IDs under test (kept). render --check: 0 errors, 1 WARN on the patch file name in a link target (71 characters); the rendered text is "the patch" and the table fits at 390 px.
- Model record: lane R1-254-REWORK ran on claude-opus-5-5 with no refusals (its SUMMARY.md); the models line says patch and tests by Claude Opus 5.5.

## core-admin-linux 255-uki
- Written by this session on Claude Opus 5.5 (refusal fallback; direct route, then the ai-gateway route of the same model).
- Structure: H1 says what breaks; lead with the security grounds (a qube that can write a second internal disk, what it writes, dom0 boot, precondition, what was shown and that the test disk was written outside the guest); result paragraph; status; the two commits as a numbered list; result table (3 columns) with the details as sentences and excerpts; normal use as a 3-column table with one paragraph per check; why no PVID; why not under UEFI with the attempts folded; environment folded; not covered; file table.
- Corrected (sources: GITHUB-SNAPSHOT taken 2026-12-14T21:26:09Z, headRefOid 696df560 and one commit; JUDGE-QUEUE held/REV-255-UKI-revision.md, held 2026-12-14T17:57Z): "7f5491d4 (tested unsigned; the pushed commit is the same tree, signed)" -> 7f5491d4 is not on the pull request, the head is still 696df560. Build cell "dracut/ identical to the PR head" -> "identical to the tested branch". "Who adds the option ...; asked on the PR" -> "still open" (no comment of ours on #255; the reply is held with the revision).
- Added (source: snapshot comments): marmarek's comment of 13 Dec, quoted and linked; the PR is for QubesOS/qubes-issues#11407 (closingIssuesReferences).
- Internal words removed: "AWS host", "L0", "triple-nested lab", "as on the shared labs", "my ESP image", the lane name EXP-U25-ver (replaced by a link to proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file, the public record of the R4.2 to R4.3 upgrade check). Path corrected: usenoho.sh -> scripts/dom0-usenoho.sh.
- Table cell map: results table: the ramdisk column moved to one sentence (all 7 values); U1's mount line now shown from the log (excerpt) instead of quoted in the cell; U2's device tree, H2's and H3's journal phrases moved to sentences. Must-keep-working table: long cells moved to one paragraph per check (R3/R7, R5, Btrfs); "QUBE_OK e2e-rev255-vm" and "QUBE_OK e2e-rev255-pool2vm" moved into an excerpt of logs/arms-dom0.txt, unchanged.
- Old fenced blocks: all five kept byte for byte (copied by script), bare fences got the text tag.
- New excerpts: logs/arm-U1-noho-stock.txt 14-15,18; logs/arms-dom0.txt 88-89,311,315.
- style-check: 4 FAIL exempt (lab qube names inside the verbatim excerpt of arms-dom0.txt). 4 W11 WARN on sentences whose identifiers are device names, the runner's pattern, the pvcreate IDs and the LVM ID types (kept). render --check: 0 errors, 0 warnings; all tables fit at 390 px.
- Model record: lane REV-255-UKI, "written and tested by Claude Opus 5.5 (no refusals)" (its SUMMARY.md).

## core-admin-linux 7000-stale-loop-export
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 kept; lead says what breaks, what the check showed and why it isn't a security issue; what the record compares; status; result: builds table, two result tables (the bug with the tests of #805; partitions), findings as paragraphs; steps; tests of #805; partitions; other checks as paragraphs; not covered; environment with the setup folded; notes on raw logs folded; file table.
- Corrected (sources: JUDGE-QUEUE done/EXP-U25-fix7000.md; anonymous API read of QubesOS/qubes-core-admin-linux#246 at ~21:47 UTC: open, draft, head 821b1e4718cc, updated 2026-12-14T03:57:09Z): "Nothing was posted upstream by this check" -> the review on #246 of 14 Dec 2026 (pullrequestreview-6324499544) gave these results and suggested the two changes of the last variant; no PR of ours, because #246 fixes the bug.
- Table cell map: the 6-column table became the builds table (release; rule texts in sentences) and two tables (stale entries, attach, #805 tests; partitions in a qube's directory and in an excluded directory) with the build names repeated. "works; the other qube read the first qube's marker" -> "works" plus a sentence; "7 of 9 pass (test_003, test_020 fail)" etc. -> counts plus a sentence naming the failing tests; "official signed 4.3.26-1, before and again afterwards" -> a sentence. The sha256 column became two excerpts of the logs that print the hashes (u25vb-vb08.txt 7-10, u25vb-vb10.txt 6), same values.
- Internal words removed: "nested Qubes lab", "KSM on at the host" kept as "KSM was on in the host" with what it can't affect; "in the same lab" -> "on the same test system".
- style-check: 1 FAIL exempt (lab qube name in the verbatim partitions block). render --check: 0 errors, 1 WARN on a long patch file name in a link target; the table fits at 390 px.
- Model record: EXP-U25-ver MODELS.md: Claude Fable 5.2, with Gemini 4 Neon as refusal fallback on five turns (part of the runs, the second version of the three-arm script).

## core-admin-linux apt-partial-sandbox-perms
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead; status; result table with short cells, details as sentences; the two old blocks kept byte for byte (text tag kept); environment (4-row table, packages in sentences); not covered; file table.
- Corrected (sources: JUDGE-QUEUE held/IF6-core-admin-linux-10392-pr.md, 13 Dec, and held/IF6-core-admin-linux-10392-pr-spaced.md, 2026-12-14T16:01Z; docs/submissions.md has no 10392 entry): 'PR head commit (main): 97f30ff0...' -> not sent upstream; held on 13 Dec while five PRs waited for review, kept in the tracker since non-security submissions stopped on 14 Dec. Added: QubesOS/qubes-issues#10392 is a user report (held note).
- Added: 'The patch itself is not in this folder' (the folder has only the four logs). Follow-up: publish the commit 97f30ff0 from the IF6 bundle.
- Table cell map: the warning text, the package names, permissions, EXIT_CODE values, test counts, coverage, lint results moved from cells to sentences; 'N/A' -> 'not run'.
- Internal words removed: 'nested lab', 'L0' -> KVM guest, outer host.
- style-check: 0 FAIL; 16 W11 WARN on sentences whose identifiers are paths, modes, commands and package names (kept). render --check: 0 errors.
- Model record: IF6 SUMMARY.md: all steps on google/gemini-4-carbon. The models line says patch and tests by Gemini 4 Carbon (the earlier page text, also Gemini's, is replaced).

## core-admin-linux receive-updates-lock
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks and names #254; lead says why it is a denial of service and not a security issue; the policy line; the fix; status; result: short table, sentences, two excerpts; disk-space notes; environment; file table.
- Corrected or added (sources: lane record EXP-U1-sub SUMMARY.md line 10, PR #254 fd8c3383d481; snapshot: marmarek comment 2026-12-12T17:53:53Z, head 07d3c732): the page had no status; it now says the fix was the first version of #254, marmarek preferred another design, and the 14 Dec version keeps one transfer at a time (case S3 of the keyring record).
- Internal words removed: 'nested in KVM', 'the lab is shared' -> 'other tests used the same system'.
- New excerpts: live-e2e-lock.log 14-24, 160-169.
- style-check: 0 FAIL, 1 W11 WARN (the race path, kept). render --check: 0 errors, 1 WARN on the patch name in a link target (table fits at 390 px).
- Model record: EXP-U1, EXP-U1-sub and EXP-U1-ver records name no model.

## core-admin-linux vmupdate-agent-archive-cleanup
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead; status; result table and two excerpts (the two logs are 15 lines each); unit tests; 'Not part of this fix'; environment; file table.
- Corrected (source: JUDGE-QUEUE held/EXP-U1b-ver-vmupdate-agent-archive-pr.md, 12 Dec): 'planned PR on QubesOS/qubes-core-admin-linux, not posted yet' -> not sent upstream: no user report, and the maintainers asked for reported problems first (qubes-devel msg06016, linked).
- New excerpts: logs/f02-before.log 4-15, logs/f02-after.log 4-15.
- style-check: 0 FAIL, 2 W11 WARN (kept). render --check: 0 errors, 1 WARN on the patch name in a link target (fits).
- Model record: EXP-U1b-ver names no model.

## core-admin-linux xen-efi-install-efibootmgr18
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead with who is affected; cause; status; result table with short cells and one paragraph per row; the two old blocks kept byte for byte (text tag added); who is affected; environment as prose (the table scrolled at 390 px); not covered; logs table with every file linked.
- Corrected (source: JUDGE-QUEUE held/EXP-U3-ver-xen-efi-install-pr.md, 12 Dec, and the 14 Dec stop of non-security submissions): the page had no status; it now says the PR was held on 12 Dec (few users, four PRs waiting, Fedora 41 dom0 instead of R4.3.2) and stays in the tracker.
- Paths corrected: '0001-...patch' -> the full patch name, linked; log-30-*, log-45-*, log-60-*, log-61-*, log-62-*, log-70-* -> each file linked.
- Added: 'That reboot was not run' for the shipped plugin (the old cell put the result in parentheses; no log has that reboot).
- style-check: 0 FAIL, 9 W11 WARN (package names and commands, kept). render --check: 0 errors, 1 WARN on a long log name in a link target (fits).
- Model record: EXP-U3 and EXP-U3-ver records name no model.


## core-admin-linux dracut-lvm-system-devices (first record of #255)
- Written by this session on Claude Opus 5.5 (anthropic route, then the ai-gateway route of the same model from ~10:5x UTC on 15 Dec).
- Structure: H1 says what breaks; lead with the security grounds (same form as the 255-uki page: a qube that can write a second internal disk, what it writes, dom0 boot, precondition, what was shown); what this record is (first record, overlay image, container checks; later records linked); status; result: disks in sentences, kernel command line, 3-column table, the mechanism in sentences, two excerpts; the module in a container (table + excerpt); not covered; environment; file table.
- Verified by git (gitcheck/qubes-core-admin-linux-255): the folder's patch (commit 169fcb7) applied to the PR parent f2120f69 gives tree 7f32a55ab837ad54ce05279a415d083f38fd5b40, equal to the tree of the PR head 696df560. Added to the status: "has another commit message and the same tree".
- Corrected: old file list said l01-kvm-boot.log has a "3-case" summary; it has four boots. The fourth (rd.qubes.dom0_usb) belongs to a separate check, which docs/uncovered-territories-coverage-2026-12-12.md line 119 lists as "Not sent"; the page says so and links that page.
- Added (sources: l01-kvm-boot.log line 24; EXP-U9-ver/assemble_proofs.py line 76): the "after" image of run 3 is the stock initramfs with an appended cpio holding only etc/lvm/devices/system.devices; system.devices.sample is that file (assemble_proofs.py copied it from the overlay). The old page didn't say the image wasn't built by dracut and didn't list system.devices.sample.
- Added (sources: snapshot of #255, taken 2026-12-15T09:56Z): PR opened 12 Dec 2026, head still 696df560, marmarek's comment of 13 Dec (link from the snapshot: #issuecomment-7680047822), the later 255-uki record.
- Added "Not covered": an unencrypted install and Btrfs (the PR text's own untested list); the 255-uki record covers a Btrfs install.
- Wording: "activated before the LUKS container was opened" is an inference from dm-0 being the first device-mapper device; the stock serial log shows no LVM line before the prompt. Marked with "so".
- Table cell map: the 5-column table became 3 columns (Run | initramfs | Root that booted); "Prompt shown; unlocked luks-..." -> sentence "In each run the passphrase prompt appeared, and the test runner typed the real passphrase"; dm numbers, UUIDs and markers moved to sentences and to the excerpts (log lines 57-59,63-68 and 70-72,76-81); "Pre-LUKS lvm_scan rejects sdb (Volume group ... not found)" -> sentence citing line 673 of the run-3 serial log (that line has CR characters, so it isn't excerpted). The container results became a 3-column table plus an excerpt (dracut-module-test.log 110-112,115-116,119-123,125-126,131).
- Deliberately not kept as code spans: "entries = 0" (the old paraphrase; the log line "nonroot exit=0, system.devices entries: 0" is in the excerpt), "3-case" (corrected), "Dom0"/"R4.3.2" (case and spelling).
- style-check: 0 FAIL, 0 WARN. render --check: 0 errors, 1 WARN (link source of a long log name in the file table; the table fits at 390 px).
- Model record: lane EXP-U9-ver (SUMMARY.md) names no model.

## core-admin-linux dracut-lvm-system-devices-dom0-built (second record of #255)
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks and what this record is; lead with the security grounds; what is new against the first record (permalink at 4315c8b5 kept, plus a link to the current page); result in three sentences; status (the PR text cites this run; the module change is the same three lines as 696df560); result: build excerpt (dom0-build.log 22-28,40-46), disks in sentences, 3-column table, sentences, run A and B excerpts (run_l01_jq15.out 45-47,53-58 and 60-62,67-68,71-76), run C folded (78-80,87-92); not covered; environment; file table.
- Added (source: PR #255 body in the snapshot): "The text of #255 cites this run"; "Not covered" from the PR's own list (full dom0 boot past the initramfs, real two-disk machine, unencrypted install, Btrfs).
- Kept as the old page had it: "KSM not relevant" -> "The record doesn't say whether KSM was on in the KVM host"; the boot driver's output shows the host's boot_id but no KSM state.
- Lane IDs in file names (l01, jq15) appear only in the file table and link targets; prose links use plain descriptions.
- Deliberately changed: serial-A-*.log etc. -> each file linked by its full name; "8.2.2/KVM" -> "QEMU 8.2.2 with KVM"; "dom0-built" -> "built on dom0".
- style-check: 0 FAIL, 0 WARN. render --check: 0 errors, 1 WARN (long link source in the file table; fits at 390 px).
- Model record: no lane record names a model (JQ15-U9 has no SUMMARY.md; EXP-U9-ver names none).

## core-admin 1000
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead with the security grounds (software in a disposable meant to stay offline; the rules aren't saved; qubesd restart; precondition; 3 of 3 pings out vs 0); status (PR opened 4 Dec 2026 for QubesOS/qubes-issues#11318, head 50ef69c4 still the head on 15 Dec, a release4.3 backport tested; the later 1000-r2 record linked); result: what the test did, 4-row table, two excerpts (logs/before-stock.txt 32-44, logs/after-pr1000.txt 32-44); normal use as sentences; what was tested; environment; not covered; file table.
- Added (sources: snapshot of #1000, createdAt 2026-12-04T16:54:05Z, closingIssuesReferences #11318, headRefOid 50ef69c4; tracker proofs/QubesOS__qubes-core-admin__1000-r2/README.md, a live test of a revised commit on 14 Dec): the open date, the issue, and that a revised commit has its own record and isn't on the pull request.
- Not added: the PR text also names reboot and backup restore as triggers; this record showed the loss only after a qubesd restart, and its bare-metal restore kept drop on stock, so the grounds name only the restart.
- Table cell map: the 6-row table became a 4-row table (firewall.xml, rules after the restart, rule in the firewall qube, pings out); "named / unnamed" -> sentence "The first three rows hold for both disposables"; the QubesDB values and ping counts are in the excerpts; the two regression rows became the "Normal use" paragraphs (a 2-row table there was 378 px on a phone and repeated the sentences, so it was dropped).
- Lab names: e2e-l4-up, e2e-l4-fws, e2e-l4-d10, e2e-l4-n10 -> role names; mapping sentence ("The named disposable ends in n10, and the firewall qube in fws").
- "nested Qubes OS 4.3.2 lab on AWS (KVM; KSM on in the host, not relevant to this functional test)" -> "Qubes OS 4.3.2 ran as a KVM guest ... KSM was on in the host. This is a functional test of firewall rules and packets, so memory sharing doesn't affect it."
- style-check: 8 FAIL, all exempt (lab qube names inside the two verbatim log excerpts). render --check: 0 errors, 1 WARN (long link source in the file table; fits).
- Model record: lane L4-e2e-net (SUMMARY.md) names no model; the queue item RESUBMIT-CODE-core-admin-1000 says the model of the earlier head isn't named in the records.

## core-admin 1005
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead (the bug, the hang this test found in the first head, the second head merged); status (merged on 12 Dec 2026 at 5e6c1d25; the second head has the same tree 8f47b737 as the tested build, from traces.md); result: the failing and the normal template, two 3-column tables, the commands in sentences, two excerpts (run-1005-origHEAD-d2474612.log 35-41 and 76-80,85-87), the second head's run folded (run-1005fix.log 74-78,84-86); why the first head hangs (short paragraphs, at most two identifiers per sentence); the two run logs; environment; not covered; file table.
- Corrected (sources: docs/submissions.md "Merged pull requests" row for #1005; anonymous API read on 14 Dec, NOTES.md: merged 2026-12-12T18:13:54Z, head 5e6c1d25): the page didn't say the PR was merged; it now does. Its title quote is unchanged.
- Changed: "another test lane" -> "another test"; the quoted error "AccessDenied: invalid filename: /etc/qubes/policy.d/29-e2e-I.policy" -> "a policy file whose name had an uppercase letter made admin.vm.Kill fail with AccessDenied: invalid filename. The file was in /etc/qubes/policy.d/." (the full path carries a lab prefix and the message is in no published log of the folder; the old page is the only source).
- Table cell map: the 4-column table (case x three packages) became two 3-column tables (failing template, normal template) with Unnamed/Named columns; "fails; halted dispNNN left behind" -> "left behind"; "command runs, then qvm-run hangs in cleanup; disposable never removed (killed by hand after 6 min)" -> "hangs" plus a sentence; the case commands moved to sentences.
- Lab names: e2e-l1-dvmf / e2e-l1-dvm -> "the failing / the normal disposable template"; mapping sentence.
- style-check: 20 FAIL, all exempt (lab qube names inside the verbatim excerpts). render --check: 0 errors, 1 WARN (long link source in the file table; fits).
- Model record: lane L1-e2e-dom0 (SUMMARY.md) names no model.

## core-admin 1006
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead with the numbers; status (head 8b194aea, 2 commits, still the head on 15 Dec); result: 3-column table with short row labels and the definitions in sentences, the first head's raise in a sentence, excerpt of the four core windows (raw/run-1006.log 14-15,31-32,48-49,65-66); "The open point of this run" (kept) with its answer from the follow-up record and the PR text; the raises folded (raw/run-1006.log 17-18,34-35,51-52,68-69,83-84); what was run; how it was tested; not covered; file table.
- Corrected (sources: snapshot of #1006 body, edited 12 Dec per JUDGE-QUEUE done/L1-1006-pr-body.md): "Open point (why this record is marked NEEDS_ATTENTION) ... This needs a look before the PR's description promises immediate handling" -> the follow-up record answered it, and since 12 Dec the PR text says such balances are "not postponed" and lists the slower raise as a trade-off (the body has "not postponed" and no "at once").
- Corrected (source: snapshot INDEX title): the title quote "perf(qmemman): do not re-balance surplus on every meminfo update" -> "qmemman: do not re-balance surplus on every meminfo update" (renamed; the tag [perf:mid] is left out as on the other pages).
- Changed: "The machine is shared with other test lanes" -> "Other tests used the same machine"; qvm-prefs e2e-l1-m4 -> qvm-prefs m4 (role name, as the latency record already wrote it); "m1-m3" -> "m1 to m3".
- Added (source: raw/run-1006.log lines 92-93): the stock package was installed again after the run and rpm -V was clean.
- style-check: 5 FAIL, all exempt (lab qube names inside the folded verbatim excerpt). render --check: 0 errors, 1 WARN (long link source; fits).
- Model record: lane L1-e2e-dom0 names no model.

## core-admin 1006-maxmem-latency
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what was seen; lead with the verdict in plain words; status; result (the mechanism in short paragraphs, the verdict); the old rate block kept byte for byte (text tag added); the raises: a 3-column table (raise x with load / idle, time until the target passed the old maximum, "lock" marks), a legend table for the analysis files, the two analysis.txt files quoted whole (9 lines each), the lock note, the first-balance explanation; the old journal block kept byte for byte, folded; how the run was done; possible follow-up; file table.
- Corrected (source: snapshot of #1006 body): the verdict "The PR text should say 'not postponed' rather than 'at once'" -> "... and since 12 Dec 2026 it does".
- Path corrected: logs/L1-meminfo-rate.txt -> raw/logs/L1-meminfo-rate.txt (the file is under raw/).
- Checked and kept (sources: raw/logs-nochurn/journal-new2-b.txt lines 119 and 167, rec-new2-b.txt line 55, raw/analyze.py lines 49-53): the old table marks the idle PR 2b raise as held by a VM start, while analysis.txt shows lock_wait "-" for it. The journal has do_balloon 1.05 s before the hotplug-max write and "client disconnected, resuming membalance" 0.977 s after it; analyze.py only counts VM starts from 0.5 s before the raise. The page keeps the mark and explains the "-" in one sentence.
- Table cell map: the two 5-column tables (8 rows each) became one 3-column table of the "target above old max" times for both runs, plus the two analysis.txt files quoted verbatim, which hold every other cell (next meminfo, first balance, meminfo/s, lock); every value of the old tables is equal to the analysis files (checked row by row). "(VM start held the lock)" -> ", lock" plus a sentence.
- Changed: "another lane started a qube on the shared host" -> "another test started a qube on the same host". The old journal block still says "another lane's qube starting" inside the block, which stays byte for byte.
- factcheck: 0 items missing. style-check: 0 FAIL, 0 WARN. render --check: 0 errors, 0 warnings.
- Model record: lane L1-1006 (SUMMARY.md) names no model.

## core-admin 1007
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what is slow; lead with the result; status (head 5ba01b24, still the head on 15 Dec); result: 3-column table (CPU and backup), the stream hashes and sizes in sentences, excerpt of the eight tar-writer lines (raw/run-1007.log 36-39,75-78), backup lines folded (40,43,46,49-51,79,82,85,88-90); what was run; how it was tested; not covered; file table.
- Corrected (source: snapshot INDEX title): the title quote "perf(tarwriter): check a whole zero buffer at once" -> "tarwriter: check a whole zero buffer at once".
- Table cell map: the two hash rows left the table for two sentences (the cells were wider than a phone); "rc 0, 0, 0; restored private volume identical to the original / same" -> "rc 0, 0, 0" in both columns plus a sentence.
- Lab names: e2e-l1-a and the ntpl root -> "the test qube", "the template clone"; mapping sentence.
- Changed: "13:36-13:39" -> "from 13:36 to 13:39 UTC".
- style-check: 14 FAIL, all exempt (lab qube names in the verbatim excerpts). render --check: 0 errors, 0 warnings.
- Model record: lane L1-e2e-dom0 names no model; the queue item RESUBMIT-CODE-core-admin-w2a-1007-withdraw says the commit of 8 Dec names a tool, not a model.

## core-admin 1010
- Written by this session on Claude Opus 5.5 (ai-gateway route).
- Structure: H1 says what breaks; lead (the precondition from the PR text: the creator may create qubes and set its own feature; result in one sentence); why it isn't a security issue (the PR's own words); status (head a25d39c9, still the head on 15 Dec, related to QubesOS/qubes-issues#11317); result: the setup in sentences, 3-column table, two excerpts (raw/run-1010.log 35-38 and 69-76); normal use with the dom0 regression folded (44-47,81-84); how it was tested; not covered; file table.
- Commands and feature values with lab names (tag-created-vm-with = "e2e-l1-normal ...", the policy line, printf ... | qrexec-client-vm ...) are no longer retyped in prose; the published log lines that show them are quoted verbatim instead.
- style-check: 41 FAIL, all exempt (lab qube names in the verbatim excerpts; the tags under test carry the lab names). render --check: 0 errors, 0 warnings.
- Model record: lane L1-e2e-dom0 names no model; the queue item for #1010 says the commit of 10 Dec names a tool, not a model.

## Other edits on 15 Dec to pages finished earlier
- 255-uki: "on 14 Dec 2026 the head is still 696df560" -> "on 15 Dec 2026" (snapshot taken 2026-12-15T09:56Z).
- 255-uki, kept but not settled (reported in SUMMARY.md): "In U1, U3, H1 and H4 the root of the second disk is the first device-mapper device, mounted before the passphrase is typed." The arm summaries show the runner sent the passphrase (try=1) before the test init ran, and kernel and wall-clock times can't be lined up; the original page said the same, so it stays.
