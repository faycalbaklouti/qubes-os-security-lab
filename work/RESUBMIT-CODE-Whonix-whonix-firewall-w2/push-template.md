# push.md for Whonix/whonix-firewall#NUMBER (kind pr-revision)

What: replace the PR's single commit OLD_HEAD with one new commit (written by Claude Opus 5.5 in lane
RESUBMIT-CODE-Whonix-whonix-firewall-w2), then the prose step replaces the body from FACTS.md.

1. Re-read the live PR: still open, head still OLD_HEAD, no new comment or review since 2026-12-15 (snapshot of
   13:08 UTC showed 0 comments and 0 reviews). If anything changed, hold and re-plan.
2. Check that master is still 919cbd6973baddadbe5de26a5b292d3c031c22db. If it moved, hold: the revision is based on it.
3. `git fetch BUNDLE BRANCH:wfw2-rev` and check:
   - `git rev-parse wfw2-rev^{tree}` = TREE (the tree the shape round reviewed);
   - `git log -1 --format='%an <%ae>%n%cn <%ce>' wfw2-rev` = faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> twice;
   - `git log --format=%B -1 wfw2-rev` has no Co-authored-by line.
4. Sign without changing the tree: `git commit --amend --no-edit -S` (key C639016166787AC6) on wfw2-rev, then check the
   tree hash again.
5. Force-push once to the PR's head branch BRANCH in our fork (confirm the head repository with the live PR):
   `git push --force-with-lease=BRANCH:OLD_HEAD <fork> wfw2-rev:BRANCH`.
6. Body: the prose step writes the new body from FACTS.md (the current body is outdated and, for #22, was drafted by
   Gemini). Title unchanged.
7. No reply: no maintainer has commented.
