# Round 2 (prose, cut-only) responses, body of ben-grande/qusal#148, author Claude Opus 5.5

Why this round: the pre-judge held the item because the round-1 body ticked the repository's checklist, including "Agree to use the same license of each modified file". The orchestrator decided at 2026-12-16T09:17Z that no text of ours ticks a box that accepts a project's legal or licensing terms. The input of this round (inputs/body-r2-input.md) is the round-1 final body with the whole "Contribution checklist" section and its closing line removed, and nothing else changed. The title is unchanged (`Validate WireGuard Endpoint, fix DNS drop and audiovm events [bug:mid]`), so title.txt was not a round file.

Critic: GPT 6.3 Astra (cut and reader). 12 cuts applied, 0 not found, reader restated the lead, RESULT: clean.

The final body (PR-148/body.md) is cut-body-r2-input.md of this round, with the two changes below.

## Restored or changed after the cut

- Cut 7: changed "The `qvm-wireguard` network hook" back to "The network hook that `qvm-wireguard` runs", as in round 1. The cut wording reads as if `qvm-wireguard` owned a hook of its own; the hook is `network-hooks.d/50-sys-wireguard`, which `qvm-wireguard` runs.
- Cut 9: restored "The `bitcoin-clinet` typo fix is dropped because it isn't part of #147." The cut text "Dropped the unrelated `bitcoin-clinet` typo fix from #147's scope" says the fix was in #147's scope, which is wrong; the reason the fix left the PR is that #147 doesn't cover it.

- Pre-judge hold of 16 Dec (automatic round 2), orchestrator decision 11:58Z: restored the required by-hand part of the closing disclosure sentence, which the required form asks for. It now reads "Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model for each step." It is true for this PR: no step was done or checked by a person. No other word of the body changed, and no new round was run, as the decision says.

All other cuts were taken as they are.

## Reader points

- 2, "may leave `pacat-simple-vchan` running": no change. The body states that consequence as an inference from the code, and no audio qube was running in the test, so a stronger claim would go beyond the proof.
- 5 and 7, what a reviewer would check: the proof page answers each one, as in round 1. A rejected endpoint leaves the firewall unchanged, DNS recovers after `DNS=` is added and the hook runs, the audio test saw event delivery and not process cleanup ("Not covered" section), and a malformed host built from allowed characters goes to `qvm-firewall` (the body's limit sentence).
- 6, skimmed sentences: "Three fixes for #147, one per commit." stays as the one-line lead of the section. "The policy arguments use `_` where the event name has `:`." states a behaviour a reviewer needs to read the policy lines. The typo sentence says why a change of the posted version is gone. The disclosure sentence always stays.

## style-check on the final body

`--kind pr-body --repo ben-grande/qusal --title <title>`: 0 FAIL, 6 WARN, the same set as round 1. headings (2): both come from the repository's `.github/pull_request_template.md`, as in ben's PRs #115, #116 and #118; the checklist section of that template is left out on purpose (see above). W11 (4): the sentences name the config keys, events, chains and files a maintainer has to find in the diff. S6 on the disclosure: it has to be one sentence.
