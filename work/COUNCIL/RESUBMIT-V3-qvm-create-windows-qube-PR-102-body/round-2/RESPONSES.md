# Round 2 (prose) responses (author: Claude Opus 5.5)

Cut critic and reader: openai/gpt-6.3-astra. RESULT clean. Input: round 1's text with its restorations and deletions,
and the context note `PR-102/prose-round2-note.md` (the testing fold must hold three to five sentences). The testing
fold now has five sentences. The cut text is taken as the final text (`PR-102/body.md`), with one change:

## Restored (a cut changed a required fact)

1. "The installer's out-of-band key check therefore can't detect a tampered HEAD." -> "The out-of-band key check that
   the installer asks for therefore can't detect a tampered HEAD." Same reason as round 1, point 2: the installer asks
   the user for that check and doesn't do one itself, and who verifies the key is part of the security grounds. The
   cut's "detect" is kept.

## Other cuts, kept

- "A key in `maintainers.asc` must sign the tip of `master`." (was "must therefore be signed by"): same requirement.
- "The qubes were offline, so I used local upstream mirrors with and without one extra unsigned commit.": same facts.
- The merged sentence on the tampered mirror (`master` and the reverted branch installed the modified program, the
  fixed branch installed nothing with either template): same facts. The revert ran with Fedora 44 only, and the
  sentence claims both templates only for the fixed branch.
- The proof link as a Markdown link with the target PROOF_URL: the publisher replaces it with the permalink.

## Reader

- Answer 6 quoted only the disclosure sentence, which stays.
- Answer 5 asks whether the user can check the fingerprint before anything reaches dom0. `install.sh` prints the gpg
  output and goes on without a prompt, on `master` and on this branch alike, so the user's check comes after the
  copy. That is unchanged by this PR. The PR's point is that an unsigned tip, or one signed with a key outside
  `maintainers.asc`, now stops before the copy, and the text states the remaining limit (a key added to
  `maintainers.asc` passes). Not added: it would be new prose after the cut rounds, and it describes behaviour this PR
  doesn't change.
- Answer 7 (failure before any file reaches dom0, success from a genuine checkout): the "After" and "Normal use" folds
  show both.

style-check on the final `body.md` (`--kind pr-body --sec`, title from `title.txt`): 0 failures, 1 warning (W12, two
possessives in "from the clone's HEAD into dom0's `/usr/bin`"; both on plain nouns, left as the writer and both cut
rounds left it).
