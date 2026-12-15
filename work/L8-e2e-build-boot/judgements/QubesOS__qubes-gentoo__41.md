# Clarity judgement: QubesOS/qubes-gentoo#41 (head e122cb9e8a27, 3 commits, open, no reviews or comments yet)

Verdict: planned body needed changes; final version in `QubesOS__qubes-gentoo__41.final-body.md` (about 14.5 KB, folds balanced). Not PATCHed; the orchestrator applies it.

What a maintainer needs first: what breaks, in plain words, then the three commits, then one table. The planned opening was a single 70-word sentence packed with paths and `git` flags; replaced with two plain sentences plus a short "why" paragraph.

Accuracy fixes (the claim must match the trace):
- Table claimed stock `rc=0` for the "refs/tags/v4.2.38 -> v4.2.26 tag object" case and for HEAD mode. The log has no stock run for either: case C was run against the old draft `6a364048`, and HEAD mode only on the PR. Both stock cells now say "not run" (case C notes it takes the same `--points-at` path as case B, which was run).
- The `[old-pr-6a364048]` trace line is an editing-diary artifact; replaced with `[...]`, and the draft SHA is not mentioned anywhere.
- Before/after differ in package version too (shipped 4.2.26 vs 4.2.38 built from the branch). Added one honest sentence: stock 4.2.38 was not built, and the `network-manager` gating that causes the failure is identical in both ebuild versions. A maintainer would ask this first.
- The planned "0 blocked" row was confusing (same "0" before and after). Split into clearer rows: before "nothing passes at all", after "rejected, 0 packets leave the NetVM" (the capture shows only the 3 allowed pings).

Coverage: all three commits described (eclass tag/header/HEAD checks, HEAD mode, GNUPGHOME under ${T}; networking USE without NM, conntrack-tools, iproute2, nftables, /sbin/nft, antispoof service added; /etc/yum*/dnf*/init.d cleanup). Manifest re-sign, optional -r1 bump and the <4.2.35 python-daemon note kept in one "Merge note" paragraph. Untested scope (merged-usr 23.0 not booted, test-only PYTHON_COMPAT widening) kept in its own short paragraph.

Trace trimming with `[...]`: dropped loop-device/mount noise, emerge sync/news/masked-groff noise, binpkg listings, tar lines, the `/srv/qubes-lab/...` path, `boot_id`, the transient systemd unit/invocation lines, and the 30-line binary-merge log (kept the 4 decisive "Completed" lines). Dropped the contradictory `/etc/init.d` ls + "removed cleanly" pair; kept the `qlist` line that actually proves the cleanup. Marked the nft table listing as cut by the test script (it is truncated in the raw log itself). Lab qube names `e2e-l8-gcl`/`e2e-l8-gtpl-pr41` replaced with `test-client` (noted next to the raw-log links).

Kept: tracker URLs at e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba (README + both raw logs, all verified to exist), `Fixes QubesOS/qubes-issues#11387`, `Written with AI assistance.` as the last line. No bold-headed bullets, no em dashes, no model names. Title `[bug:low]` suffix is fine.

Note for the orchestrator (not body text): the live body is still the old 596-byte version that says "Tested in container"; the final body replaces it.
