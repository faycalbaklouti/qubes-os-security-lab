# Push instructions: QubesOS/rust-vmm#1 (pr-revision, rebase only)

- Repository: QubesOS/rust-vmm, PR #1 (draft, open). Keep it a draft.
- Branch: `fix/vm-memory-lazy-xen-grant-safety` (fork faycalbaklouti/rust-vmm), base `os-handle`, now at `bdef498cbcc4c80483c257a656a940f7fe58ad7c` (Val Packett's re-pushed "vm-memory: [XXX] Add get_release_eventfd for Xen DmaBuf", 19 Dec 03:45 UTC).
- PR head seen before this revision: `58da88d8447234a34673b6c0f47a0a8b2623b6d4`. Re-read it and the os-handle head before pushing. If either moved, stop.
- Bundle: `rust-vmm-PR-1-rebase.bundle` (sha256 f321d6840ab17a1875f27d293055f68cbf4b6bce7c66f979933050fe5aa80058), ref `refs/heads/fix/vm-memory-lazy-xen-grant-safety` = `38889e52b38074e77a231a5f54fd12dff679c812`, tree `39d6c238565bd47029e57145c600ebc5c8ff3639`. It needs `bdef498cbc` (os-handle) as a prerequisite.
- 7 commits, the same 7 as before minus our copy of Val's commit f811a5d0: same messages, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and author dates; committer faycalbaklouti, unsigned, no trailers. Each commit's tree equals the tree of the matching old commit. Sign each one, check that the head tree is still 39d6c238, and force-push once.
- Body and title: unchanged. `body.md` is the live body byte for byte (snapshot 2026-12-19T03:56:04Z, sha256 5ba73c902c955783971da1c736693524aaa02cd67410c887cb176ce0bfb7d295); nothing needs to be set.
- No reply: nobody asked for this change (0 reviews, 0 comments).
