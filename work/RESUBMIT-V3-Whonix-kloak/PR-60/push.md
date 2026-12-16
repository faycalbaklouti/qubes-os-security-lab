# Push instructions for Whonix/kloak#60

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-Whonix-kloak, the code author of this revision). For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's one commit (`2c0d2db6`). The old commit checked both values after a socket was chosen and stopped the whole scan. The new one tightens the two loops in `scan()` that already collect and filter the candidates, so unsafe entries are skipped and the scan goes on (reasons in DECISION.md). Its author session is recorded (this lane); the old commit's was not.

| | |
|---|---|
| PR | https://github.com/Whonix/kloak/pull/60 |
| Head branch | `fix/validate-wl-compositor-env` (in our fork, presumably `faycalbaklouti/kloak`; check the PR's head repository) |
| Head on GitHub now | `2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4` (snapshot taken 2026-12-16T05:11:57Z, and `refs/pull/60/head` fetched at 05:21 UTC) |
| Bundle | `kloak-60.bundle`, sha256 `16cb1110e87097d5b1ae3ec4057f4a5195c4a1cecbf7ba7c755da720638fdb2a` |
| Ref in the bundle | `refs/heads/fix/validate-wl-compositor-env` = `bbf2b2044ffdef22a4a169c67f47bbcaa0e11942` (unsigned) |
| Parent | `bf7ab35694247ae2b122b64f05b6edf88013e8cd` (upstream `master`, unchanged since the PR was opened) |
| Tree that the shape review judged | `63321de2aa1a8cae31489f9104d857437224bf3f` (council round 3, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `find_wl_compositor: validate runtime dir and Wayland socket [bug:low]` |
| Diff against `master` | old head: `1 file changed, 11 insertions(+)`; this revision: `1 file changed, 6 insertions(+), 2 deletions(-)` |

## Steps

1. Read the PR and issue #59 again (body, comments, reviews, head). If anyone has commented or reviewed since 16 Dec 05:11 UTC, stop and follow their word.
2. In a clone of our fork that has upstream `master`:

   ```
   git bundle verify kloak-60.bundle
   git fetch kloak-60.bundle refs/heads/fix/validate-wl-compositor-env
   git checkout -B fix/validate-wl-compositor-env FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 63321de2aa1a8cae31489f9104d857437224bf3f
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign the commit without changing it (`git commit --amend --no-edit -S`, author date kept), then check the tree again: it must still be `63321de2aa1a8cae31489f9104d857437224bf3f`. The PR's current commit is signed the same way.
4. Push once:

   ```
   git push --force-with-lease=fix/validate-wl-compositor-env:2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4 origin HEAD:fix/validate-wl-compositor-env
   ```

5. Publish the proof folder `proof-for-publish/Whonix__kloak__60-r2/` from the lane dir and put the permalink of its README where `body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/Whonix__kloak__60-r2/README.md`.
6. Replace the PR body with `body.md`. The title stays. No reply is owed to anyone (no reviews or comments on the PR).
7. The held issue-edit for #59 (`RESUBMIT-V3-ISSUES-other-5-kloak-59`) links the old proof folder `Whonix__kloak__60`. That folder describes the old commit `2c0d2db6`; when that item is re-judged, its links should point at `Whonix__kloak__60-r2`, which shows the same base-package lines.

## Checks already done on this commit

- `style-check --kind commit-msg --repo Whonix/kloak`: 0 failures, 0 warnings (INFO only).
- `style-check --kind shape --git . --base origin/master`: 0 failures, 0 warnings; 8 changed non-test code lines.
- `py_compile`, bandit (8 Low on base and on head), `black -l79 --check` and pylint (10.00/10) on the file: same result on base and head.
- Council: plan (round 1), patch (round 2) and shape (round 3, ship) by GPT 6.3 Astra; every point answered (`COUNCIL/RESUBMIT-V3-Whonix-kloak-PR-60/round-*/RESPONSES.md`).
- End to end: .deb built from base and head in a Debian 13.8 guest, base, head and revert arms, five cases each (proof folder).
