# Push instructions for the judge: QubesOS/qubes-anaconda#43, revision of 14 Dec 2026

Security grounds, the same as the PR's. Attacker: a qube that can write to a USB drive, for example a compromised sys-usb or an app qube the drive was attached to. It controls the drive's contents: the volume label, a kickstart and a driver-update package. Boundary: from that qube into the Qubes OS installer, where the kickstart's scripts and the package's files run as root before dom0 is installed. Precondition: the drive is connected when someone boots the installer with a default boot entry; nothing has to be typed. Shown on 14 Dec: the released R4.3.2 installer, booted in a KVM VM with the default entry's arguments and a drive labeled `OEMDRV`, ran a script from the drive's kickstart and a file from its unsigned driver-update RPM as uid 0. With this change it ran neither. Maintainers' view: the issue has the `security` label, and marmarek wrote "Ok, we can disable OEMDRV as an extra hardening".

## What is pushed

One commit that replaces the PR's only commit, `f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b`.

| | |
|---|---|
| Bundle | `PR-43/qubes-anaconda-43-rev.bundle`, ref `refs/heads/fix/no-auto-oemdrv`, sha256 `f6e2f4dea1cb90416ff1d69974800debb2bf111c6b6ff90be8c4f009da50b0a0` |
| Commit (unsigned) | `6f2df2239040e6250bb6576ba08f758e73c4dbf4` |
| Tree, as reviewed in both shape rounds | `0b28108a4026929e8a37962504ad5c2707c42f8b` |
| Parent | `388f85b243a922c3f3efd08f9a3c0d64f351eedd` (`main` at 19:12 UTC on 14 Dec 2026 and at 11:33 UTC on 15 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files, 78 insertions (the PR head has 71; the 7 extra lines are description lines inside the patch file) |
| Same commit as a patch | `PR-43/patch/0001-Do-not-auto-load-kickstart-or-driver-updates-from-OE.patch`, byte for byte the file both shape rounds read (sha256 `403df4cc6dc6befb5faa51f68ce48055d931e3c97a33ba64bdf0f67784c95bb3`) |
| Written by | Claude Fable 5.2, lane RESUBMIT-CODE-anaconda |

The fork branch is `faycalbaklouti/qubes-anaconda`, `fix/no-auto-oemdrv`.

## Steps

1. Re-read the PR. Expected: open, head still `f5dbb1bf`, no review, no review comment, no comment, `main` still at `388f85b`. That was the state at 19:12 UTC on 14 Dec and again at 11:33 UTC on 15 Dec. If somebody has written since, stop: what they asked for comes first, and it goes to this lane.
2. In a clone of the fork: `git fetch <bundle> fix/no-auto-oemdrv` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S`). Check the tree hash again; it must not change. Check that `git log -1 --format=%B` still equals `PR-43/commit-message.as-committed.txt` (that is `PR-43/commit-message.txt` plus the final newline `git log` prints) and has no `Co-authored-by` line. The patch file inside the tree has its own `From:` line with the same identity; leave it.
4. `git push --force-with-lease=fix/no-auto-oemdrv:f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b <fork> HEAD:fix/no-auto-oemdrv`. It is a force-push because the PR has one commit and no review. Don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-anaconda__43/` as `proofs/QubesOS__qubes-anaconda__43/`. `style-check --kind issue` on its README gave 0 failures and 1 warning (`PR-43/style-proof-readme.txt`): the model line is one long sentence, which is its required form. Put the permalink where FACTS.md says `proof/`.
6. Set the title to the commit subject plus the tag: `Do not auto-load kickstart or driver updates from OEMDRV [sec:<priority>]`. Replace the body with the text the prose step writes from `PR-43/FACTS.md`, with the folds from the proof folder's `traces.md`. One edit.
7. No comment on the PR: nobody asked anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If another patch took the number 0048, return the item to this lane; don't renumber in a judge session.
- A review or a comment by a person has arrived: don't push. Queue their request for this lane.
- The revision of QubesOS/qubes-anaconda#42 also edits `anaconda.spec.in`, in other lines. `git merge-tree` of the two revisions is clean, so either can go first.
- `release4.3`: no PR unless a maintainer asks for one. The patch file applies there; the `Patch0048:` line needs that branch's numbering, which ends at `Patch0045`.

## Notes for the texts

- Our issue text on QubesOS/qubes-issues#11406 says the `QUBES_OEM` entry is not affected. The boots show that the driver-update half runs there too. Correct that sentence when the issue is next edited; don't post a comment for it.
- The PR body now on GitHub says the hook scripts came from a built RPM. On 12 Dec they came from the patched source tree. The new text describes the 14 Dec runs only, which used built RPMs.
- The priority is the judge's. marmarek's "extra hardening" and the rare precondition speak for the lower end; the kind stays `sec`.

## Records

- Decision and plan: `PR-43/DECISION.md`, `PR-43/PLAN.md`.
- Council: `/srv/lanes/council/RESUBMIT-CODE-anaconda-pr43/` on aws2, the same files in `COUNCIL/RESUBMIT-CODE-anaconda-pr43/` on the lab host. Round 1 (plan) blocking and answered. Round 2 (patch) clean. Round 3 (patch) one blocking point, fixed in the patch description. Round 4 (patch) clean. Round 5 (shape, tree `0b28108a`) clean with two valid answers, Claude Opus 5.5 and Gemini 4 Carbon; two critics returned nothing. Round 6 (shape, same tree, same patch file) clean with three `ship` verdicts, from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Every round has its `RESPONSES.md`; rounds 5 and 6 have `TREE.txt` and `shape-check.txt`.
- Why round 6: our attribution record says Gemini 4 Carbon wrote the first version of the hunks. Claude Fable 5.2 wrote them again from the stock scripts on 14 Dec, with a byte-identical result (`PR-43/DECISION.md`). GPT 6.3 Astra is the reviewer from a family that wrote neither version.
- Checker output on the final branch and messages: `PR-43/style-shape.txt`, `PR-43/style-commit-msg.txt`, `PR-43/style-inner-commit-msg.txt`, each 0 failures and 0 warnings.
- Tests and boots: the proof folder and `PR-43/TESTS-SO-FAR.md`.
- Who wrote what: `SUMMARY.md` and section 10 of `PR-43/FACTS.md`.
