# PR 363 plan: Qubes Update stops reading results after an infinite progress value

Item RESUBMIT-V3-desktop-linux-manager-PR-363, QubesOS/qubes-desktop-linux-manager#363. Plan, code and commit messages by Claude Opus 5.5 (writer while Fable 5.2 access is constrained).

## Problem
`ProgressPage.handle_err_line()` converts a progress value with `int(float(info))` and skips the line on `ValueError` only. For `inf` the conversion raises `OverflowError`, which ends `read_stderrs()`. On main the page then stays at "Update in progress..." with Next disabled; on 4.3 the row of that qube stays at its last value with no result icon. No user report; marmarek put the PR in "low priority" (9 Dec) as hardening for a mostly theoretical case.

## Owner note (C1.2)
1. Owner: `handle_err_line()`, the one place that parses progress lines from `qubes-vm-update`.
2. Existing handling: its `except ValueError: return` already skips unparsable lines (and `nan`, which raises `ValueError`).
3. Siblings: `read_stdouts()` handles text, not numbers; nothing else converts progress.
4. Places this patch will change: that one `except` clause.

## Options
A. Add `OverflowError` to the existing clause (1 line). Skips the bad line like any other unparsable line.
B. The PR head: `math.isfinite()` check plus a clamp to 0-100 (+5 -1 and an import). The clamp changes behaviour for finite values, which the bug doesn't need.
C. Filter at the producer (`qubes-vm-update`): our QubesOS/qubes-core-admin-linux#250 proposes that; it doesn't protect the GUI from any other source and is a separate PR.

Recommendation: A. It's the smallest change in the owner and reuses the clause that already does the job (marmarek on #362: "this literally has a one-line fix"; guide: no behaviour change beyond the bug).

## Commits (rule of 15 Dec)
1. `updater: ignore infinite progress values`: the fix alone; the existing suite passes.
2. `updater: test progress lines after an infinite value`: one test in `qui/updater/tests/test_progress_page.py` with the module's fixtures (`real_builder`, `updateable_vms_list`, `run_coroutine`). It feeds `read_stderrs()` a valid value, then `inf` for one qube, then the result of a second qube, and checks both. It fails without commit 1.
Tree: same as the earlier shape-reviewed tree f9766858 (RCODE-dlm-363 round 4), so its live proof (`proofs/QubesOS__qubes-desktop-linux-manager__363-r2`) still holds.

## Text plan
- Visible: what the user sees (results stop updating after a qube reports an infinite value), the cause in one sentence, the fix in one sentence. No file:line references, no branch narrative.
- Bold Testing fold: bare-metal 4.3.2, official 4.3.26 vs 4.3.26 plus the change vs official again, normal-only run unchanged, `main` behaviour from a container test, untested scope (finite out-of-range values), proof link.
- One trace fold: the traceback line from the official package and "no traceback" with the change.
- Related: QubesOS/qubes-core-admin-linux#250. Title becomes the commit subject plus `[bug:low]`.
- No reply: marmarek's comment set the review order, it asked for no change, and our 10 Dec reply already answered it.

## Choice
A, two commits as above.

Round 1 (GPT 6.3 Astra) agreed with option A; its points on the text plan and the evidence are answered in round-1/RESPONSES.md and applied to FACTS.md.
