# Plan: fix the held reply on mirage/shared-memory-ring#47

Author: Claude Opus 5.5 (this lane, 16 Dec 2026).

## What the pre-judge found

The reply says "#46 had a separate commit for the exit code." That is false about the live PR. Live #46 is one commit (7b0bbbc2), and its lwt_test.ml still calls `run_test_tt`. The separate test-runner commit exists only in our held, unpushed #46 revision. palainp would look for it on #46 and not find it.

## Facts checked again in this round

- The comparison arm "Against #46's ring.ml" used the live #46 head 7b0bbbc2 (proof README, table row "#46 head (`7b0bbbc2`)", log `raw/unit/unit-arms.txt`). That sentence stays true.
- #47 head f1f4c823 still has `open OUnit` and `run_test_tt ~verbose:!verbose suite` (lwt_test/lwt_test.ml lines 18 and 182). So "lwt_test calls `run_test_tt`, which doesn't set the exit code" stays true for #47.
- The proof page does not repeat the false claim.

## Options

A. Delete the sentence. Everything left in the paragraph is shown on the proof page.
B. Replace it with a pointer such as "switching to `run_test_tt_main` would set the exit code". We haven't run that on #47. lwt_test parses its own arguments, and `run_test_tt_main` parses the command line too, so it may not be a drop-in change. It would be an untested claim and a design suggestion in a reply that palainp asked to keep to test results.

Choice: A. It is a pure removal, it leaves no claim without evidence, and the paragraph still tells palainp what he needs (a failing case doesn't fail `dune runtest`).

## Changes

1. reply-47.txt: delete the last sentence of the lwt_test paragraph. No other word changes.
2. FACTS-reply-47.md: delete the parenthetical "(#46 had a separate commit for this.)" so the fact sheet matches the live PR.
3. The disclosure sentence stays as it is; this round's critic is named in RESPONSES.md and in the item's `models.review`.

## Rounds

- Round 2: this plan (`--kind plan`).
- Round 3: the new reply text (`--kind reply`, cut-only). A block in round 3 stops the item with the reason recorded.

Then style-check `--kind reply`, the item file updated in place (planned_sha256, council_record, models.review, notes), STATUS last.
