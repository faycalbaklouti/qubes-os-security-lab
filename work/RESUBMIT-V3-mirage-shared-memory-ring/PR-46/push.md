# Push plan: mirage/shared-memory-ring#46

Force-push branch fix/ring-rpc-prod-cons-bounds of faycalbaklouti/shared-memory-ring (the PR head, seen at 7b0bbbc2c1129284c507af2135be08cf0d712c35) to head 1b71ab7b5c75b8a32df13c3cc1db479e48325ed6, tree 3329fc1e2954d40ac96a0a704bcac8cbd65c24e5, base main 8278e6ea61c49438831ec1a18793eb9fc3d81c67. Three commits, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers:

1. 11f3774 test: fail lwt_test when a test case fails
2. cff6e18 Ring.Rpc: reject impossible producer indices from the peer
3. 1b71ab7 test: check that Ring.Rpc rejects invalid producer indices

Then replace the body with body.md (PROOF_URL -> the published permalink of proof-for-publish/mirage__shared-memory-ring__46-v3/README.md); title unchanged ("Ring.Rpc: bound prod - cons to nr_ents and avoid stuck loop [bug:mid]") would no longer match the commit subject, so set title.txt. No reply: no maintainer asked for this change.
