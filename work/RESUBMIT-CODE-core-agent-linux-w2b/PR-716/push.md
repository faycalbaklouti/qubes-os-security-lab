# Push instructions for the judge: QubesOS/qubes-core-agent-linux#716 (code kept, subject shortened)

Kind: `bug:mid`, no security claim. A person reported the problem (QubesOS/qubes-issues#10621). This is an existing
PR, not a new submission; whether its subject change goes out now is the judge's call under the stop on non-security
submissions of 14 Dec.

## What is pushed

| | |
|---|---|
| Bundle | `PR-716/qubes-core-agent-linux-716-keep.bundle`, ref `refs/heads/fix-filecopy-gui-tree-check-error`, sha256 `d6bcf15138178fc9098ab371890e269b7f4804c4d045341ddcb73d0386979171` |
| Commit (unsigned) | `8ea20ab1456df3fac9d2909b584e6578800e08da` |
| Tree, as reviewed in the shape rounds | `236b1bcf232bdbbb849a5679cb37c14f76980d71`, the same tree as the PR head `ea469216` |
| Parent | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 18 insertions, 3 deletions, as on the PR head |
| What differs from the PR head | the commit subject only: "qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors" (53 characters). The old subject had 65, above this repository's 63, and fails `style-check --kind commit-msg` |
| Code written by | Claude Opus 5.5 (12 Dec); kept by Claude Fable 5.2 as code author (14 Dec) |

## Steps

1. Re-read the PR. Expected: open, head still `ea469216`, no review and no comment by anyone (hourly snapshot of
   21:26 UTC on 14 Dec). If a person has written since, stop and return the item to this lane.
2. In a clone of the fork: `git fetch <bundle> fix-filecopy-gui-tree-check-error`, check out `FETCH_HEAD`, compare
   the tree and the identity with the table.
3. Sign with C639016166787AC6 (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B`
   must equal `PR-716/commit-msg.txt`.
4. `git push --force-with-lease=fix-filecopy-gui-tree-check-error:ea469216c801f6e09eb4b1b249322a07e0f8062e <fork>
   HEAD:fix-filecopy-gui-tree-check-error`.
5. Title: `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors [bug:mid]` (the new subject plus the tag).
6. Have the prose step write the body again from `PR-716/FACTS.md`, run D6 and `style-check --kind pr-body`, and edit
   the body once.
7. No comment on the PR. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline.

## If something has changed

- `main` has moved and the PR still merges: push without a rebase. If the commit no longer applies, return the item.
- A review or a comment by a person has arrived: don't push; queue their request for this lane.

## Records

- Decision: `PR-716/DECISION.md`. Facts for the text: `PR-716/FACTS.md`.
- Shape review: council `RCALW2B-716` on tree `236b1bcf`. Round 1: one blocking point (inline `error_dialog()`),
  rejected with the file's history. Round 2: clean; GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 said ship.
  Answers in `COUNCIL/RCALW2B-716/round-1/RESPONSES.md` and `round-2/RESPONSES.md`, tree in `TREE.txt`.
- Limit found in the shape round and kept: a line that something other than the checker writes to its stderr during a
  successful check ends the copy (stub tools in a container only, `PR-716/stub-stray-stderr.txt`). In FACTS.md, fact 14.
- Checker output: `style-check --kind commit-msg` no failure, 1 warning (the prefix, used by 15 earlier commits on
  this file); `--kind shape` no failure, no warning (it counts 0 lines for a `.gnome` file; the real figure is 18/3).
- Tests: `./run-tests` and CI's shellcheck line pass on `main` and on the commit (`ci-logs/pr716-8ea20ab1.txt`).
- Proof (published, covers this tree):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md
