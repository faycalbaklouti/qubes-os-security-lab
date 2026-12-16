# Lane notes: RESUBMIT-V3-nil0x42-qubes-screenshooter

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T05:55Z (no context compaction in this lane)
guide read: no repository guide exists for qubes-screenshooter (code skill references/repos/ and STYLE-* dirs checked) 2026-12-16T05:56Z
Model: every assistant message of this lane's transcript is anthropic/claude-opus-5-5 (81 of 81 when counted; no refusal fallback answered). The writer gate picked Opus 5.5 because Fable was unavailable at start (family.note).

## Duplicate check

No queue item (items, claimed, done, held) mentions qubes-screenshooter. docs/submissions.md lists only #4, which is our PR. The repository has issues #1 and #3 and PRs #2 (merged) and #4 (ours). No other PR covers the fix.

## Owner note (C1.2)

1. Owner: `vm_screenshot` in each script, which strips the image and then calls `qvm-move-to-vm`.
2. Existing helpers: `notify-send 'Qubes Screenshot', ...` (the success message) and `... or die "...\n"` (`front_vm`). No shared module.
3. Siblings: the two scripts are standalone copies of the same flow.
4. Places this patch changes: active-vm (after the `xwininfo` backticks, the crop `mogrify`, the strip `mogrify`), chosen-vm (the strip `mogrify`).

Duplication (C3.7): notify plus die on failure, 0 places on base, 2 on head. One is a `fail` sub with three callers; the other is one inline block in the other standalone script.

## Size (C3.1, C3.8)

| | shortstat vs master |
|---|---|
| PR head 4f7b115 | 2 files, 19+, 3- |
| after council round 1 | 2 files, 15+, 3- |
| after rounds 2 and 3 (final) | 2 files, 15+, 3- (round 2 changed only the commit message) |

18 changed non-test lines (style-check shape INFO).

## Review triage

Round 1 (plan): 5 blocking points accepted (scope wording, one-caller helper inlined, stub coverage, folds, attribution). The list-form `system` and notification wording points were rejected with reasons. Round 2 (patch): 1 blocking point (commit message precision), fixed in the message only. Round 3 (shape): ship. Answers are in each round's RESPONSES.md.

## Live run

perf2bm (bare-metal Qubes OS 4.3.2) under /root/e2e/LOCK and LOCK.display; START, NOTE and END lines are in its SWAP.log. Attempt 1 stopped before any change (dom0 lacks libgs). Attempt 2 ran all 9 arms with RUN_EXIT=0, restored rpm -qa and /opt identical, and removed the test qube.

## WARNs

- PR body, lead: the first sentence names `mogrify`. Kept: it is the command whose failure the sentence describes, and a maintainer would search for it.
- Proof README, title WARN (component prefix): a proof page title, not an issue. W11 on line 58: two file names in the parenthesis, kept so readers find the files.
