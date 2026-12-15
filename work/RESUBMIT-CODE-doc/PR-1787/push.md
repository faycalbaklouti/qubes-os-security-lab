# Push instructions for the judge: QubesOS/qubes-doc#1787, revision of 14 Dec 2026

Security grounds, unchanged from the PR: a compromised client qube (the page calls it `untrusted`), which controls only its own qrexec calls, reaches every service that listens on 127.0.0.1 in the target qube through a dom0 policy rule meant to open one port. Precondition: the user followed the firewall page's recipe and the target qube runs a second local service. Shown on Qubes OS 4.3.2: port 8443, named in no rule, answered with the page's `*` rule and was refused with `+444`.

## What is pushed

One commit that replaces the PR's only commit `fb42d7b38ba70d4f84b9d0c5f9e79048d8737ec6`.

| | |
|---|---|
| Bundle | `PR-1787/qubes-doc-1787.bundle`, ref `refs/heads/doc-connecttcp-port` |
| Commit (unsigned) | `a7918c812f266cea01c90695e00db3c5a89345bb` |
| Tree, as reviewed in the shape round | `a21020259af9b1281331ed85d577d952d69df073` |
| Parent | `43dfee9c459220c6460312505deecd9e7cc1e681` (qubes-doc main on 14 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against main | 1 file, 2 insertions, 2 deletions (the PR head has 4 and 2) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-doc |

## Steps

1. Re-read the PR: state open, head still `fb42d7b3`, no review, review comment or comment by anyone but us. At 17:16 UTC on 14 Dec there was none. If somebody has written since, stop: the 24-hour rule then counts from their text, and what they asked for comes first.
2. In a clone of the fork: `git fetch <bundle> doc-connecttcp-port` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`), then check the tree hash again: it must not change.
4. `git push --force-with-lease=doc-connecttcp-port:fb42d7b38ba70d4f84b9d0c5f9e79048d8737ec6 <fork> HEAD:doc-connecttcp-port`. Force-push because the PR has a single commit and no review; no second commit.
5. Publish `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/` and put its permalink where FACTS.md says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md`.
6. Replace the PR body with the text the prose step writes from `PR-1787/FACTS.md`, and set the title to the commit subject plus ` [sec:low]` unless the prose step decides otherwise. One edit.
7. No comment on the PR: nobody asked anything.
8. Check that the Read the Docs status on the new head passes.

## If something has changed

- main has moved and the PR still merges: push as above, no rebase.
- QubesOS/qubes-doc#1780 (theme change by maiska, open) re-indents this page. If it was merged first and the commit no longer applies, return the item to this lane; don't resolve the conflict in a judge session.

## Records

- Decision and plan: `PR-1787/DECISION.md`, `PR-1787/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-doc-1787/` on aws2, copy in `COUNCIL/RESUBMIT-doc-1787/` on the lab host; the rounds and their results are listed in the lane's SUMMARY.md.
- Tests: `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/`.
