# unman/shaker#37: decision

**Keep the code and the commit.** Commit 8958e89375eba105636c5096f717fbc33a2aae80 stays as posted (signed, on `main`
963a992539822518245dfb40533f909e33cac51e, tree a01e116d5559090dd364cc82c81855f51ef7b334). Nothing is pushed and the
title stays. The PR body is written again by `prose_writer.py` from FACTS.md, and a new proof page replaces the
12 Dec one as the link (it adds the formulas' Fedora releases and the model list). Queue kind: `pr-keep`.

Decided by Claude Opus 5.5 as code author on 16 Dec 2026 (the writer gate's model while Fable 5.2 access is
constrained). The rework of 15 Dec (`RESUBMIT-CODE-unman-shaker-w2`, never queued) kept the same tree and proposed a
new commit message; I keep the posted message instead, for the reasons below.

## The problem

Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`: dnf rejects `gh` with
`Transaction failed: Signature verification failed`. The bundled `gh.asc` holds only GitHub CLI key
`23F3D4EA75716059`, which expired on 2026-09-05. GitHub signs current `gh` packages with `5612B36462313325`
(fingerprint `7F38 BBB5 9D06 4DBC B3D8 4D72 5612 B364 6231 3325`, created 2026-04-07, no expiry). The `gpgkey` line
of `gh-cli.repo` also names the expired key, on keyserver.ubuntu.com.

## Why the code stays

1. Owner. The two vendor files each formula ships. `install.sls` copies `gh.asc` to `/etc/pki/rpm-gpg/` and imports
   it with `rpm --import` before `pkg.installed`; `gh-cli.repo` is dnf's definition of GitHub's repository, and its
   `gpgkey` line is where dnf looks for a key that isn't in the rpm database yet. No state changes.
2. Places changed: `qubes-doc/gh.asc`, `qubes-doc/gh-cli.repo`, `qubes-builder/gh.asc`, `qubes-builder/gh-cli.repo`.
   The copies stay two: `qubes-doc.spec` (3isec-qubes-doc) and `qubes-builder.spec` (3isec-qubes-builder) each
   package their own directory, so one shared file would need a new package dependency (C3.2). `git grep` for the old
   key ID, `cli.github.com`, `githubcli`, `gh.asc` and `gh-cli` on `main` finds only these four files and the two
   `install.sls` states that use them.
3. One sentence per hunk (C0.1). `gh.asc`: the formula imports it before installing, so the new key must be in it;
   this alone fixes the formula's own flow (container variant `asc-only`). `gpgkey`: dnf uses it when the signing key
   isn't in the rpm database; on `main` it fetches the expired key and fails ("Import of the key didn't help, wrong
   key?", variant `main-noimport`), with the PR it imports the new key from GitHub's file and installs gh
   (`pr-noimport`). I think the line also lets dnf pick up GitHub's next key from the same file, since GitHub keeps
   its keyring at that URL (not tested).
4. Both files become exactly the files GitHub publishes, so a reviewer checks each with one sha256. Checked again on
   16 Dec 01:36 UTC: https://cli.github.com/packages/githubcli-archive-keyring.asc has sha256
   `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` and
   https://cli.github.com/packages/rpm/gh-cli.repo has `29481151c94b18968d47dc5987c7ccc9c663a94fb819cc1cc9385b5d2f5d3a93`,
   the same as both copies on the branch.
5. It is how the formula took these files in: unman's 7223795 ("Doc - include gh for GitHub CLI") added GitHub's
   `gh-cli.repo` and the key next to it, and GitHub's file now differs from `main`'s only in the `gpgkey` line. His
   other key updates replace the vendor key file (e3984da "Syncthing - update signing key", a40fd44 "i2p - update
   i2p.list and signing key").
6. Rejected: only `gh.asc` (leaves a fallback that names an expired key, and a repo file that isn't GitHub's), dropping
   the bundled key (changes the formula's design), only the new certificate (no longer checkable with one sha256),
   `gpgkey` pointing at the local file (differs from GitHub's file).
7. Size (C3.1). `4 files changed, 160 insertions(+), 108 deletions(-)`: 2 changed configuration lines; the rest is
   GitHub's key data. No spec `Version` or `%changelog` change (the maintainer's, C2.8).

## Why the commit message stays

The subject "qubes-builder, qubes-doc: update GitHub CLI signing key" uses a `component:` prefix where unman writes
`<Component> - <summary>` ("Doc - ...", "Qubes-builder"). I keep it, as for #36 in the same repository:

- unman merged the one contributor PR he took with its own subject ("Update git.spec", merge 49ae740);
- the message is accurate and passes the checker without a failure. Its one warning ("an unprefixed subject is a
  capitalized sentence") comes from the checker's prefix pattern, which allows no comma: the subject has a
  two-part prefix with a lowercase summary after it, the form of #36's subject, which passes clean;
- a force-push only for the subject gives the maintainer a timeline event with nothing to review, and our two
  open PRs here keep one form.

## Tests in their own commits

Nothing to split: one commit, no test; the repository has no test framework or CI. The packages carry exactly
these files: RPMs built from `qubes-doc.spec` and `qubes-builder.spec` on Fedora 44 (15 Dec, container) have the
branch's `gh.asc` and `gh-cli.repo` byte for byte (`RESUBMIT-CODE-unman-shaker-w2/PR-37/logs/rpm-payloads.txt`
on the lab host; it is not on the proof page, and the PR text doesn't claim it).

## Proof

No new end-to-end run: the tree is unchanged. What ran this tree:

- 12 Dec, bare-metal Qubes OS 4.3.2: `qubes-doc.install` and `qubes-builder.install` applied with `qubesctl` to
  throwaway Fedora 44 qubes, from `main` and from this branch. `main` fails at `gh` with the signature error; the
  branch installs gh 2.107.0 and imports `7F38BBB5...62313325`.
- 15 Dec, Fedora 42, 43 and 44 containers (42 is the base of `template-qubes-doc`, 43 of `template-qubes-builder`):
  the formula's two steps, `rpm --import /etc/pki/rpm-gpg/gh.asc` then `dnf install gh`. `main` and the reverted
  files fail on all three; the branch installs gh 2.107.0 on all three, also without the import step.

Not covered: a live run on the formulas' own templates (the 15 Dec attempt on a nested lab ended without a result:
qrexec timeouts), and the `create` and `clone` states. On 16 Dec neither bare-metal host has `fedora-42` or
`fedora-43-minimal` installed (`logs/template-check.txt`, 02:50Z), and installing templates on a shared dom0 for a
body-only rework of an unchanged tree isn't warranted, so this stays untested scope, named in the text. The 12 Dec proof page also says the formulas target Fedora
43, which is true only for qubes-builder; the new page (`proof-for-publish/unman__shaker__gh-signing-key/`)
corrects that, adds the container runs and lists the model for each step.

## Out of scope (tracker note, not this PR)

On Fedora 44 both states still report one failed package name after the fix: `pacman-key` (a command in `pacman`,
not a package) for qubes-builder, and `nodejs` (only a provide of `nodejs22` on Fedora 44) for qubes-doc. The
w2 lane's TRACKER-NOTES.md has the details; it is non-security and not user-reported, so it stays in the tracker.

## Plan round of 16 Dec

`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan/round-1` (GPT 6.3 Astra) chose A as well: keep 8958e893, its title and
tree. Its three blocking points were about the description (the key table belongs in a fold, one trace fold per run,
the cause must name the new signer) and were taken in FACTS.md; the body was written again from it and cut in prose
round 3. Answers: that round's RESPONSES.md.

## Size

`git diff --shortstat 963a992`: `4 files changed, 160 insertions(+), 108 deletions(-)` before and after (same commit).
