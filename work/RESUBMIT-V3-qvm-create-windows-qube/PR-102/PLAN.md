# PLAN: rework of QubesOS/qvm-create-windows-qube#102 [sec:mid]

Problem: `install.sh` verifies the signature of the repository's 2019 root commit, then copies `qvm-create-windows-qube`
from whatever HEAD the clone has into dom0 `/usr/bin`. A commit added on top of the signed history, by anyone who controls
the repository the installer clones but holds no maintainer key, passes that check and runs in dom0 later.

The open PR fixes this with one line, but its single commit also adds two cleanup traps (NetVM of the resources qube on
early exit; the temporary `qubes.Filecopy` allow rule on early exit), and its commit message carries stale test notes.

## Options for the code

A. Keep the head as is, rewrite only the body and the commit message.
   + no new end-to-end run. - three changes in one commit and one PR; the body needs "also".
B. Keep all three changes, split into three commits in this PR.
   + each commit is one change. - still one PR for three problems; two of them are not security fixes and were not
   reported by users.
C. Shrink the branch to the one-line fix (`git verify-commit HEAD`); the two traps go to a tracker note.
   + 1-line diff that does only what #11392's title asks; matches the project's signing policy. - the cleanup work
   waits in the tracker; the `install.sh` runs must be repeated on the new tree (cheap: about 5 minutes each).
D. Strengthen the check: pin the maintainers' fingerprints in `install.sh` instead of importing `maintainers.asc` from
   the clone.
   + the check no longer depends on the user reading the printed key. - changes the trust model, duplicates the key list
   in a second place (keys are added to `maintainers.asc`: `3fbedc6`, `3da35c5`), and grows the diff beyond the bug.

Maintainers' preference, with evidence:
- One focused change per PR: PR #40 was closed for bundling and split into #42/#43; "a check works better here" on
  #48 (repository guide, sections 7-8, links there).
- The project's policy is that every commit is signed: README "Should signing ever cease, assume compromise"; all 16
  most recent master commits, including fepitre's merge `c8a9cb0`, are signed by keys in `maintainers.asc`.
- Small single-purpose commits by the current maintainers (`ce2aa58` "Fix order of setting firewall rules", `cd341dd`).
- Non-security findings from code analysis stay in our tracker (marmarek, qubes-devel msg06016; user, 14 Dec).

Choice: C (round 1 critic, GPT 6.3 Astra, chose C too). D stays out: it is a design change nobody asked for.

## Commit

One commit, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, left unsigned
here because the judge OpenPGP-signs it at submission (C639016166787AC6) and pushes only the shape-reviewed tree:
subject `install.sh: Verify signature of HEAD instead of root commit` (prefix and capital after the colon as in
`dfde283`, `80338ee`), body on what was wrong and why HEAD, `Fixes QubesOS/qubes-issues#11392` last. No tests to split:
the repository has none; CI is shellcheck, run on base and branch.

## Proof

Bare-metal Qubes OS 4.3.2 dom0 (KSM off), `install.sh` run unchanged as root; the clone URL served from local mirrors
(the host has no internet for qubes). Fedora 44 default template: stock + tampered tip, branch + tampered tip, branch +
genuine tip (normal use), branch with the fix reverted + tampered tip. Debian 13 default template: branch + genuine tip,
branch + tampered tip. Each run records the exit code and the installed file (sha256, compared with upstream's).
Command level, kept apart from the installer runs: install.sh's old and new check on a real GitHub clone through its
URL; a tip signed by a key outside `maintainers.asc` (refused); a tip that adds a key to `maintainers.asc` and is signed
with it (passes and prints that key: the limit). Lint: both shellcheck invocations of the guide on base and branch.
No Windows creation: the installed program is byte-identical to upstream's (round 1, response 3).

## Text

Body from FACTS.md through prose_writer.py, then one cut-only prose round. Visible: what breaks and for whom, the
security grounds (attacker controls the cloned repository, no maintainer key; boundary: code into dom0; precondition:
install or reinstall with `install.sh`; what was observed), cause and fix, the limit (keys still come from the
clone's `maintainers.asc`, so the printed key is what the user checks), and the merge condition (the installed commit
needs a signature from a key in `maintainers.asc`; any other key is refused). Then the bold Testing and verification
fold, decisive-line folds for before, after, the reverted control, normal use and lint, the `Fixes` line, and the
disclosure sentence. New title: the commit subject plus `[sec:mid]`.

Issue QubesOS/qubes-issues#11392 (ours, no comments): an in-place edit down to the signature problem, short and
pointing to the PR (D3.1, D3.8), queued as its own item before the PR revision, so `Fixes` closes only what this fixes.
The cleanup problems go to a tracker note.
