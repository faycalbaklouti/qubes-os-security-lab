# DOCS-PROOFS-04-A2: summary

Lane DOCS-PROOFS-04-A2 (successor of DOCS-PROOFS-04, which left only BASE.txt and FILES.txt) rewrote the 26 proof
pages of the public tracker listed in FILES.txt. Base: tracker main `6bf3647f8b8f94532f309fad17a8c724462f1fd6`
(18 Dec 2026 02:18:57 UTC). The patch touches only those 26 README.md files: no file, folder or link target was
renamed, moved or deleted, and no other file changed.

## Council

Three prose rounds on the combined patch, each with one critic from another model family: GPT 6.3 Astra
(`openai/gpt-6.3-astra`) did the cut pass and the reader test of every round, as the result table of each round's
council SUMMARY.md shows. All three rounds are clean (0 open reader points, lead restated). The records, with this
lane's RESPONSES.md for each round, are in `COUNCIL/DOCS-PROOFS-04-A2/round-1`, `round-2` and `round-3` on the lab
host.

| Round | Cuts proposed | Taken | Rejected |
|---|---|---|---|
| 1 | 50 | 33 as written, 12 in part | 5 |
| 2 | 74 | 63 as written (1 more not found in the text) | 10 |
| 3 | 61 | 53 as written | 8 |

Points of round 1 taken in part were reworded by this lane, and round 2 reviewed that wording. From round 2 on, each
cut was taken word for word or rejected, so the final text is round 3's input plus the critic's own cuts. Round 3
was the last round the brief allows. Two edits came after it, and both put back wording of the base page on 997: the
`qvm-connect-tcp` row label and the `<client> <server>` form of the explicit rule. In round 3, cuts 40 and 57 were
first applied because my reject list was numbered one place off, then put back to the text the round reviewed.
Because the accepted cuts carry the critic's wording, the `Models used:` line of the 25 pages with text from this
lane says "cut-only review by GPT 6.3 Astra".

## Models used

| Step | Model |
|---|---|
| Fact gathering, rewrite of all 26 pages, renders, checks, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, this lane's only model; the writer gate picked it because Fable 5.2 was unavailable at start, see `family.note`). No refusal fallback answered any turn: every model field of the session transcript (244) is `claude-opus-5-5`, provider `anthropic`. |
| Withdrawal note of the #1033 page | Facts and wording follow the held tracker note of lane CLOSE-11414, drafted by Claude Fable 5.2 and council-clean in its round 9; the quotes were checked again here against the saved threads |
| Council critic, rounds 1 to 3 (cut pass and reader test) | GPT 6.3 Astra (`openai/gpt-6.3-astra`), from the result table of each round's council SUMMARY.md; the wording of the accepted cuts is its own |

## What changed, per page

All pages got the same skeleton where they needed it: a title that states the claim, a lead of a few sentences (what
was shown, on what, when, links to the logs), a status paragraph when the PR moved on, short sections, tables of at
most four columns, file lists with descriptions, the pipeline's per-step model table kept byte for byte, then one
`Models used:` line and `Written with AI assistance.` last (after the pipeline table, where the checker and the
pipeline expect them; the pipeline replaces its table in place between its markers). Test qubes with lab names
(`e2e-l4-*` and so on) are named by role, with one sentence giving the name pattern in the logs, except inside
quoted commands, policy lines and output, which stay as run; on 997 the explicit policy rule is quoted in the base
lead's form, `<client> <server>`. "nested lab on AWS", "lab A/B", "L0" became "running
nested under KVM", "system A/B", "the KVM host". Every fenced block and every pipeline models block is byte-identical
to the base (checked with `checks/verbatim_check.py`); a missing fence language was added where the render tool
asked for one.

| Page | Main changes |
|---|---|
| 1011 | Lead with date and logs; status: PR open, description links 1011-revision; issue #11365; refusal message as a text block; QubesDB path moved out of the table (now fits a phone) |
| 1014 | Lead; status: 1014-r2 replaces this page (it says so itself); issue #11371; environment as a small table; first attempt described under Files |
| 1015 | Lead; status: description links 1015-r2; issue #11372; the journal error in its own section |
| 1016 | Lead with the key numbers; status: 1016-r2; notes split into "What the rows show" and "Not covered"; timestamp moved out of the table; machine details as a list |
| 1017 | Lead; status: 1017-r2; issue #11374; policy line and command as text blocks; arguments written as `F+...` with `F` defined (table now fits a phone) |
| 1018 | Lead; status: description links 1018-r2 (same commit); the two full-screen screenshots embedded (looked at: before shows 3 states as run-on text, after the 9-row table and graph) |
| 997 | Lead; status: 997-revision and 997-commits; policy rules listed above the table (now fits a phone), the explicit rule in the base lead's `<client> <server>` form |
| 999 | Light edit: status line on the three-commit split and 999-commits; model line extended |
| backup-restore-default-dispvm | Title and lead mark the report withdrawn; quotes of marmarek and ben-grande with links; old security grounds kept in a fold marked withdrawn; 6-column table (911 px) cut to 3 columns; #1026 note corrected |
| backup-target-vm-hang | Title; status: the fix is #1024, now five commits, with links to 1024 and 1024-commits; commands listed under the scenario table; unit-test table with short link texts |
| created-by-removed-qube | Light edit: status line on the two-commit split and 1025-commits; model line extended |
| dom0-home-chown | Light edit: status line on the three-commit split; model line and disclosure moved after the pipeline table |
| empty-payload-set | Title names #1019; status: issue #11400, 1019-commits; cause section; build table without the 64-character hash |
| expire-on-resume | Title names #1036; status: description links 1036-r3; both 7-column tables (656 and 685 px) turned around (one column per run, units in the row labels); "Must keep working" in two columns; the three runs as a list |
| features-request-events | Title names #1022; status: 1022-commits; companion client change marked as not sent as a PR; the internal lane path to the widget log dropped |
| features-request-limit | Title names #1023; status: 1023 page; bold-label lists and em dashes removed; 5-column table (874 px) became a 3-column table plus sentences; boundary checks in their own table; bare-metal run states it used the 4.3 form of the change |
| hvm-stubdom-netvm-change | Title says first version, not posted; status: held, replaced by v2 |
| hvm-stubdom-netvm-change-v2 | Title says it is #1029 as first posted; status: review outcome and where the fix went; build table without 64-character hashes; result tables kept cell for cell |
| paranoid-restore-policy | Light edit: model line and disclosure moved after the pipeline table; policy block labelled |
| pci-live-detach | Lead with the log folder; "With the two commits" column renamed "With the fix" plus which rows used which commits; KSM and nested wording; unit-test table headers in words |
| protect-backup-restore-tags | Title names #1032; status: 1032-r3; 9-column table (1012 px) cut to 3 columns (stock and reverted columns were identical in every row, now said so); #1010 corrected; heading "Trade-off and interactions" kept |
| qmemman-balance-guards | Title; the three bugs as a numbered list (the table was 769 px); #1006 corrected |
| required-block-ro-and-busy | Title names #1021 and "first version"; status: the revised change moved the check out of `devices/block.xml` |
| zfs-remove-empty-parent | Status: the PR was never opened, and why; commit details as a list; mutant results as a list; dataset paths moved out of the live table |
| 703 | Light edit: bold "Result:" lead unbolded and "current branch" made "the branch as of 16 Dec"; "the lab's own names" reworded; model line in the step-by-model form, after the pipeline table |
| 704 | Lead; status: description links 704-conntrack; issue #11321; the two reasons as a list; lab names by role |

## Facts corrected or added, with sources

- #1006 is closed without a merge (16 Dec 12:06 UTC), not open: `docs/submissions.md` (Closed), queue record `done/RESUBMIT-V3-core-admin-3-PR-1006-withdraw.md`. Page: qmemman-balance-guards.
- #1010 is closed without a merge (16 Dec 10:25 UTC), not open: `docs/submissions.md`, `done/RESUBMIT-V3-core-admin-5-PR-1010.md`. Page: protect-backup-restore-tags.
- #1033 closed unmerged and qubes-issues#11414 closed as not planned on 14 Dec, report withdrawn: `docs/submissions.md`, `done/CLOSE-11414.md`, `held/CLOSE-11414-tracker-note.md` (the held status note, blocked then by the issue-link gate, which now skips `proofs/`). marmarek's comment 7696352602 and ben-grande's comment 7701030009 were read again in `CLOSE-11414/threads/raw-*`. Page: backup-restore-default-dispvm.
- The open revision of #1026 adds only the two `admin.property.Get` rules and no `admin.vm.Create.DispVM` rule: snapshot `QubesOS__qubes-core-admin__1026.diff`; paranoid-restore-policy page. Page: backup-restore-default-dispvm.
- #1029: opened 14 Dec with the v2 refusal (signed `639dab77`, tree `2ddc1091`, `done/IF10-6829-pr-v2.md`); marmarek on 16 Dec 15:27 UTC: "I would insist on a proper fix here."; the fix is qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78 (both open, `docs/submissions.md`); regression tests replaced the refusal on 17 Dec (review reply of 17 Dec 20:08 UTC in snapshot `QubesOS__qubes-core-admin__1029.json`; netvm-change-tests page). Pages: both hvm-stubdom pages.
- The v1 HVM netvm change was never posted: `held/IF10-6829-pr.md`. The ZFS PR for #9855 was never opened: `held/IF7-9855-pr-v2.md` (spacing) and `held/IF7-9855-pr-v2-spaced.md` (non-security submissions stopped on 14 Dec).
- Newer records linked from the PR descriptions (snapshot of 18 Dec 01:29 UTC): 997-revision, 997-commits, 999-commits, 1011-revision, 1014-r2, 1015-r2, 1016-r2, 1017-r2, 1018-r2, 1019-commits, 1021, 1022-commits, 1023, 1024, 1024-commits, 1025-commits, netvm-change-tests, 1032-r3, 1036-r3, 704-conntrack. Each existing page was checked in the clone.
- States checked with the anonymous API on 18 Dec: #840, qubes-issues #6829, #9855, #9739, #8867, #8481, #8618, #9963 and #9256 are all open, so those statements stay.
- pci-live-detach: the "after" runs used commits 1 and 2 (`live/11`, `live/12`, `live/14`), the no-driver row all three (`live/18`), so the column is now "With the fix" with that note.
- features-request-limit: the bare-metal "after" run used the 4.3 form of the change (judge record `done/EXP-U7-ver-core-admin-features-request-limit.md`; sha256 `3de1dbb1...` at line 27 of `bm-swap-run.log`).
- features-request-events: no PR for the companion client change exists (`docs/submissions.md` lists every PR of the account).
- Run dates added from the log headers (12 Dec for most, 14 Dec for expire-on-resume, computed from its `tick.log` epoch times).

## Not verified

- Whether the current heads of the open PRs have the same trees as the commits these pages tested. Several heads have new hashes after signing or the 16 Dec test-commit splits; the pages state only which record each PR description links.
- Whether the bare-metal runs of 999, 1011-revision and the other newer records cover the exact current heads: not this lane's pages.
- Links into these pages from GitHub items outside the hourly snapshot (closed and merged items, their comments): their bodies couldn't be searched without API quota. Links the publisher writes are commit permalinks, which keep the old anchors.

## Checks

- Renders: `renders/` has, per page, the desktop-light screenshot before and after and the phone-light screenshot after (the tool's full set is in the lane dir on aws2 and was looked at, desktop and phone, light and dark, folds closed and open). The five screenshots that 1018 and dom0-home-chown embed were put in place for the renders and the LFS pointers restored before the patch was made.
- `render_md.py --check`: 0 errors on all 26. Remaining warnings: three "unbreakable run" warnings in two-column tables of the Fable pages, which are false positives (the link renders as the short word "patch"; seen in the phone render), and one long row of a result table of hvm-stubdom-netvm-change-v2 kept cell for cell.
- Phone width (390 px, 324 px content): measured for every table before and after. The worst tables of the old pages were 769 to 1012 px wide; the primary result tables of 1011, 1014, 1017, 997, required-block, qmemman and expire-on-resume now fit, and #1033, 1018, zfs and protect-backup-restore-tags are within 25 px. Still wider than a phone, by design: comparison tables of four columns or with long verbatim error strings (1016, backup-target-vm-hang, empty-payload-set, features-request-events, features-request-limit feature counts, pci-live-detach, the two hvm pages, 703), and the tables of the three Fable pages that got only light edits. Those scroll inside their own box on GitHub's mobile view.
- style-check `--kind issue`: from 298 FAILs and 453 WARNs on the old pages to 178 FAILs, all exempt, and 6 WARNs. The exempt FAILs: model names, lane and run IDs and "orchestrator" inside the pipeline's per-step tables (kept byte for byte), lab qube names inside quoted commands, policy lines, output and file names, the folder name `nested-lab/` in links, and the `uname -r` string `7.0.0-1021-aws` on the zfs page. The WARNs: S6 long sentence on the `Models used:` line of 999, backup-restore-default-dispvm, created-by-removed-qube and dom0-home-chown (one line has to list every step and model); W11 on two file inventories (expire-on-resume run folder, hvm-stubdom-netvm-change test suites), where the exact names matter more than the count. Per-page numbers: `checks/stylecheck-after.txt`.
- Verbatim blocks: rerun after the last edit, 26 of 26 pages byte-identical to the base in every fenced block and pipeline models block.
- Facts: `checks/fact_check.py` compared the numbers, code spans and names of each base page with its new text. 80 tokens on 18 pages are not there word for word, and each was looked up. They are lab qube names, now named by role with the log name pattern on the page; the values of the two expire-on-resume tables, which were turned around and carry the unit in the row label (all 22 values present); and the same fact in the project's words (`@anyvm` as "every qube", `TemplateVM` as "template", `netvm=None` as "without a net qube", the 1017 arguments as `F+...` with `F` defined, file patterns spelled out as file names). Only the internal lane path to the widget log on features-request-events was dropped on purpose.
- Anchors: the titles of 19 pages and 38 section headings have new anchors (`checks/anchor-detail.txt`). No page of the tracker and none of our open GitHub items (snapshot of 18 Dec) links to a removed anchor. The two section anchors that tracker files link to, `#conditions-and-limits` on 999 and `#trade-off-and-interactions` on protect-backup-restore-tags, are kept. The line anchors `#L55` (1016) and `#L192` (999) appear only in internal council notes, the first pinned to commit `6ba87e62` (`checks/anchor-check.txt`).
- Patch: `docs.patch` holds the 26 files of FILES.txt and nothing else, and `git apply --cached --check` passes against the base commit.

## Follow-ups for other lanes (files outside this patch)

- `proofs/README.md`, the index: the row for expire-on-resume says "(fix not sent yet)", but #1036 is open; the row for backup-restore-default-dispvm still reads as an active finding. The held note CLOSE-11414 has a corrected row.
- The description of qubes-core-agent-linux#703 links its proof with a trailing period (`.../README.md.`, snapshot), which may break the link.
