# Push instructions for the judge: QubesOS/qubes-anaconda#42

Lane RESUBMIT-V3-anaconda, 16 Dec 2026, written by Claude Opus 5.5. It replaces the held item `RESUBMIT-CODE-anaconda-42`, whose code it reuses unchanged.

Security grounds, as in the PR text. Attacker: a compromised UpdateVM, the qube that downloads dom0 updates (sys-firewall by default), which the Qubes threat model treats as untrusted. It controls which package files it hands to dom0 and can't sign anything. Boundary: from the UpdateVM into the packages of dom0; in R4.3, dom0 checks a received update against every key in its RPM database, and a fresh R4.3 install has two keys there that no dom0 update repository uses (the devel host key and the community templates key). On `main`, QubesOS/qubes-core-admin-linux#254 (merged 15 Dec) already limits that check to the enabled repositories' keys, so there this PR is hardening; R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged. Precondition: dom0 installed from the R4.3.2 ISO, which is every fresh install, and a compromised UpdateVM when dom0 updates; the attacker can only offer packages that already carry such a signature. Shown: dom0 installed from the released ISO has five keys and `rpmcanon`, the first check of `qubes-receive-updates`, accepts a devel-signed package; dom0 installed with this change has three keys and the same check refuses it. Maintainers' label: `security` on QubesOS/qubes-issues#11404.

## What is pushed

One commit that replaces the PR's only commit, a068a9af146b22dd6815ceebff8e99fdad32eab4.

| | |
|---|---|
| Bundle | `PR-42/qubes-anaconda-42.bundle`, ref `refs/heads/fix/50-qubes-ks-import-keys` (sha256 in the queue item) |
| Commit (unsigned) | f779c62d15d153ba98283b482c27aa765aae0755 |
| Tree, as in the shape round | 28bbc58b49364b4fd348c574f41aa2049194369d |
| Parent | 388f85b243a922c3f3efd08f9a3c0d64f351eedd (`main` at 02:00 UTC on 16 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 3 files changed, 3 insertions(+), 8 deletions(-) (PR head: 1 file changed, 8 insertions(+), 1 deletion(-)) |
| Same commit as a patch | `PR-42/final.patch` (sha256 `abecc7e2aa4d0c861cf19fd30a73f829fa0a6266933ff6cb1e780106783583b7`), the file the shape round read |

## Steps

1. Re-read the PR, its comments and reviews, and QubesOS/qubes-issues#11404. Expected: open, head still a068a9af, no review, no review comment, no comment, `main` still 388f85b (state at 02:40 UTC on 16 Dec). If a person has written since, stop and return the item to this lane: their request comes first.
2. In a clone of the fork `faycalbaklouti/qubes-anaconda`: `git fetch <bundle> fix/50-qubes-ks-import-keys` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign: `git commit --amend --no-edit -S` with C639016166787AC6. The tree hash must stay the same, and `git log -1 --format=%B` must equal `PR-42/commit-message.as-committed.txt` (no trailer).
4. `git push --force-with-lease=fix/50-qubes-ks-import-keys:a068a9af146b22dd6815ceebff8e99fdad32eab4 <fork> HEAD:fix/50-qubes-ks-import-keys`. A force-push, because the PR has one commit and no review; don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-anaconda__42/` over `proofs/QubesOS__qubes-anaconda__42/`. Only `README.md` differs from the folder published at 8c83b9b5: its model line became a list with one model per step, including this lane's steps. Then put the permalink of that `README.md` where `PR-42/body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ef92f2643fc80b6a40c39779adf760aec46c7f70/proofs/QubesOS__qubes-anaconda__42/README.md`.
6. Title: `PR-42/title.txt`. Body: `PR-42/body.md`. One edit.
7. No comment on the PR: nobody asked for anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` moved and the commit still applies: push as above, without a rebase. If it no longer applies, return the item to this lane.
- QubesOS/qubes-core-admin-linux#254 was merged into `main` on 15 Dec at 18:51 UTC, before this lane's facts were written again; the description says what that leaves for this PR. The title keeps `[sec:mid]`, the tag of QubesOS/qubes-issues#11404 (maintainers' `security` label, `P: default`). If you lower the priority because of #254, change the issue's tag with it: the issue edit `RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404` also says `[sec:mid]`.
- The revision of QubesOS/qubes-anaconda#43 also edits `anaconda.spec.in`, in other lines. Either can go first.
- `release4.3`: no PR unless a maintainer asks. The commit cherry-picks there unchanged.

## Records

- Decision: `PR-42/DECISION.md`. Facts: `PR-42/FACTS.md`. Lane notes: `NOTES.md`. Summary: `SUMMARY.md`.
- Shape round on this tree: `COUNCIL/RESUBMIT-V3-anaconda-PR-42/round-1/` (GPT 6.3 Astra, ship, 0 blocking points; `RESPONSES.md`, `TREE.txt`, `shape-check.txt`).
- Plan and patch rounds of the same code (14 Dec): `COUNCIL/RESUBMIT-CODE-anaconda-pr42/` rounds 1 to 6.
- Description rounds: `COUNCIL/RESUBMIT-V3-anaconda-PR-42-body/`.
- Checker output: `PR-42/style-commit-msg.txt`, `PR-42/style-shape.txt`, `PR-42/style-body.txt`, `PR-42/style-proof-readme.txt`.
