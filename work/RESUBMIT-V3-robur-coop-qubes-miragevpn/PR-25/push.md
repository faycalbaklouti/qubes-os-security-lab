# Push plan for robur-coop/qubes-miragevpn#25 (kind pr-revision)

- Branch: fix/use-reassembled-ipv4-packet (head repo faycalbaklouti/qubes-miragevpn), base main (upstream 102878042f24c46479b418c4f2f0127b1fe9524d).
- PR head seen: f9fcab55ba44ec763a3b70de390ea266c4ad5835 (two commits). Hold if the live head differs.
- New branch: one commit 602c9b122cf131b455eef43e7ace1ddbff0e49d7 on top of main, tree 24db84bbb48fc349623af4167d55e1b7b50f6aa4 (same tree as f9fcab55; the shape round reviewed this tree).
- Bundle: qubes-miragevpn-PR-25.bundle (prerequisite 102878042f). Unsigned; the judge signs, which changes the commit hash but not the tree. Push only if `git rev-parse HEAD^{tree}` is 24db84bb... after signing.
- Force-push: `git push --force-with-lease=fix/use-reassembled-ipv4-packet:f9fcab55ba44ec763a3b70de390ea266c4ad5835 <fork> fix/use-reassembled-ipv4-packet`.
- Then: title from title.txt, body from body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/robur-coop__qubes-miragevpn__25-rework/README.md replaced by the proof addendum's permalink). No reply: no maintainer asked for the change.
