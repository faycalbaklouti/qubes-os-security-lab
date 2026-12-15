# robur-coop/qubes-miragevpn#25 (use reassembled packet in ingest_public) — maintainer-view pre-review

Base read: `main@10287804`, `unikernel.ml` (342 lines). PR head `f9fcab55` (fix + hash update). No review or
comment yet.

## Verdict: keep as is

## Reasoning

- Right layer, smallest possible fix: one binding (`_packet` -> `packet`) and one `Option.bind`.
- It is not new code. It makes the public-side path identical to the private-side path already in the same file
  (`unikernel.ml:132-133`):
  `let fragments, packet = Fragments.process !ic_fragments now hdr payload in`
  `let packet = Option.bind packet (fun (hdr, payload) -> Nat.of_ipv4 hdr payload) in`
  A maintainer reading the diff sees the two paths now match. That is the best argument for the PR and could be
  stated in one sentence if a reviewer asks.
- No more general fix exists here: there is no shared ingest helper to put it in, and extracting one for two
  three-line call sites would be the refactoring palainp explicitly said he does not want.
- Hash update is required by the repo's CI convention.

## Questions for the maintainer

None needed. If asked: the fix mirrors `ingest_private` (line 132-133) on purpose.
