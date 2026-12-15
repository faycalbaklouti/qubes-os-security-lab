# Plan: reply to "Should Sequoia be used instead?" on QubesOS/qubes-builder-gentoo#15

Problem: DemiMarie asked on our PR whether Sequoia should replace the `gpg --decrypt` parsing. We owe a short, direct answer backed by what we checked (FINDINGS.md).

## Options

A. Say yes, name the two things the switch needs (a current key file, `sequoia-sqv` in the executor package lists of qubes-builderv2), and ask whether to switch this PR.
   For: answers her question first; the two requirements change the PR's scope and touch another repository, so a maintainer decides; a direct question is the form the description skill asks for (T4, S5).
   Against: one more round trip before the code changes.

B. Say yes and announce that the PR will be switched.
   For: no round trip.
   Against: it guesses a decision that isn't ours: adding a package to the executor is a qubes-builderv2 change. The rules say to raise design questions with the maintainer instead of guessing, and to wait a day before pushing after a review.

C. Say "not here": keep GnuPG and verify the detached `.asc` with `gpg --verify`, which also removes the parsing and needs no new package.
   For: smallest dependency change.
   Against: it doesn't answer what she asked, and gpg keeps accepting the expired key copy (FINDINGS 18). The project already prefers sqv where it is available (FINDINGS 7, 8).

## Maintainers' preference, with evidence

- qubes-builderv2 `verify-file` uses `sqv` first and `gpgv` only as a fallback for old sqv:
  https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/fetch/scripts/verify-file#L127-L137
- qubes-builderv2-github verifies commands with `sqv` (`lib/functions.sh`, commit `4d5630e` by Marek Marczykowski-Górecki, "Switch sqv --not-after to --time").
- Replies: answer first, one reply per comment, no recap (description skill D5.1, D5.4); a decision put to the reader is a direct question (S5).

## Text plan

Answer in sentence 1. Then why it works (detached signature, exit status). Then the two requirements, each with its evidence in a clause. Then the question. Nothing folded, no link to our tracker: each claim can be checked with one command. Disclosure line last.

## Choice

Option A.

Council record: the plan had no round of its own. It went to the critics as context in all four rounds on the text, and every valid critic chose option A in each round (their CHOICE sections). Round 1 changed the question inside option A: it now names the qubes-builderv2 change and offers keeping `gpg` on the detached signature as the other choice.
