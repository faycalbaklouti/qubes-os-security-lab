# RESPONSES: RESUBMIT-V3-openqa-tests-qubesos-PR-70-shape, round 1 (shape)

Author of these responses: Claude Opus 5.5 (lane RESUBMIT-V3-openqa-tests-qubesos), 2026-12-16. Code author: Claude Fable 5.2 (lane EXP-U46-FABLE-PR, 14 Dec), reused unchanged. Critic: GPT 6.3 Astra, verdict `ship`, 0 blocking points.

Tree reviewed: `e407fbde02ddf49a6655b1862e340c435581597d` (commit `077adcd14c34e875e142e5c8c766977e427af154`, the PR head, on `main` `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`). `git diff --shortstat` against `main` before and after this round: 1 file changed, 47 insertions(+), 26 deletions(-), unchanged (no edit).

- Smallest fix: agreed. No change.
- State ownership (`unpack_repo_artifact()` owns download, extraction, link check and publication; both entry points delegate, and neither duplicates the filter): agreed. It matches the owner note and the duplication counts in DECISION.md. No change.
- Existing helpers (only `TARGET_REPO_DIR` is reused; no extraction helper or unit fixture exists): agreed. The repository has no tests (guide, section 3). No change.
- Deletions: none proposed. The separate `islink()` check stays, for the reason the critic gives: `isfile()` follows symlinks, so the check is what refuses link chains. No change.
- Behaviour beyond the bug (stored modes and times dropped, only `repo/` published, an existing empty destination replaced): these follow from the change of unpacker. The commit message names the modes and times. The proof page lists all three under "Other behaviour that changes". FACTS.md puts modes and times in the visible description, because a maintainer would want to know them (plan round 1, blocking point 3). The empty-destination case needs a build directory of the same minute that exists and is empty, so it stays on the proof page. No code change.
- Verification (the source matches blob `bd3e47b` of the recorded tree; the critic didn't re-run the tests): noted. The end-to-end runs and the function check ran on this tree on 14 Dec, and the tree is unchanged (DECISION.md).

No point needed a code change, so the tree stays `e407fbde02ddf49a6655b1862e340c435581597d`. Nothing goes into a tracker item.
