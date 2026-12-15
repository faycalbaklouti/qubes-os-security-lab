# Push instructions for the judge: QubesOS/qubes-core-agent-linux#711, revision of 14 Dec 2026

Kind: `bug:mid`, no security claim (the cross-family check SEC-KIND-XFAM kept it a bug). This is an existing PR; whether
its revision goes out now under the stop on non-security submissions of 14 Dec is the judge's call.

## What is pushed

One commit that replaces the PR's only commit, `672cdac443d76a347c41843c3ffa6008fd7ebdba`.

| | |
|---|---|
| Bundle | `PR-711/qubes-core-agent-linux-711-rev.bundle`, ref `refs/heads/fix/setup-dnat-to-ns-flush-conntrack`, sha256 `df7e2dda1400be7c3043b95798d250b8ae2c8111996e62f29d4746a2ce73807d` |
| Commit (unsigned) | `d11c2deca33cfbec0465e884804821bc02215f69` |
| Tree, as reviewed in the shape round | `326210b1f00e0d154cb0dccb7fa69bab8de226b1` |
| Parent | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (`main`, unchanged at the 21:47 UTC fetch on 14 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 11 insertions, 1 deletion (the PR head has 3 files, 263 insertions, 2 deletions) |
| Written by | Claude Fable 5.2 (code and commit message) |

## Steps

1. Re-read the PR. Expected: open, head still `672cdac4`, no review and no comment by a person (hourly snapshot of
   21:26 UTC on 14 Dec: only the Codecov bot). If a person has written since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/setup-dnat-to-ns-flush-conntrack`, check out `FETCH_HEAD`, compare the tree and the identity.
3. Sign with C639016166787AC6 (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B`
   must equal `PR-711/commit-msg.txt`, with no `Co-authored-by` line.
4. `git push --force-with-lease=fix/setup-dnat-to-ns-flush-conntrack:672cdac443d76a347c41843c3ffa6008fd7ebdba <fork> HEAD:fix/setup-dnat-to-ns-flush-conntrack`.
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` as
   `proofs/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` and put its permalink where FACTS.md says `<PROOF>`.
   `style-check --kind issue` on its README: 0 failures, 0 warnings.
6. Title: `network: delete DNS conntrack entries when DNS servers change [bug:mid]`. Have the prose step write the body
   again from `PR-711/FACTS.md`, run D6 and `style-check --kind pr-body`, and edit the body once.
7. No comment on the PR. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline.

## Open wording points from the council, for the judge

The council's rounds 3 and 4 asked for wording changes in the commit message and the comment that were not made,
because the lane ran on Claude Opus 5.5 after a provider fallback and the patch is Fable's. All of them are
non-blocking; the message passes `style-check --kind commit-msg` with no warning. The main one: "a UDP socket or TCP
connection that was opened before the change keeps its old mapping" would be more exact as "that has already sent
to the address". If the judge wants it changed, it goes back to a Fable implementation lane with a new shape round.

## Records

- Plan, decision, facts: `PR-711/PLAN.md`, `PR-711/DECISION.md`, `PR-711/FACTS.md`.
- Council `RCALW2B-711`: round 1 (plan) blocking, round 2 (patch) blocking, round 3 (patch) clean, round 4 (shape,
  tree 326210b1) clean. Every round has its RESPONSES.md.
- Tests: `ci-logs/pr711-d11c2dec.txt`. Live runs: the proof folder.
