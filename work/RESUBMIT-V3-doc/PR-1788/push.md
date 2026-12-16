# push.md: QubesOS/qubes-doc#1788 (pr-keep)

Lane RESUBMIT-V3-doc, 16 Dec 2026, written by Claude Opus 5.5. Nothing to push: the code and the commit stay exactly as they are on the PR. Only the description changes.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-doc/pull/1788 |
| head branch | `doc-emergency-restore-verify` (fork `faycalbaklouti/qubes-doc`) |
| base | `main`, `43dfee9c459220c6460312505deecd9e7cc1e681` (unchanged since 9 Dec) |
| head commit | `714f8ec8387bfdac9841c13996f960ca8f1db35d`, one commit, signed with C639016166787AC6, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer |
| tree | `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`, the tree of the clean shape round `COUNCIL/RESUBMIT-V3-doc-PR-1788-shape/round-1` (`TREE.txt`) and of the 14 Dec restore runs |
| diff against `main` | `1 file changed, 6 insertions(+), 2 deletions(-)` |
| Read the Docs check on the head | success, "Read the Docs build succeeded!" (15 Dec 12:01Z) |

Don't amend, rebase, re-sign or force-push `714f8ec8`.

## Steps

1. Check that nothing moved: `git ls-remote https://github.com/QubesOS/qubes-doc refs/pull/1788/head` still gives `714f8ec8387bfdac9841c13996f960ca8f1db35d`, and the PR has no comment, review or label by anyone else (none in the snapshot of 16 Dec 03:03Z). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts/` over `proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/`. Only `README.md` differs from the folder published at `f54a159d`: its header names the signed commit on the PR next to the tested one (same tree and message), and its old `Models used:` line gives way to the one-sentence disclosure. Then put the permalink of that `README.md` where `PR-1788/body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a5fad040a82689ae30f7182e67a645d1bd5e55d4/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts/README.md`. The log links in the folds point at `f54a159d`; the logs are unchanged, and the pipeline points them at the new commit.
3. Body: `PR-1788/body.md`, one in-place edit. Title: unchanged, `Emergency restore v4: extract only verified parts [sec:low]`.
4. No comment on the PR: nobody asked for anything.

## Records

Decision `PR-1788/DECISION.md`, plan `PR-1788/PLAN.md`, facts `PR-1788/FACTS.md`, lane notes `NOTES.md`, summary `SUMMARY.md`. Councils: `COUNCIL/RESUBMIT-V3-doc-PR-1788` (plan), `COUNCIL/RESUBMIT-V3-doc-PR-1788-shape` (shape), `COUNCIL/RESUBMIT-V3-doc-PR-1788-body` (prose). Code rounds of 14 Dec: `COUNCIL/RESUBMIT-doc-1788` rounds 1 to 3.
