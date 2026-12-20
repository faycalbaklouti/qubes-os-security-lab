# DOCS-REFRESH-20261220-1536: plan

## Problem

One thing changed after the last refresh (20 December 2026, 09:33 UTC) that makes tracker pages old or incomplete. At 14:32:41 UTC marmarek reviewed our pull request QubesOS/qubes-core-qrexec#263 (`sec:mid`, the fix for the RemoteVM routing bug of advisory 20) and requested changes. His one inline comment, on `qrexec/policy/parser.py` line 849, the only line the fix changes, reads: "`self.target` as in the non-remote case?" It is the first maintainer reaction on that pull request.

Six pages describe #263 as open with no reaction: the upstream-status page lists it under "Medium: no reaction yet", and advisory 20, its folder index row, the README's section 2 row and WORKAROUNDS section 25.4 say only that it is open. The README's "Recent changes" has no entry for 20 December, although the 19 December entry records maintainer reactions of the same kind (marmarek's review of #712, hughsie's reply on fwupd/fwupd#11617).

## Options

A. Status pages only: the upstream-status row moves from "Medium: no reaction yet" to "Medium: fix under review", with the counts and the check time; advisory 20 (status date, Upstream row, fix section); WORKAROUNDS 25.4.

B. A, plus the README section 2 row and the folder 02 row 20 say "(open, changes requested)", as README row 207 already says for #712.

C. B, plus a "20 December 2026" entry in the README's "Recent changes" with the #263 review only.

D. C, plus the two earlier events of 20 December in that entry: Zrubi's rework of QubesOS/qubes-core-admin#1013 (advisory 67) and Kicksecure's own sdwdate fix in `master` (advisory 34). The previous refresh put both on the advisory pages but added no README entry.

E. D, plus the proof READMEs' dated lines ("open upstream ... on 18 December 2026") bumped to 20 December.

## Trade-offs

- A leaves the README and the folder index saying "(open)" where the same README says "(open, changes requested)" for #712, so two equal states read differently.
- C opens a dated entry that lists one of three events of its day, so a reader can take it for the whole day.
- D repeats facts that advisories 34 and 67 already carry, as the 19 December entry repeats facts of the upstream-status page. It adds two short paragraphs, sourced from the previous refresh's records and re-checked here (sdwdate `master` and tags at 15:47 UTC; no GitHub activity on #1013 after 09:30 UTC).
- E changes lines that are still true as dated statements. The pull request links a pinned permalink of its proof page, so the change would not reach a maintainer who follows that link, and the 20 December 09:33 refresh kept such dated lines when the state didn't change.

## Choice: D

- advisories/UPSTREAM-STATUS.md: the opening adds this check's time to the GitHub check times. The #263 row moves to "Medium: fix under review" and gains "marmarek requested changes on 20 December. On the line the fix changes, he asked: "`self.target` as in the non-remote case?"". The page's own definition of that state is "A maintainer is reviewing or testing a fix", and #999 and #712, which have changes requested too, are in it. Counts: fix under review 19 to 20, no reaction yet 50 to 49, subsections 12 to 13 and 15 to 14; the total stays 104 and Medium stays 31.
- advisory 20: status date 15 to 20 December 2026; the Upstream row adds "marmarek requested changes on 20 December 2026."; the fix section gets one paragraph with the review and the quote.
- advisories/02-outside-threat-model-worth-fixing/README.md row 20 and README row 231: "(open)" becomes "(open, changes requested)".
- WORKAROUNDS 25.4, "Permanent fix": one sentence that marmarek requested changes on 20 December 2026, as section 20 says for #712.
- README "Recent changes": a new "20 December 2026" entry, most important first: the #263 review with the quote, the sdwdate fix, the #1013 rework. One new link definition for #1013.
- Not changed: the proof READMEs of #263 (dated lines still true; reason above), README line 13 ("Issue and PR status checked 19 December 2026" is still true as written), docs/submissions.md (generated).
