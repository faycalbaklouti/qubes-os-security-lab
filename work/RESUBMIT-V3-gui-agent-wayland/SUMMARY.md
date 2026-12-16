# RESUBMIT-V3-gui-agent-wayland: SUMMARY

Lane writer: Claude Opus 5.5 (Fable 5.2 constrained). skills loaded: qubes-code-quality, qubes-description-quality,
clear-human-communication, qubes-submission-council 2026-12-16T05:05Z. There's no repository guide for
qubes-gui-agent-wayland; I read the gui family guide and the repository's own history instead (DECISION.md).
Duplicate check: our only open item here is this PR (docs/submissions.md). The related issue edit for
QubesOS/qubes-issues#11388 is a separate item of lane RESUBMIT-V3-ISSUES-qi-10. The held EXP-U10 combined PR
covers other bugs and stays held.

| PR | keep or rewrite | commits | diff before and after (vs `for-review`) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1) | rewrite (the old patch was by Gemini 4 Neon, and two of its changes were separate problems) | 1 fix commit `f30ef3e7` (tree `f1b06355`); no test commit, since the repository has no unit tests | 3 files, +11/-6 -> 1 file, +2 | container builds of base, fix and revert: OK, no new warning; bare-metal Qubes OS 4.3.2: base and revert corrupt (20,767 bytes, 650 NUL) and abort (`status=6/ABRT`), the fix is exact on both, and normal 30,000/60,000-byte copies are identical on all three | `proof-for-publish/QubesOS__qubes-gui-agent-wayland__1-rev2/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-agent-wayland-PR-1.json` (`pr-revision`) |

## What changed and why

- Code: one assignment after `wl_array_add()` in `qubes_on_clipboard_data()`, which owns the byte count. It puts
  the count back so that it only counts bytes `read()` returned. The rest of the old commit is gone: the changed
  growth amount, the two includes, the `memcpy` length-0 guard and the XWayland NULL move.
  The last two are in `PR-1/TRACKER-NOTE-side-fixes.md`, as tracker material only.
- Title: `Count only bytes read as clipboard data [bug:low]` (the new commit subject). Body: `PR-1/body.md`, with
  PROOF_URL for the publisher to replace. Kind unchanged.
- Duplication count: `clipboard_data->size =` has 1 place on base and 2 on head. The new one restores the count
  rather than computing it again (shape round answer 2).

## Council

| round | kind | critic | result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking, 3 points: two-level folds, how correctness is measured, packages and screenshots. All answered (RESPONSES.md) and the plan revised |
| 2 | shape, tree `f1b063550a0ac38038af744bd3ce64373809f007` | GPT 6.3 Astra | clean, verdict ship |
| 3 | prose, body and title, cut-only | GPT 6.3 Astra | clean; 10 cuts taken as is, no fact restored |

Record: `COUNCIL/RESUBMIT-V3-gui-agent-wayland-PR-1/round-{1,2,3}/` with RESPONSES.md in each. The final body is
the round-3 cut text byte for byte, and the title is the round-3 input.

## Proof run

Bare-metal Qubes OS 4.3.2 (KSM off), a throwaway qube created and removed by this lane, logged in SWAP.log under
the host lock. Three earlier attempts of the run tested nothing because of harness problems: a missing `libseat`,
and the user systemd instance of the qube exiting without lingering. Their logs are on the bare-metal host under
`/root/e2e/RV3WL/run-*.log`, and the proof README says so. I emptied the dom0 clipboard file before each copy;
the only text it held came from this lane's own test.

## style-check

- Commit message: 0 failures, 0 warnings. Branch shape: 0 failures, 0 warnings (2 changed non-test lines).
- Body and title (final): 0 failures, 2 warnings, both on line 1 as cut: S6 long sentence and W12 possessives.
  I kept them as cut, because the cut-only rule takes the cut text and a reworded line would be in no round.
- Proof README (`--kind issue`): 0 failures, 4 warnings (W11 identifier density on lines 3, 32, 60 and 61). Those
  lines name the tested commit, the build flag and the files on the page, and a proof page has to name them exactly.

## Models used, per step (from this lane's transcript and the council records)

| step | model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json, inherited from qubes-issues#11388) |
| verification | earlier: Claude Opus 5.5 (L2-e2e-gui). This revision: Claude Opus 5.5 (builds, bare-metal run, proof README) |
| code | Claude Opus 5.5, written again in this lane; nothing kept from the Gemini 4 Neon commit |
| review | earlier: Claude Opus 5.5 (JQ4-L2b). This lane: GPT 6.3 Astra (plan, shape, cut and reader rounds) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon. This rewrite: Claude Opus 5.5 (prose_writer.py and edits), cuts by GPT 6.3 Astra |
| kind judgement | original unknown; kept `[bug:low]` by Claude Opus 5.5 |

No refusal fallback answered any step in this lane. Every assistant message of this session ran on
claude-opus-5-5, and prose_writer.py reported `model=claude-opus-5-5`.

## For the judge

- Publish `proof-for-publish/QubesOS__qubes-gui-agent-wayland__1-rev2/`. Nothing in it matches the tracker's
  `.gitignore` (checked with `git check-ignore -v`; only the negated `!proofs/**/*.log` rule matched).
- Check before pushing that the PR head is still `5f4717219b39`; `push.md` has the lease command.
