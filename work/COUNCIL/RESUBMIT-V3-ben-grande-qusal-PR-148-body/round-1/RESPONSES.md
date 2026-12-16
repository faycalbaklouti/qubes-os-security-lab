# Round 1 (prose, cut-only) responses, body of ben-grande/qusal#148, author Claude Opus 5.5

Critic: GPT 6.3 Astra (cut and reader). 12 cuts applied, 0 not found, reader restated the lead, RESULT: clean. The title is unchanged (`Validate WireGuard Endpoint, fix DNS drop and audiovm events [bug:mid]`), so title.txt was not a round file.

The final body (PR-148/body.md) is cut-body.md of this round, with the changes below.

## Restored or changed after the cut

- Restored "The DNS drops moved from `custom-forward` to `custom-dnat`." at the start of the first "Changes since your review" item. The cut removed it, and it is the behaviour change of the revision for ben's DNS thread.
- Changed "The `qvm-wireguard` network hook" back to "The network hook that `qvm-wireguard` runs". The cut wording reads as if `qvm-wireguard` owned a hook of its own; the hook is `network-hooks.d/50-sys-wireguard`, which `qvm-wireguard` runs.
- Removed a trailing space the deletion of "The `case` checks refuse it before that point." left behind. The fact stays in the first "What does this PR change" item ("before the qube is paused or its firewall is touched").

All other cuts were taken as they are.

## Reader points

- 2, the user-visible consequence of the missing events is not stated: no change. The body gives the one consequence the evidence supports, as an inference from the code (`qvm-start-daemon` stops the qube's `pacat-simple-vchan` on that event). No audio qube was running in the test, so a stronger claim would go beyond the proof.
- 5 and 7, what a reviewer would check: the proof page answers each one. Endpoint failures leave the firewall unchanged (table rows 4 and 5). DNS recovers after `DNS=` is added and the hook runs (3, 3, 3 forwarded). The audio test saw the events arrive, not the stream stop ("Not covered" section). A malformed host built from allowed characters goes to `qvm-firewall` (named in the body's limit sentence and on the proof page).
- 6, sentences the reader skimmed: the checklist and its closing line are the repository's PR template, which ben keeps in his own PRs, so they stay. "It lowercases the first `Endpoint`" and "The policy arguments use `_`..." state behaviour changes, the typo line says why a change of the posted version is gone, and the disclosure sentence always stays.

## style-check on the final body

`--kind pr-body --repo ben-grande/qusal --title <title>`: 0 FAIL, 6 WARN. headings: the three headings and the HTML comment come from the repository's `.github/pull_request_template.md`, as in ben's PRs #115, #116 and #118. W11 (4): the sentences name the config keys, events, chains and files a maintainer has to find in the diff. S6 on the disclosure: it has to be one sentence.
