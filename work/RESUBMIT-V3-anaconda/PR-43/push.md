# Push instructions for the judge: QubesOS/qubes-anaconda#43

Lane RESUBMIT-V3-anaconda, 16 Dec 2026, written by Claude Opus 5.5. It replaces the held item `RESUBMIT-CODE-anaconda-43`, whose code it reuses unchanged.

Security grounds, as in the PR text. Attacker: a qube that can write to a USB drive (a compromised sys-usb, or an app qube the drive was attached to); it controls the drive's label, a kickstart on it and a driver-update package on it. Boundary: from that qube into the Qubes OS installer, which runs the kickstart's scripts and the package's files as root before dom0 is installed. Precondition: the drive is connected when someone boots the installer with the default entry; nothing has to be typed, and nothing in the boot menu shows it. Shown: in a KVM virtual machine with the released R4.3.2 ISO's Xen, kernel and initrd and the default entry's arguments, a `%pre` script from the drive's `/ks.cfg` and a file from its unsigned driver-update RPM ran as uid 0; with this change neither ran. Maintainers: `security` label on QubesOS/qubes-issues#11406, and marmarek there: "Ok, we can disable OEMDRV as an extra hardening".

## What is pushed

One commit that replaces the PR's only commit, f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b.

| | |
|---|---|
| Bundle | `PR-43/qubes-anaconda-43.bundle`, ref `refs/heads/fix/no-auto-oemdrv` (sha256 in the queue item) |
| Commit (unsigned) | 6f2df2239040e6250bb6576ba08f758e73c4dbf4 |
| Tree, as in the shape round | 0b28108a4026929e8a37962504ad5c2707c42f8b |
| Parent | 388f85b243a922c3f3efd08f9a3c0d64f351eedd (`main` at 02:00 UTC on 16 Dec) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 2 files changed, 78 insertions(+) (PR head: 2 files changed, 71 insertions(+); the 7 lines are in the patch description, the code hunks are the same) |
| Same commit as a patch | `PR-43/final.patch` (sha256 `403df4cc6dc6befb5faa51f68ce48055d931e3c97a33ba64bdf0f67784c95bb3`), the file the shape round read |

## Steps

1. Re-read the PR, its comments and reviews, and QubesOS/qubes-issues#11406. Expected: open, head still f5dbb1bf, no review, no review comment, no comment, `main` still 388f85b, last comment on the issue by another person 2026-12-13T12:01:54Z (state at 02:40 UTC on 16 Dec). If a person has written since, stop and return the item to this lane: their request comes first.
2. In a clone of the fork `faycalbaklouti/qubes-anaconda`: `git fetch <bundle> fix/no-auto-oemdrv` and check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` against the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` against the identity above.
3. Sign: `git commit --amend --no-edit -S` with C639016166787AC6. The tree hash must stay the same, and `git log -1 --format=%B` must equal `PR-43/commit-message.as-committed.txt` (no trailer). The patch file inside the commit carries the same identity in its `From:` line.
4. `git push --force-with-lease=fix/no-auto-oemdrv:f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b <fork> HEAD:fix/no-auto-oemdrv`. A force-push, because the PR has one commit and no review; don't add a second commit.
5. Publish `proof-for-publish/QubesOS__qubes-anaconda__43/` over `proofs/QubesOS__qubes-anaconda__43/`. Only `README.md` differs from the folder published at 928310e1: its model line became a list with one model per step, including this lane's steps. Then put the permalink of that `README.md` where `PR-43/body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/58ad84b0c2442dd9f27b271bba833432e170e559/proofs/QubesOS__qubes-anaconda__43/README.md`.
6. Title: `PR-43/title.txt`. Body: `PR-43/body.md`. One edit.
7. No comment on the PR: nobody asked for anything.
8. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` moved and the commit still applies: push as above, without a rebase. If another PR took the number 0048 in the meantime, return the item to this lane: the patch file and its `Patch0048:` line need the next number.
- The revision of QubesOS/qubes-anaconda#42 also edits `anaconda.spec.in`, in other lines. Either can go first.
- `release4.3`: no PR unless a maintainer asks. That branch ends at `Patch0045`, so the spec hunk would need its context adjusted; the patch file applies there unchanged (checked on 16 Dec).
- The issue edit `RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406` rewrites QubesOS/qubes-issues#11406 with the same tag, `[sec:mid]`, and points to this PR as the fix. Either can go first.

## Records

- Decision: `PR-43/DECISION.md`. Facts: `PR-43/FACTS.md`. Lane notes: `NOTES.md`. Summary: `SUMMARY.md`.
- Shape round on this tree: `COUNCIL/RESUBMIT-V3-anaconda-PR-43/round-1/` (GPT 6.3 Astra, ship, 0 blocking points; `RESPONSES.md`, `TREE.txt`, `shape-check.txt`).
- Plan and patch rounds of the same code (14 Dec): `COUNCIL/RESUBMIT-CODE-anaconda-pr43/` rounds 1 to 6.
- Description rounds: `COUNCIL/RESUBMIT-V3-anaconda-PR-43-body/`.
- Checker output: `PR-43/style-commit-msg.txt`, `PR-43/style-inner-commit-msg.txt`, `PR-43/style-shape.txt`, `PR-43/style-body.txt`, `PR-43/style-proof-readme.txt`.
