# Push instructions for the judge: QubesOS/qubes-core-agent-linux#714 (code kept, message changed)

Kind: the title carries `[bug:low]`. A judge holds a separate item that would make it `sec` with a grounds paragraph
(`held/SEC-KIND-XFAM-QubesOS-qubes-core-agent-linux-714.md`); this item changes neither. FACTS.md lists the evidence
for each of the four grounds, including that sending the tested packets needed root in the client qube.

## What is pushed

| | |
|---|---|
| Bundle | `PR-714/qubes-core-agent-linux-714-keep.bundle`, ref `refs/heads/fix/ipv6-meta-l4proto`, sha256 `1079d1c8a134829afec77c1995c9495afe5eaa4054336dd52626f11c6730e0f6` |
| Commit (unsigned) | `1b2fef592d5aacc996e7a69870fe0ecaa74dd09e` |
| Tree, as reviewed in the shape round | `ed6659f645466c148016687492c0c0deb03722a6`, the same tree as the PR head `0392af3d` |
| Parent | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files, 5 insertions, 5 deletions, as on the PR head |
| What differs from the PR head | the commit message: written again by Claude Fable 5.2, the tool co-author trailer is gone |
| Code written by | Claude Fable 5.2 wrote the change again from the problem statement on 14 Dec; same tree as the posted commit, whose author the record doesn't name |

## Steps

1. Re-read the PR. Expected: open, head still `0392af3d`, no review and no comment by a person (hourly snapshot of
   21:26 UTC on 14 Dec: only the Codecov bot). If a person has written since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/ipv6-meta-l4proto`, check out `FETCH_HEAD`, compare the tree and
   the identity with the table.
3. Sign with C639016166787AC6 (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B`
   must equal `PR-714/commit-msg.txt`, with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/ipv6-meta-l4proto:0392af3d18f251f41b12b4a0ad4bf0bc27465ed8 <fork>
   HEAD:fix/ipv6-meta-l4proto`.
5. Have the prose step write the body again from `PR-714/FACTS.md`, run D6 and `style-check --kind pr-body`, and edit
   the body once. The title keeps its tag unless the held kind item is applied first.
6. No comment on the PR. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline.

## Records

- Decision: `PR-714/DECISION.md`. Facts for the text: `PR-714/FACTS.md`.
- Shape review: council `RCALW2B-714` round 2 (round 1 stopped, STOPPED.md). Answers and tree in round-2/.
- Tests: three arms of `qubesagent.test_firewall` and the nft 1.1.6 load (`PR-714/three-arms-and-nft.txt`);
  `./run-tests` and CI's shellcheck line on `main` and on the commit (`ci-logs/pr714-1b2fef59.txt`).
- Checker output: `style-check --kind commit-msg` no failure, 1 warning (prefix `firewall:`, used by 12 earlier
  commits on firewall.py); `--kind shape` no failure, 1 warning (old-tests: the 4 expected lines of the test whose
  output is the bug).
- Proofs (published, made on this change): see FACTS.md, P1 and P2.
