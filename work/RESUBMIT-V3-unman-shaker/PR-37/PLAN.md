# Plan: unman/shaker#37, keep or rewrite (Claude Opus 5.5, 16 Dec 2026)

Problem: `qubes-doc.install` and `qubes-builder.install` fail at `pkg.installed`. GitHub signs current `gh` packages
with key 5612B36462313325, but the bundled `gh.asc` holds only the older key 23F3D4EA75716059 (expired 2026-09-05),
and the `gpgkey` line of `gh-cli.repo` makes dnf fetch that same older key. The PR replaces both `gh.asc` files with GitHub's keyring file and points both `gpgkey` lines at it (commit
8958e893, tree a01e116d, `4 files changed, 160 insertions(+), 108 deletions(-)`).

## Options

A. Keep commit 8958e893 as posted (code and message); write only the body again. For: no push; the tree is the one
   the 12 Dec live runs, the 15 Dec containers and the 16 Dec shape round (GPT 6.3 Astra, ship) checked; the 12 Dec
   proof page names this commit. Against: the subject uses `qubes-builder, qubes-doc:` where unman writes
   `<Component> - <summary>`.
B. Same tree, reworded commit 77d9a251 ("Doc, Qubes-builder - update GitHub CLI signing key", the 15 Dec plan
   round's choice), one force-push. For: unman's subject form; style-check prints 0 warnings on it. Against: a
   force-push with no code change gives the maintainer a timeline event with nothing to review, and our two open
   PRs in this repository then use two different subject forms (#36 keeps `git:`).
C. Change the code: only `gh.asc`; drop the bundled key; strip the expired certificate; point `gpgkey` at the local
   file. All rejected on 15 Dec with evidence (DECISION.md item 6): each leaves a fallback naming a dead key,
   changes the formula's design, or makes the files differ from GitHub's so they can't be checked with one sha256.

## What the maintainer would prefer (evidence)

- Code: unman's own key updates replace the vendor files (e3984da "Syncthing - update signing key", a40fd44 "i2p -
  update i2p.list and signing key"), and 7223795 took GitHub's `gh-cli.repo` as published; GitHub's file now differs
  from `main`'s only in the `gpgkey` line. So A or B, not C.
- Message: unman merged the one contributor PR he took, #21, with the contributor's original subject ("Update
  git.spec", merge 49ae740). Nobody has commented on or reviewed #37 (snapshot 16 Dec 01:58Z; `git ls-remote` 02:44Z
  shows the same head).
- Our #36 in this repository keeps its posted `git:` subject (15 Dec shape round, N3 in
  `COUNCIL/RESUBMIT-CODE-unman-shaker-36/round-2/RESPONSES.md`). That keeps our two PRs in one form; it is not
  evidence of unman's preference.
- style-check's one warning on the posted subject ("an unprefixed subject is a capitalized sentence") comes from its
  prefix pattern, which allows no comma; #36's subject has the same prefix form and passes clean.

## Tests

The repository has no tests or CI, and the commit has no test in it, so there is nothing to split into its own
commit (C4.7). The tree is unchanged, so no new end-to-end run: the 12 Dec live runs (Fedora 44 qubes on Qubes OS
4.3.2) and the 15 Dec containers (Fedora 42, 43, 44; `main`, PR, reverted, key file only, with and without the
import) still hold. The formulas' own templates (`fedora-42`, `fedora-43-minimal`) are on neither bare-metal host
(checked 16 Dec 02:50Z, `logs/template-check.txt`), so that live run stays untested scope, named in the text.

## Text

Reader first: the failure a user meets (both install states fail at `gh` with the signature error). Visible: the
cause (packages signed by a key the bundled file lacks, and `gpgkey` fetching the old key), the change, and the
reason for GitHub's files. Bold testing fold: five sentences and the proof link, including the two unrelated Fedora 44
package-name failures a reviewer would otherwise meet. Plain folds: key data (SHA-256 of GitHub's keyring, old and
new fingerprints), then one fold per run with the decisive dnf and state lines. Proof page: all logs, the container
matrix and the model per step. Placement of every fact: FACTS.md (V/T/F/P).

## Choice

A, subject to this plan round: keep the posted commit, no push, new body only (queue kind `pr-keep`).

## Decision after round 1 (answers in `COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan/round-1/RESPONSES.md`)

A, as the critic chose too: commit 8958e893 and tree a01e116d stay, nothing is pushed. Its three blocking points
were about the text and are taken: the key table moves to a plain fold, the decisive lines get one fold per run, and
the cause names the different signer. Also taken: a lead without code names, and the after fold quotes the state's
`Result: False` for `nodejs` next to the installed `gh`. FACTS.md was revised accordingly, also correcting "dnf's
import also fails" (dnf imports the old key and then fails to verify). The body is written again from it by
`prose_writer.py`, then cut in prose round 3. #36 gets the same per-run fold split.
