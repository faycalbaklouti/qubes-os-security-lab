# ben-grande/qusal#147 (judge: CJ-TR2d, 12 Dec ~12:25 UTC)

Live body read just before the edit (updated 08:21Z, no comments). The maintainer reviews in #148, whose body already
carries a live table with `main` and PR columns (tracker 51103dc).

Item 3 did not say what the bare `drop` does; the planned clause ("every new connection from client qubes is dropped,
not only DNS") fixes that and matches the run (0/0/0 vs baseline 3/3/3). Applied.

The issue states behaviour with no evidence, so a short live result helps, but the planned table's #148 column repeats
the PR body the maintainer is already reviewing. Kept a main-only 3-row table (what breaks, which is what an issue is
for), added the 3/3/3 baseline so the 0/0/0 row means something on its own, kept the one short verbatim
`qvm-firewall list` fold (the decisive proof for item 1) and the link to the tracker record (34b6a0f), and pointed to
#148 for the run with the fix. Checked rows against run.log. Item 2 marked as code reading. Item 4 and the sentence after
it not touched.

Edit: one PATCH at 12:25:28Z, 1198 -> 2692 chars, folds balanced, disclosure line last.
