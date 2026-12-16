# Push notes for the judge: QubesOS/qubes-notification-proxy#24, revision of 16 Dec 2026

Kind [bug:low], no security claim. Nobody has reviewed or commented on the PR, so there is no reply.

## What is pushed

One commit that replaces the PR's only commit, `ba5b801d01a25a20a3f5370d48ffc30c6a1931dd`.

| | |
|---|---|
| Bundle | `PR-24/qubes-notification-proxy-24.bundle`, ref `refs/heads/fix/notification-category-panic`, sha256 `ed741ecd48dbb99c123b2213277a8aaf5909630e198a9665b4ae5870a82ec603`; it needs `b8c3dd971f21` |
| Commit (unsigned) | `c2bb0bf04f4af8d61f3111113d2645bddf5cfcc7` |
| Tree, as approved in the shape round | `259f669e78fe761f9aff01808541f0b0db41f881` |
| Parent | `b8c3dd971f219fd2beb415570d39f15a9eb5e05f` (`main`, unchanged on 16 Dec 02:40 UTC) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 8 insertions, 1 deletion (the PR head has 11 and 1) |
| PR branch and base | `fix/notification-category-panic` on the fork, base `main` |
| Title | `PR-24/pr-title.txt`: `Return an error instead of exiting on UnknownError [bug:low]` (new commit subject plus the existing tag) |
| Body | `PR-24/body.md` |

What changed against the PR head: the `UnknownError` arm no longer sends the made-up name and the message "Notification
rejected by dom0". It sends no message, so the caller gets `org.freedesktop.DBus.Error.Failed: failed` through the client's
existing conversion. The commit message lost the `Co-authored-by: sisyphus-dev-ai` trailer and the `client:` prefix.

## Steps

1. Re-read the PR. Expected: open, head `ba5b801d`, no review, no comment. If anybody has written since, stop: their request
   comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork (`git fetch <bundle> fix/notification-category-panic`), check out `FETCH_HEAD`,
   and compare `git rev-parse 'HEAD^{tree}'` with the tree above and the author and committer with the identity above.
3. Sign (`git commit --amend --no-edit -S`); the tree must not change. `git log -1 --format=%B` must equal
   `PR-24/commit-msg.final.txt` and carry no `Co-authored-by` line.
4. `git push --force-with-lease=fix/notification-category-panic:ba5b801d01a25a20a3f5370d48ffc30c6a1931dd <fork> HEAD:fix/notification-category-panic`.
   A force-push, because the PR has one commit that is replaced and no review.
5. Publish `proof-for-publish/QubesOS__qubes-notification-proxy__24/` over `proofs/QubesOS__qubes-notification-proxy__24/`.
   Against the published copy (tracker `f2c4e6f9`) it adds `revision-2026-12-16/` (run log, script, cargo test log, RPM build
   log, six full-screen captures) and a new README.md that leads with the 16 Dec run and keeps the 12 Dec record at the end.
   The PNGs go through the tracker's LFS rules. Since the copy published at `417546a1`, it also adds `revision-2026-12-16/main-repro/` (the `dbus-run-session` source check
   of `main` and the commit), a README section for it, KSM state, and an updated model record. Put the permalink of its
   README.md where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-notification-proxy__24/README.md. The two screenshots in body.md are already published (tracker `2bbaf7ab`).
6. Replace the title with `PR-24/pr-title.txt` and the body with `PR-24/body.md` in one edit. No comment: nobody asked anything.

## Checks done in this lane

- `cargo test` (8 passed) and `RUSTFLAGS="-D warnings" cargo build --release` on `main` and on the commit, fedora:41 with
  qubes-utils-devel 4.3.17 (`revision-2026-12-16/cargo-test.log`).
- Bare-metal run (stock, patched, reverted agent), 16 Dec 02:59-03:01 UTC; the throwaway qubes `e2e-rv3n24` and
  `e2e-rv3n24-tpl` were removed at the end (log line "0 left").
- style-check: commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN; body and proof README in SUMMARY.md.
- Plan council: COUNCIL/RESUBMIT-V3-notification-proxy-PR-24-plan rounds 1-3 (option B each time; round 3's two points,
  separate trace folds and screenshots in the spoiler, accepted and applied; no clean plan round, see the item's notes).
- Shape rounds: COUNCIL/RESUBMIT-V3-notification-proxy-PR-24 round 1 (shrink, answered), round 2 (ship) and round 3 after
  the plan (ship, tree `259f669e` recorded).
- Body: prose_writer.py (Claude Fable 5.1) after shape round 3; prose rounds 2 and 3 in
  COUNCIL/RESUBMIT-V3-notification-proxy-PR-24-body (clean); body.md is round 3's cut text byte for byte.
