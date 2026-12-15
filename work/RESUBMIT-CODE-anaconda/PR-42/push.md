# Push instructions for the judge: QubesOS/qubes-anaconda#42, revision of 14 Dec 2026

Security grounds, the same as the PR's. Attacker: a compromised UpdateVM, the qube that downloads dom0 updates (sys-firewall by default), which the Qubes threat model treats as untrusted. It controls which package files it hands to dom0 during an update and can't sign anything. Boundary: from the UpdateVM into the package set of dom0. The signature check that dom0 runs on received packages trusts every key in its RPM database, and a fresh R4.3 install has two keys there that no dom0 update repository uses, the devel host key and the community templates key. Precondition: a fresh install from the R4.3.2 ISO, which is every such install, and a compromised UpdateVM when dom0 updates; the attacker can only pick among packages that already carry such a signature. Shown on 14 Dec: installs from the released ISO and from a `main` build end with five keys and the two commands of `qubes-receive-updates` accept a devel-signed package; an install with this change ends with three keys and the first of those commands refuses it. Shown on 12 Dec on a live dom0: `qubes-dom0-update --downloadonly` accepted a devel build sent by the UpdateVM with five keys and refused it with three. Maintainers' view: QubesOS/qubes-issues#11404 has the `security` label.

## What is pushed

One commit that replaces the PR's only commit, `a068a9af146b22dd6815ceebff8e99fdad32eab4`.

| | |
|---|---|
| Bundle | `PR-42/qubes-anaconda-42-rev.bundle`, ref `refs/heads/fix/50-qubes-ks-import-keys`, sha256 `60610f0944356b1038cfe26156062065e5734e2fabc86e59c21e78a28460d507` |
| Commit (unsigned) | `f779c62d15d153ba98283b482c27aa765aae0755` |
| Tree, as reviewed in the shape rounds | `28bbc58b49364b4fd348c574f41aa2049194369d` |
| Parent | `388f85b243a922c3f3efd08f9a3c0d64f351eedd` (`main` at 19:12 UTC on 14 Dec 2026 and at 11:33 UTC on 15 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 3 files, 3 insertions, 8 deletions (the PR head has 1 file, 8 insertions, 1 deletion) |
| Same commit as a patch | `PR-42/patch/0001-Import-only-the-RPM-keys-that-dom0-update-repositori.patch`, byte for byte the file the last shape round read (sha256 `abecc7e2aa4d0c861cf19fd30a73f829fa0a6266933ff6cb1e780106783583b7`) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-anaconda |

The fork branch is `faycalbaklouti/qubes-anaconda`, `fix/50-qubes-ks-import-keys`. The branch name still names the post-script that the revision deletes. It is only the fork's branch name and stays.

## Steps

1. Re-read the PR. Expected: open, head still `a068a9af`, no review, no review comment, no comment, `main` still at `388f85b`. That was the state at 19:12 UTC on 14 Dec and again at 11:33 UTC on 15 Dec. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/50-qubes-ks-import-keys` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-42/commit-message.as-committed.txt` (that is `PR-42/commit-message.txt` plus the final newline `git log` prints) and has no `Co-authored-by` line.
4. `git push --force-with-lease=fix/50-qubes-ks-import-keys:a068a9af146b22dd6815ceebff8e99fdad32eab4 <fork> HEAD:fix/50-qubes-ks-import-keys`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-anaconda__42/` as `proofs/QubesOS__qubes-anaconda__42/`. Its README links the 12 December record as `../QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md`, which is already in the tracker, so the folder has to sit beside it. `style-check --kind issue` on its README gave 0 failures and 1 warning (`PR-42/style-proof-readme.txt`): the model line is one long sentence, which is its required form. The kickstart in the folder holds a passphrase and a password of the test VM; both are throwaway values and may trip the secret scan. The same password also shows in one failed text-console login of the first-boot run (`first-boot/journal.txt`, `first-boot/boot/serial.log`). The folder now also has `first-boot/` (an install with the change, its first boot and initial setup with every default) and a sixth fold in `traces.md`; with every fold in, the body has about 6 KB left under GitHub's 65,536-character limit. Put the permalink where FACTS.md says `proof/`.
6. Set the title to the commit subject plus the tag: `Import only the RPM keys that dom0 update repositories use [sec:<priority>]`. Replace the body with the text the prose step writes from `PR-42/FACTS.md`, with the folds from the proof folder's `traces.md`. One edit. The body now on GitHub describes the post-script loop, which no longer exists.
7. No comment on the PR: nobody asked anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return the item to this lane; don't resolve a conflict in a judge session.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- QubesOS/qubes-core-admin-linux#254 was merged or reviewed in the meantime: push anyway. That PR changes which keys `qubes-dom0-update` checks; this one decides which keys the RPM database of a new install holds. The priority in the title is then the judge's to lower.
- The revision of QubesOS/qubes-anaconda#43 also edits `anaconda.spec.in`, in other lines. `git merge-tree` of the two revisions is clean, so either can go first.
- `release4.3`: no PR unless a maintainer asks for one. The commit cherry-picks there unchanged.

## Notes for the texts

- The commit ends with the bare reference `QubesOS/qubes-issues#11404`. The PR text should not say `Fixes`: the issue names two fixes, this PR and QubesOS/qubes-qubes-release#38, and existing installs keep the two keys until the second one.
- One sentence should place this PR next to QubesOS/qubes-core-admin-linux#254 (`Related to`), so that marmarek does not read it as a competing fix.
- The priority is the judge's. With #254 in view, what this PR adds alone is small, which speaks for the lower end; the kind stays `sec` with the maintainers' label.

## Records

- Decision and plan: `PR-42/DECISION.md`, `PR-42/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-anaconda-pr42/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-anaconda-pr42/` on the lab host. Round 1 (plan) blocking and answered. Round 2 (patch) two blocking points and round 3 (patch) four, all answered. Round 3's were the missing end-to-end runs, named by all three critics and then done, and one inaccurate sentence. Round 4 (patch) clean. Round 5 (shape, tree `28bbc58b`) clean with three `ship` verdicts; two critics asked for a shorter commit message, which I took. Round 6 (shape, same tree, the shortened message) clean with three `ship` verdicts, from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Every round has its `RESPONSES.md`; round 6 has `TREE.txt` and `shape-check.txt`. The tree and the commit were not edited after round 6. On 15 Dec I checked the bundle again (tree `28bbc58b`, identity, message, no trailer) and ran `style-check --kind shape` on it: 0 failures, 0 warnings.
- Checker output on the final branch and message: `PR-42/style-shape.txt` and `PR-42/style-commit-msg.txt`, each 0 failures and 0 warnings.
- Tests and installs: the proof folder and `PR-42/TESTS-SO-FAR.md`. The first boot is in `first-boot/` of the proof folder and at the end of section 6 of `PR-42/FACTS.md`.
- Who wrote what: `SUMMARY.md` and section 10 of `PR-42/FACTS.md`. The PR's current commit is by Gemini 4 Carbon and Claude Opus 5.5 (attribution record); the revision keeps none of its lines. This file is by Claude Fable 5.2 (14 Dec); its 15 Dec changes are by Claude Opus 5.5.
