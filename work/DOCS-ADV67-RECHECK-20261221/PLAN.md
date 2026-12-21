# PLAN: DOCS-ADV67-RECHECK-20261221

Problem: advisory 67 (xenvbd live sector-size change) states that the commit behind the tested `xenvbd.sys` <public-ip> wasn't checked and that the source of other releases wasn't read. The 21 Dec recheck and this lane's own checks settled both. qubes-issues#11420 will link the page for these facts, so each must be visible on it with commit links.

Facts to add, each checked by this lane on 21 Dec 2026:
- Qubes Windows Tools 4.3.0-1 (R4.3 `current-testing`): `xenvbd` `db1af4dede92`. The PV driver package has pinned it since August 2026 (4.2.1, `b3a10ee`, `release4.3` and `main`). The file in the package has the tested sha256.
- Qubes Windows Tools 4.2.2-1 (newest in R4.3 `current`): `xenvbd` `054c2e534d01` (pin until April 2026, and the `R4.3.0` tag). Its `xenvbd.sys` has log strings that exist only in that source. The source has the same three flaws, with two differences in steps 1 and 2. Not tested.
- Both files report version <version> but differ (sha256), so step 2 of "Am I affected?" can't map <public-ip> to 4.3.0-1.
- Upstream master still `df4cd2c55715` on 21 Dec. No reply on win-pv-devel or #11420 by 21 Dec.

Options:
A. Edit sentences only: rewrite the "Affected versions" cell and the step 2 bullets, and add the commits there. Smallest diff, but the table cell gets long, and the "Am I affected?" list has no room for hashes.
B. Edit those sentences and add one short "Affected shipped packages" section with a two-row table (release, `xenvbd` commit, result), one paragraph on how each pin is known, and the two hashes. Also add one paragraph in "What goes wrong" on how `054c2e534d01` differs. Split the 170-word second intro paragraph at its existing sentence boundaries.
C. Rewrite the page around the release picture. Out of scope: the brief asks for a fact update.

Choice: B. The tracker already uses an "Affected shipped packages" section with a small table (advisories 04, 05, 06 in folder 02), so readers and the issue get one anchor for the version facts. Everything else on the page stays byte for byte, apart from the stale "Fix" and "Upstream" dates and the model line.
