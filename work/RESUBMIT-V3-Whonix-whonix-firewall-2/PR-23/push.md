# Push instructions for Whonix/whonix-firewall#23

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-Whonix-whonix-firewall-2, the code author of this revision).
For the judge; the lane has no credentials and pushed nothing.

## What goes out

One commit that replaces the PR's single commit `2b646a40`. It keeps the behaviour (one nft transaction, the old
commands as the fallback) but builds the transaction from the existing `firewall_lockdown()` instead of writing the nine
statements a second time, and it has no `Co-authored-by` trailer (DECISION.md).

| | |
|---|---|
| PR | https://github.com/Whonix/whonix-firewall/pull/23 |
| Head branch | `fix/lockdown-one-transaction` in `faycalbaklouti/whonix-firewall` |
| Head on GitHub when read | `2b646a40e9a0016deb399252d85bc564a7adf8c4` (GITHUB-SNAPSHOT taken 2026-12-16T06:16:18Z; 0 comments, 0 reviews) |
| Bundle | `bundle/whonix-firewall-pr23.bundle`, sha256 `33f169eaaf0b3835e0b10876dac070996705de7d46fdfd4e7f8a666ce0ab51fb` |
| Ref in the bundle | `refs/heads/fix/lockdown-one-transaction` = `39a826a401cfa6e96973e600029478b157df0fb6` (unsigned) |
| Parent | `919cbd6973baddadbe5de26a5b292d3c031c22db` (upstream `master`, tag 19.6-1) |
| Tree that the shape review judged | `1d3272632fc8c6efa5de4444a84ae520116e4954` (council round 3, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `enable-firewall: apply the lockdown in one transaction [bug:low]` (`title.txt`) |
| Diff against `master` | old head: `1 file changed, 20 insertions(+)`; this revision: `1 file changed, 4 insertions(+), 1 deletion(-)` |

## Steps

1. Read the PR again (body, comments, reviews, head). If anyone commented or reviewed after the snapshot, or the head
   is no longer `2b646a40`, stop and follow their word.
2. Check that upstream `master` is still `919cbd69`; if it moved, hold.
3. In a clone of `faycalbaklouti/whonix-firewall` with upstream `master`:

   ```
   git bundle verify whonix-firewall-pr23.bundle
   git fetch whonix-firewall-pr23.bundle refs/heads/fix/lockdown-one-transaction
   git checkout -B fix/lockdown-one-transaction FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 1d3272632fc8c6efa5de4444a84ae520116e4954
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'   # no Co-authored-by line
   ```

4. Sign without changing the commit (`git commit --amend --no-edit -S`, key C639016166787AC6, author date kept) and
   check the tree again.
5. Push once:

   ```
   git push --force-with-lease=fix/lockdown-one-transaction:2b646a40e9a0016deb399252d85bc564a7adf8c4 origin HEAD:fix/lockdown-one-transaction
   ```

6. Publish `proof-for-publish/Whonix__whonix-firewall__23-one-transaction/` and put the permalink of its README where
   `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/Whonix__whonix-firewall__23-one-transaction/README.md.
7. Set the title from `title.txt` and replace the body with `body.md`. No reply is owed: nobody has commented.

## Left to the judge or the user

Whonix's PR template has a "Legal agreements accepted" checkbox. The body leaves the template out, as the PR's current
body and the other Whonix lanes do, because ticking it is a statement by the account owner.

## Checks already done on this commit

- `style-check --kind commit-msg --repo Whonix/whonix-firewall`: 0 failures, 0 warnings (`style-commit-msg.txt`).
- `style-check --kind shape`: 0 failures, 0 warnings (`style-shape.txt`).
- Dry-run suite 95/0 and errexit test on master and on this commit, rulesets byte-identical; shellcheck clean;
  function-level arms; live run on Qubes OS 4.3.2 (proof folder).
