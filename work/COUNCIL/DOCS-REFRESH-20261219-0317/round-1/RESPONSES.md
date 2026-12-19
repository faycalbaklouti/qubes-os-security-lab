# DOCS-REFRESH-20261219-0317, round 1: responses

Author: Claude Opus 5.5 (ai-gateway-anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra (cut and reader). `git diff --shortstat` before this round's changes: 11 files changed, 65 insertions(+), 37 deletions(-); after: 11 files changed, 66 insertions(+), 38 deletions(-). The diff grew by one line: advisory 12's new sentence on volume imports (reader point 5.1).

## Cuts

1. README, "No R4.3 package has them yet: the newest client ..." → taken as written ("No R4.3 package has them yet. The latest R4.3 client, 4.3.36, predates the fixes."). The version stays, because it tells a user whether the installed client has the fixes.
2. README, `qvm-template` "now accepts only packages containing regular files and directories exclusively" → adapted: "only ... exclusively" says the same thing twice. Taken in the pull request's own words: "`qvm-template` now allows only regular files and directories in a package".
3. README, "A restore now reports an error instead of success when archive extraction fails." → rejected. It drops "backup", and "reports an error" loses the exit status that scripts check. The original keeps a plain verb ("can't extract") instead of a nominalization.
4. README, "When removing two qubes, `qvm-remove` reports where the second is in use instead of crashing." → taken as written.
5. Advisory 02, signed-commits sentence → rejected. It is existing text outside the update, and its fact is unchanged.
6. Advisory 12 status row, "One fix merged on 19 December 2026." → rejected. It reads as a headline and loses the subject of the row ("One part" of the page's findings). The row keeps the base's structure.
7. Advisory 12, delete "One part is fixed upstream." → rejected. The next paragraph starts "The rest was not sent", which needs this sentence.
8. Advisory 12, "A restore now exits with an error if archive extraction or the data import process fails." → taken as written, with one new sentence after it (reader point 5.1 below).
9. Advisory 33, drop "of that revision" → rejected. The page names two revisions, and the earlier one has its own proof (`3-r3`). The phrase says which one the test covers.
10. UPSTREAM-STATUS, "No release includes the fix yet." → rejected. It is the existing definition in the state table, outside the update.
11. UPSTREAM-STATUS, "Reported without a maintainer reply." → rejected for the same reason.
12. UPSTREAM-STATUS, "That night we moved key loading into one Python program and replied." → taken as written.
13. UPSTREAM-STATUS, "queued the client fix for openQA" → rejected. The page uses "queued the fix for an openQA test run" for the same event on qubes-mgmt-salt#50, and the two rows should match.
14. Advisory 33 (the cut that wasn't found because of its quotes), "Revised on 16 and 18 December 2026." → adapted. The section above the table now quotes DemiMarie, so the cell drops the quote and keeps the base's form: "open, the pull request revised on 16 and 18 December 2026."

## Reader

5.1 Does the merged #545 still detect failed volume imports? No, and that was a real gap in the text. The merged code (`eef200f`, `qubesadmin/backup/restore.py`) counts tar errors, a forced cleanup and a non-zero exit of the import process. But `_handle_volume_data()` still catches every exception of a qube's volume import and only logs it. The 12 December commit had a `raise` there, and the 16 December rework dropped it (the rework record lists that case under "Not covered"; the truncated-chunks record says the `raise` covered it). Changes: advisory 12 adds "A failed import of a qube's volume is still only logged if `tar` succeeds." The coverage page's U8-04 row now says "`[bug:low]`, merged on 19 December without the check for a failed volume import". Its dom0-home part is in the merged code: the commit message names the uncompressed dom0 home, and the rework record's live run shows exit 0 before and exit 1 after. The pages that say "the inner `tar` errors" name the item that #11402 tracks; none says "only".

5.2 The R4.3 statements rest on the upstream `release4.3` branch (head `57a4b6c`, "version 4.3.36", 16 November) and on the R4.3 dom0 `current` and `current-testing` repositories, which list `python3-qubesadmin` up to 4.3.36 (NOTES.md). `main` is the R4.4 line: its newest version commit is "version 4.4.3".

5.3 "The same takeover through qubes-ansible" lost its referent when the restore-tag item moved up. Even before, it meant the `disp-mgmt-<target>` takeover two sections up, not the item above it. It now reads "An untrusted backup qube named `disp-mgmt-<target>` gets root in `<target>` through qubes-ansible.", the Medium row's wording with the tool changed (advisory 87 describes exactly that).

6. Sentences the reader would skip:
- "The latest R4.3 client, 4.3.36, predates the fixes." Kept: point 4 of the reader says the merged-versus-released distinction is what tells users whether updating protects them, and this sentence gives the version to compare with.
- The signed-commits sentence of advisory 02: kept, existing text outside the update.
- The two #1010 sentences of advisory 02 were stale: #1010 is closed, so "needs a rework before it can be merged" and "does not test that combination" no longer apply. They now say what the tag-protection proof says today ("Merged together with this change, it would have broken paranoid restore ... #1010 was closed without a merge on 16 Dec 2026"): "`#1010` would have broken paranoid restore if merged together with `#1032` ([proof]). Its filter also dropped protected tags that dom0 had set, so this audit closed it ([closing comment])."
- "Our revision and answer went out on 16 December." Kept: existing text, and it dates the revision that the one of 18 December replaced.
- "At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open." Kept: existing text, and the anchor of the paragraph's "By 19 December".

7. These are tracker pages, not a pull request, so there is no testing section. The proof records are linked where a claim rests on them.
