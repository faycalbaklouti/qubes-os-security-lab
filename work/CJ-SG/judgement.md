# CJ-SG judgement: unman/shaker git-qrexec stdin (12 Dec 2026)

Freshness: unman/shaker main is still 963a992 (2026-11-01). 37 issues/PRs checked; nothing covers git-qrexec hangs.
The only search hit for git-qrexec is our #36, which mentions this bug as "a separate problem" and changes only
git/qubes.Git. This change touches only git/git-qrexec: no conflict. #37 is unrelated (gh signing key).

What a maintainer needs first: Fedora clients can't clone/push through sys-git, and the fix is one `</dev/null`.
The SG kit had this split over an issue and a PR, with the PR leading with "Fixes #ISSUE" and the proving `~/log2`
lines only inside a fold. One PR is enough for a personal repo (one notification, like #36).

Applied:
- PR only; issue content folded in (offending line, POSIX/dash/bash cause, 10-second shell reproducer). Dropped `Fixes #ISSUE`.
- First paragraph: what breaks, for whom, the one-line fix. Then the line and the cause, then the `~/log2` want/done
  lines visible (they prove git's data lands in the log), then the table.
- Removed the duplicate `~/log2` block from the Before fold. Kept three folds: before, after, container matrix.
- The container-only Fedora 43 result is now distinguished from the untested Fedora 43 client qube.
- One line linking #36 so the maintainer knows the two PRs are independent.
- Untested scope kept: ask dialog, real sys-git from git.create, Fedora 43/Whonix client qubes.
- Commit message: dropped the repeated "as it already does on Debian clients" in the last sentence. Otherwise final.
- Title: says what the change does and who it helps.

Result: opened https://github.com/unman/shaker/pull/38 from faycalbaklouti/shaker:git-qrexec-stdin, commit abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 (signed C639016166787AC6, GitHub verified). Rendered: 3/3 folds, links 200, last line 'Written with AI assistance.'
