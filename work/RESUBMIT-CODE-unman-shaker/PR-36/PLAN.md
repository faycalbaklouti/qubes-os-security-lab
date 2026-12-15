# Plan: unman/shaker#36, "git: serve only the repository named in the qrexec call"

Written by Claude Opus 5.5, code author for this PR under the 14 Dec rules (the writer gate runs this lane on Opus 5.5
while Fable 5.2 is constrained).

## Problem

The README says a `qubes.Git +REPO QUBE ...` policy rule limits a qube to one repository in sys-git. `qubes.Git` takes
the repository name from the client's stdin and never reads the qrexec argument that dom0 policy checked, so a qube
allowed one repository can read and push every repository there (shown on bare-metal Qubes OS 4.3.2).

## The posted change (head 45a0870, tree bf2de57)

One check in `git/qubes.Git` after the two format checks, `[ "$repo" = "$QREXEC_SERVICE_ARGUMENT" ] || exit 1`, with a
two-line comment. No other file.

## Options

A. Keep the posted commit as it is. No push; the prose step writes the PR body again for the 14 Dec text rules.
   For: no notification or re-review for the maintainer; the published bare-metal proof is for this exact tree.
   Against: the session that first wrote the commit isn't recorded, so the model line has to say so.
B. Commit the same tree again as a new commit, so the patch is on record as this lane's.
   For: provenance in one line. Against: a force-push that changes no code, a re-signature, and a timeline event
   for unman with nothing to review.
C. Serve the argument instead of comparing (`repo=$QREXEC_SERVICE_ARGUMENT`, stdin name ignored).
   For: also one line. Against: when the two names differ it serves a repository the client didn't ask for, and the
   `Params:` log line then names the wrong one. Failing closed is clearer and no larger.
D. Make the comment one line (my own version, written from `main` before comparing, differs only there) or drop it.
   For: one line shorter. Against: a force-push for wording. The posted comment is accurate and also says why the
   argument matters under the default `ask` rule: the dialog shows it (qubes-core-qrexec
   `qrexec_policy_agent.py:492`).
E. Write the subject in unman's form, `Sys-git - serve only ...`, instead of `git: ...`.
   For: matches 2 of the 11 commits that touched `git/` (corrected after round 1; a third is the bare subject
   `Sys-git`). Against: a force-push for a subject. unman merged
   tlaurion's PR #21 with its own subject ("Update git.spec", merge 49ae740), and the checker passes the subject.
F. Run the end-to-end test again on the formula's own template (debian-13-xfce) instead of Fedora 44 qubes.
   For: one caveat less in the text. Against (as first written, withdrawn after round 1): "no code changed, so
   nothing new to prove". Correction: in the published run only the client's `/bin/sh` was dash; the server ran
   `qubes.Git` under Fedora's bash, so the changed file never ran under dash, and neither a call without an argument
   nor the default `ask` rule was run.

## What the maintainer would prefer (evidence)

- unman designed the per-repository rules in f67aea1 ("Sys-git - allow fine grained access controls in policy file",
  2022-11-16). It added `qubes.Git+$3` to `git-qrexec` and the README sentence "These rules will allow QUBE to access
  the REPO repository on sys-git, but no other", and left `qubes.Git` unchanged. The check makes the service do what
  that commit documents, in the file that serves the repository.
- `qubes.Git` refuses bad input with `... || exit 1` and no message. The new line uses the same idiom.
- The repository has no CI, tests, CONTRIBUTING or AI policy. Outside PRs are rare and merged with merge commits.
- unman hasn't commented on #36, #37 or #38 since 12 Dec, and nobody asked for a change.

## Choice

A: keep the commit, no push. Leave out C (it changes what is served on a mismatch), B, D and E (force-pushes without
a code reason) and F (the proof already covers this tree). The model line will say the patch's first author session
isn't recorded, and that Claude Opus 5.5 wrote the same check itself, reviewed the posted one and kept it unchanged.

Not in this PR: the Fedora client hang (our #38). Also not here: `git.spec` `%post` applies `git.install` only on first
install, so an existing sys-git keeps the old service after an update until the state is applied again. That goes
into the text as a fact; it is not a change here.

## Decision after round 1 (answers in COUNCIL round-1/RESPONSES.md)

A, plus F as proof work. All three critics chose A; none asked for a code change. The code stays: commit 45a0870,
tree bf2de57, no push. F is done as a new live run instead of being dismissed: sys-git role and client on
debian-13-xfce with `git/create.sls`'s prefs, `git.install` and `git.install_client` applied with `qubesctl` from
`main`, from the PR head and from the PR reverted, the six published checks, and the README's any-repository rule
with a call that has no argument. An `ask` arm with the real dom0 dialog runs on bare metal when that host's locks
allow; `git.create` itself and the RPM are not run on shared hosts. The empty-argument case is covered at script level
under dash. The model line lists models per step and says the patch's writer isn't recorded, without describing our
review. The last round is `--kind shape` on tree bf2de57 with GPT 6.3 Astra and Gemini 4 Neon; the item is queued only
when that round is clean.
