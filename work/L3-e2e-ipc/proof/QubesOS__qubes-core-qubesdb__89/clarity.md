# QubesOS/qubes-core-qubesdb#89 (head 26bc7ef9)

Verdict: needs changes

The Tested paragraph is honest and clear: it's a regression-only run, and the fixed error paths are covered by the harness. The rest needs work:
1. The opening sentence is one run-on of about 70 words with roughly 15 identifiers. A busy reader gets nothing from the first two lines. Put a plain lead first and keep the detail after it.
2. The "Versions and daemon hashes" fold shows `e3b0c44298fc1c14` for all three reference binaries. That is the SHA-256 of empty input (the extraction failed), so it looks as if the binaries were never checked. The real match is in the swap log and the README (`95ad9d98...`). Remove the fold.
3. GitHub shows CI red. The explanation (the Windows build job's VM couldn't start, all Linux jobs passed) belongs in one visible line. It also matches the existing "Windows build was not tested".
4. "happy to rebase" is a helpdesk phrase, and "the quota PR" should be a link (#88).
5. The test-script, package-swap and CI folds won't get opened. The before/after folds are near-identical regression logs. Keep them, since they are the evidence for "no regression".

## Edits

replace: ``db-core.c` zeroes only `value_len` bytes before freeing values,`
with: `Small memory-hygiene fixes in `qubesdb-daemon`, with no user-visible change: freed memory is now fully zeroed, and a few error paths no longer leak or misbehave. In detail, `db-core.c` zeroes only `value_len` bytes before freeing values,`

replace: `Note: overlaps with #80/#81 and the quota PR; happy to rebase. Windows build was not tested.`
with: `This overlaps with #80/#81 and #88; I can rebase. The Windows build was not tested: the red `continuous-integration/pullrequest` is the `r4.3:build:vm-win10` job, whose runner couldn't start its build VM (`QubesMemoryError / Not enough memory to start domain`, [job 18899279475](https://gitlab.com/QubesOS/qubes-core-qubesdb/-/jobs/18899279475)). All Linux build, install and reproducibility jobs passed.`

remove fold: `Test script (dom0) and the in-qube flood script`

remove fold: `dom0 package swaps: base build for e2e-l3-q0, PR build for e2e-l3-q89; stock restored`

remove fold: `Versions and daemon hashes`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the `[low priority]` title, "Hygiene/correctness fix (no `dom0` memory corruption demonstrated)", the Tested paragraph with the RSS numbers and its "no user-visible effect" caveat, `Related to QubesOS/qubes-issues#11373`, the before/after folds, and `Written with AI assistance.` as the last line.
