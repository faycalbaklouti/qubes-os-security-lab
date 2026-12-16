# Push for QubesOS/qubes-core-qrexec#256

- Kind: pr-revision. Force-push the branch `fix/qrexec-daemon-policy-pending` of faycalbaklouti/qubes-core-qrexec from `0bc12b625f909973464b3412b64ad5d166fede69` (pr_head_seen) to the four commits in PR-256.bundle, after signing each commit.
- Base: `main` at `af105736920a` (the commits sit directly on it).
- Head before signing: `a4bc35d605f0a677bef0163e7b30d34852b0d914`; tree `561e65a3fab7a62049d6cac4690373265d8ca408` (shape round 3, verdict ship). Signing changes the commit hashes, not the tree.
- Commits, in order:
  1. daemon: refuse a call whose policy handler was killed (Fixes QubesOS/qubes-issues#11399)
  2. tests: check refusal after the policy handler is killed
  3. daemon: log the ident of an unexpected service connection (Fixes QubesOS/qubes-issues#11331)
  4. tests: check the ident logged for an unexpected connection
- Author and committer of each: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no trailers.
- Title: change to the line in title.txt (`daemon: free slots for killed policy handlers and log unmatched idents [bug:low]`; the old title named the array and a bounds change this branch no longer has). Body: replace with body.md, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-qrexec__256/README.md set to the permalink of proofs/QubesOS__qubes-core-qrexec__256/README.md after publication.
- No maintainer asked for this change, so no reply.
- Note: the tracker already has a folder proofs/QubesOS__qubes-core-qrexec__256 from 12 Dec (old head). The new folder replaces its README and adds build/, e2e/ and unit-tests/; the old files keep their permalinks in earlier commits (the new README links one of them).
