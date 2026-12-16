# Push instructions: QubesOS/qubes-core-agent-linux#714 (pr-revision: new commit message, same tree)

| | |
|---|---|
| Bundle | `PR-714/qubes-core-agent-linux-714.bundle`, ref `refs/heads/fix/ipv6-meta-l4proto`, sha256 `c1194ccdccc7f1375f5c418943ab711e7d0a4c559af0d055e14f5a7150fe1df8`, requires `573c5c05` (main) |
| Commit (unsigned) | `e63e968e` firewall: match IPv6 protocol with meta l4proto |
| Tree, as shape-reviewed (round 2) | `ed6659f645466c148016687492c0c0deb03722a6`, the tree of the PR head |
| Replaces PR head | `0392af3d18f251f41b12b4a0ad4bf0bc27465ed8` |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no trailers |
| Diff against main | 2 files, +5 -5, before and after |
| Title | `PR-714/title.txt`: `firewall: match IPv6 protocol with meta l4proto [sec:low]` (was `[bug:low]`) |
| Body | `PR-714/body.md` (the cut text of prose round 3), security grounds first |

## Steps

1. Re-read the PR: expected open, head `0392af3d`, no review or comment by a person (snapshot 04:07 UTC 16 Dec: only
   Codecov). If a person wrote since, stop and return the item to this lane.
2. Fetch the bundle ref, check the tree and identity against the table.
3. Sign (`git commit --amend --no-edit -S`); the tree must stay `ed6659f6`.
4. `git push --force-with-lease=fix/ipv6-meta-l4proto:0392af3d18f251f41b12b4a0ad4bf0bc27465ed8 <fork> HEAD:fix/ipv6-meta-l4proto`
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3/`, replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4872a54013cf1b2509de51922a2f3137e8c1f1fa/proofs/QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3/README.md in the body
   with its permalink, then edit title and body in one PATCH. No comment on the PR.
6. Don't apply `SEC-KIND-XFAM-QubesOS-qubes-core-agent-linux-714` (retitle plus paragraph) as well: this item
   carries the `[sec:low]` title and a body that already opens with the grounds.
