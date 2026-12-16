# push.md: QubesOS/qubes-doc#1787 (pr-keep)

Lane RESUBMIT-V3-doc, 16 Dec 2026, written by Claude Opus 5.5. Nothing to push: the code and the commit stay exactly as they are on the PR. Only the description changes.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-doc/pull/1787 |
| head branch | `doc-connecttcp-port` (fork `faycalbaklouti/qubes-doc`) |
| base | `main`, `43dfee9c459220c6460312505deecd9e7cc1e681` (unchanged since 9 Dec) |
| head commit | `d7a88f06d8549fb1d0694e9b298017bcdbd75a06`, one commit, signed with C639016166787AC6, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer |
| tree | `a21020259af9b1281331ed85d577d952d69df073`, the tree of the clean shape round `COUNCIL/RESUBMIT-V3-doc-PR-1787-shape/round-1` (`TREE.txt`) and of the 14 Dec end-to-end runs |
| diff against `main` | `1 file changed, 2 insertions(+), 2 deletions(-)` |
| Read the Docs check on the head | success, "Read the Docs build succeeded!" (15 Dec 12:14Z) |

Don't amend, rebase, re-sign or force-push `d7a88f06`.

## Steps

1. Check that nothing moved: `git ls-remote https://github.com/QubesOS/qubes-doc refs/pull/1787/head` still gives `d7a88f06d8549fb1d0694e9b298017bcdbd75a06`, and the PR has no comment, review or label by anyone else (none in the snapshot of 16 Dec 03:03Z). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/` over `proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/`. Only `README.md` differs from the folder published at `71b4844d`: its header names the signed commit on the PR next to the tested one (same tree and message), and its old `Models used:` line gives way to the one-sentence disclosure. Then put the permalink of that `README.md` where `PR-1787/body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2530edd2810898cd30a7c179ca32d3a36972600d/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md`. The log links in the folds point at `71b4844d`; the logs are unchanged, and the pipeline points them at the new commit.
3. Body: `PR-1787/body.md`, one in-place edit. Title: unchanged, `Limit qubes.ConnectTCP examples to one port [sec:low]`.
4. No comment on the PR: nobody asked for anything.

## Records

Decision `PR-1787/DECISION.md`, plan `PR-1787/PLAN.md`, facts `PR-1787/FACTS.md`, lane notes `NOTES.md`, summary `SUMMARY.md`. Councils: `COUNCIL/RESUBMIT-V3-doc-PR-1787` (plan), `COUNCIL/RESUBMIT-V3-doc-PR-1787-shape` (shape), `COUNCIL/RESUBMIT-V3-doc-PR-1787-body` (prose). Code rounds of 14 Dec: `COUNCIL/RESUBMIT-doc-1787` rounds 1 to 3.
