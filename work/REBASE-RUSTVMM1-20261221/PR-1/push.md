# Push instructions: QubesOS/rust-vmm#1 (pr-revision, rebase only)

- Repository: QubesOS/rust-vmm, PR #1 (draft, open). Keep it a draft.
- Branch: `fix/vm-memory-lazy-xen-grant-safety` (fork faycalbaklouti/rust-vmm), base `os-handle`, now at `119e328d1daf23263e9a90fd993a29e0aa7166f0` (Val Packett's force-push of 21 Dec 00:15 UTC, "vm-memory: [XXX] Add get_release_eventfd for Xen DmaBuf").
- PR head seen before this revision: `24561f8863cdd45d85bf84302314bad07f892ed3`. Re-read it and the os-handle head before pushing. If either moved, stop.
- Bundle: `rust-vmm-PR-1-rebase.bundle` (sha256 9cdc2620acff23cd11ab49643cae3a344f9238f22df07c3344d2b63cf6c6f3e9), ref `refs/heads/fix/vm-memory-lazy-xen-grant-safety` = `b5c16e53c2f0d72080571c1fc33d2c51beddf2b5`, tree `89aaaeca2d67d61d4faca5dd14f0fc25e06337c8`. It needs `119e328d1d` (os-handle) as a prerequisite.
- 7 commits, the same 7 as in 24561f88 without Val's old commit bdef498c. Messages, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, author dates and patch text are unchanged. The committer is faycalbaklouti, the commits are unsigned and carry no trailers. Sign each one, check that the head tree is still 89aaaeca, and force-push once.
- Body and title: unchanged. `body.md` is the live body byte for byte (snapshot 2026-12-21T00:18:10Z, sha256 5ba73c902c955783971da1c736693524aaa02cd67410c887cb176ce0bfb7d295), so there is nothing to set.
- No reply: nobody asked for this change (0 reviews, 0 comments).
