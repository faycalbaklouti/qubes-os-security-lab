# Push instructions for Whonix/whonix-firewall#22

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-Whonix-whonix-firewall, the code author of this revision).
For the judge. The lane has no credentials and pushed nothing.

## What goes out

Three commits replace the PR's single commit `ce33b36f`. The first relaxes the existing test, the second is the fix
with the three generated rulesets, and the third adds the order test. Reasons are in DECISION.md.

| | |
|---|---|
| PR | https://github.com/Whonix/whonix-firewall/pull/22 |
| Head branch | `fix/workstation-ipv6-nontcp-rule` in `faycalbaklouti/whonix-firewall` (the name stays; GitHub ties the PR to it) |
| Head on GitHub now | `ce33b36f30ed5fabb7cab658104e68d33573d8d4` (`git ls-remote` of `refs/pull/22/head`, 16 Dec 2026 ~08:05 UTC) |
| Bundle | `bundles/whonix-firewall-pr22-3type.bundle`, sha256 `7f86326295b1d7b299f148920e7021e2626c7cbb531c341df02d93d03ad9bb7b` |
| Ref in the bundle | `refs/heads/fix/workstation-ipv6-nontcp-rule-rv3` = `dbf0f906707fe71ace07a7fa6a7cec5f49a81bc7` (unsigned) |
| Parent | `919cbd6973baddadbe5de26a5b292d3c031c22db` (upstream `master`, tag 19.6-1, unchanged on 16 Dec) |
| Tree that the shape review judged | `935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f` (council round 4, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| New title | `workstation firewall: reject IPv6 non-TCP output too [bug:low]` (title.txt) |
| Diff against `master` | old head: `2 files changed, 7 insertions(+), 3 deletions(-)`; this revision: `5 files changed, 20 insertions(+), 6 deletions(-)` |

The revision grows because of the three generated rulesets (+2/-1 each, as the repository's rule commits do) and
the order test. The script itself goes from +5/-1 to +3/-1. No maintainer has commented on the PR.

## Steps

1. Read the PR and issue #21 again (body, comments, reviews, head). If anyone has commented or reviewed since
   16 Dec 08:05 UTC, or the head is no longer `ce33b36f`, stop and follow their word.
2. In a clone of `faycalbaklouti/whonix-firewall` that has upstream `master`:

   ```
   git bundle verify whonix-firewall-pr22-3type.bundle
   git fetch whonix-firewall-pr22-3type.bundle refs/heads/fix/workstation-ipv6-nontcp-rule-rv3
   git checkout -B fix/workstation-ipv6-nontcp-rule FETCH_HEAD
   git rev-parse HEAD^{tree}    # must print 935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f
   git log --format='%an <%ae> %cn <%ce>' master..HEAD   # three lines, all faycalbaklouti
   ```
3. Sign the three commits without changing the tree (`git rebase --exec 'git commit --amend --no-edit -S' master`),
   check `git rev-parse HEAD^{tree}` again, then
   `git push --force-with-lease=fix/workstation-ipv6-nontcp-rule:ce33b36f30ed5fabb7cab658104e68d33573d8d4 origin fix/workstation-ipv6-nontcp-rule`.
4. Set the title from title.txt and the body from body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/Whonix__whonix-firewall__22-rework/README.md replaced by the proof permalink).

The Whonix pull request template has a "Legal agreements accepted" checkbox. The body leaves it out, because ticking
it is a statement by the account owner. The user decides whether to add it.
