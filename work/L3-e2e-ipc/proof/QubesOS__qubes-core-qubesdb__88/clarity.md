# QubesOS/qubes-core-qubesdb#88 (head d6b5e283)

Verdict: needs changes

The Tested paragraph is strong and matches the proof README (40,000 entries / 124 MB vs 5,592 / 19 MB). Problems:
1. The opener lists missing caps but not the effect. The live run shows it: root in any qube can grow its dom0 `qubesdb-daemon` without limit (2 MB to 124 MB here).
2. Two behaviour notes from the README are missing, and a maintainer needs both to judge the change. Inside the qube, `qubesdb-write` still reports success and the qube's own copy keeps all entries; only dom0's copy is capped. The queued-reply quota was not exercised. The non-blocking `init_vchan()` half also has no dedicated live check beyond normal start and the qubes-db restart. The body should say that rather than let the Tested paragraph imply it.
3. The "Versions and daemon hashes" fold is actively misleading. All three `reference ... qubesdb-daemon` hashes are `e3b0c44298fc1c14`, which is the SHA-256 of empty input (the `rpm2cpio` extraction in that line failed). A careful reviewer would conclude the PR binary was never checked. The README's hash check comes from the swap log instead (`b36ff99b...` matches). Remove the fold. The swap fold is RPM noise too and is better left to the README.
4. GitHub shows CI red. The explanation (Windows build job couldn't start its VM, all Linux jobs passed) is hidden in a fold nobody opens. Make it one visible line.
5. "happy to rebase" is a helpdesk phrase.
6. The test-script fold (with the generic swap-start.sh) won't get opened.

## Edits

replace: `Per-VM `qubesdb-daemon` instances in `dom0` have no cap on stored entries, value bytes, or queued replies, and `init_vchan()` still uses blocking vchan initialization.`
with: `Root in a qube can make that qube's `qubesdb-daemon` in dom0 grow without limit: the per-VM daemons have no cap on stored entries, value bytes, or queued replies. `init_vchan()` also still uses blocking vchan initialization.`

replace: `Note: overlaps with open PR #80 in `db-cmds.c`/`db-daemon.c`; happy to rebase once #80 lands.`
with: `This overlaps with open PR #80 in `db-cmds.c`/`db-daemon.c`; I can rebase once #80 lands.`

replace: `dom0 writes, watches, `qubesdb-rm`, a restart of the qube's qubesdb and shutdown worked the same with both. Commands and raw log:`
with: `dom0 writes, watches, `qubesdb-rm`, a restart of the qube's qubesdb and shutdown worked the same with both. Inside the qube, `qubesdb-write` still reports success and the qube's own copy keeps all 40,000 entries; only dom0's copy is capped. Not exercised live: the queued-reply quota (needs a custom vchan client in the qube). The non-blocking `init_vchan()` change was covered only by the normal qube start and the qubes-db restart. Commands and raw log:`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8e1d88f9d2a54334c102e1953c4a43aae2e9777f/proofs/QubesOS__qubes-core-qubesdb__88/README.md`:
````
```text
main: dom0 daemon RSS 2124 -> 124000 KiB, entries under /l3/ in dom0's copy: 40000
PR:   dom0 daemon RSS 2000 -> 19040 KiB, entries under /l3/ in dom0's copy: 5592
      dom0 daemon log: VM quota exceeded, refusing writes that need more room
```

CI: the red `continuous-integration/pullrequest` is the `r4.3:build:vm-win10` job, whose runner couldn't start its build VM (`QubesMemoryError / Not enough memory to start domain`, [job 18899277883](https://gitlab.com/QubesOS/qubes-core-qubesdb/-/jobs/18899277883)). All Linux build, install and reproducibility jobs passed.
````

remove fold: `Test script (dom0) and the in-qube flood script`

remove fold: `dom0 package swaps: base build for e2e-l3-q0, PR build for e2e-l3-q88; stock restored`

remove fold: `Versions and daemon hashes`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the quota numbers, `Related to QubesOS/qubes-issues#7269`, the before/after folds, and `Written with AI assistance.` as the last line. The author should confirm the `init_vchan()` sentence (that qube start and qubes-db restart go through the changed dom0-side init) before posting. If that's not true, say the non-blocking change was not exercised live.
