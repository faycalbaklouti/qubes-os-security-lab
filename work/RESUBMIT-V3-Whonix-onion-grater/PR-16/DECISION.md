# DECISION: Whonix/onion-grater#16 — rewrite

Decided by the code author, Claude Opus 5.5 (this lane; the writer gate assigned Opus because Fable 5.2 was unavailable), on 16 Dec 2026 after reading the PR head `aecec285`, its two commits, the body, the snapshot (no comments, no reviews, taken 2026-12-15 23:51 UTC), issue #15, the earlier lanes (D, D-review-fable, D2, D3-review-carbon, D4, D4-qw) and upstream `master` `347c8f0` (still upstream's head, checked with `git ls-remote`).

## Why not keep it

- Commit 1 (`9a658c5`) is seven changes in one commit with a one-paragraph message: regex `fullmatch`, a `\n` terminator case in `rewrite_line`, per-IP `DEL_ONION` and `GETINFO onions/current` filtering, a `SETCONF DisableNetwork=1` no-op, filter "specificity" when several filters match, a rewrite of `onion-grater-merger` (3-space to 4-space indentation, header and generated-file comment removed, scoped profile merging, sort order, atomic write) and a `40_bisq.yml` change. One problem per PR and one change per commit (C1.6) fail, and so do the file's style (C2.1) and no behaviour beyond the bug (C3.3).
- Four of those parts aren't security fixes: the anchor change has no shown impact (no shipped profile and not the default Whonix profile has a top-level `|`), `DisableNetwork` is denial of service only, the merger changes fix reliability bugs, and the specificity/scoped merge is a new feature. Non-security submissions are stopped (user, 14 Dec).
- The `onions/current` rewriter is a no-op: tor answers `onions/current` with the asking control connection's own onions (`getinfo_helper_onions`), and onion-grater opens one tor connection per client. Cross-workstation `DEL_ONION` works only on detached onions (only `40_cwtch.yml` adds `Flags=Detach`); it was never demonstrated.
- Commit 2 (the `HS_DESC` filter, the demonstrated security issue) builds on commit 1's module-level table keyed by source IP and adds a `threading.Condition`, in-flight sequence IDs and a 1-second wait inside stem's event thread. That is machinery the maintainers would have to carry across every resync with Tails ("Keep fork delta small", `make-helper-overrides.bsh`).

## What replaces it

One commit on `master`, `usr/lib/onion-grater` only, +84/-0 (the PR's head is +345/-112 in 3 files), commit `e86e28f2`, tree `763c7a60`. Owner of the state: `FilteredControlPortProxySession`, which already keeps per-client filtering state (`client_streams`, `is_my_stream()`, the "dropped restricted ... event" lines in `event_cb()`). The session records the `ServiceID` of each `ADD_ONION` reply and the address of each `HSFETCH` tor accepted in a response rewriter chained in front of the rule's own one (as the circuit-status rewriter is), removes a service on a successful `DEL_ONION`, and keeps the last 1000 lookups. `event_cb()` drops an `HS_DESC`/`HS_DESC_CONTENT` event for a remote client unless it is an upload event (`CREATED`, `UPLOAD`, `UPLOADED`) of the client's own service or a lookup event (`REQUESTED`, `RECEIVED`, content) of its own lookup; `FAILED` goes by its reason (`UPLOAD_REJECTED` to the owner, lookup reasons to the asker, `UNEXPECTED` to both), and any other action reaches no remote client. Loopback clients and `--complain` are unchanged. Choice checked by council round 1 (GPT 6.3 Astra: "C, revised"), the patch by round 2 (three points, all answered with code or wording), the shape by round 3 ("ship" for tree `763c7a60`).

Duplication counts (C3.7): "which client owns an onion" is computed in one place on the head (`is_my_hs_desc_event()`), 0 on base; recording happens in one place (the chained rewriter in `handle()`); no second copy of the remote/local test (the patch reuses `client_pid is not None`, as `is_my_stream()` does).

Size (C3.1): 84 added lines, 46 of them code (`style-check --kind shape`). A smaller change doesn't keep the apps working: dropping all `HS_DESC` events for remote clients would break Bisq 2, Haveno and OnionShare, which wait for their own `UPLOAD`/`UPLOADED` and lookup results. The patch has the three parts any fix needs (record from tor's replies, decide, drop) and nothing else.

## Left out (tracker notes in TRACKER-NOTES.md)

Regex anchoring, `DEL_ONION` of detached onions, `DisableNetwork`, the merger fixes; dropped: the `onions/current` rewriter and the specificity/scoped merge. Issue #15 claims a workstation can list other workstations' onions; that claim is wrong, and #15 needs an edit so the PR's `Fixes #15` matches (prepared as its own queue item).

## Tests

The repository keeps no tests (its AGENTS.md: they live in `org-ai-assisted/dist-ai`), so the PR has one commit and nothing to split. Evidence: CI's dist-ai core suite and the e2e suite on `master` and the branch, the extended harness in three arms, and the end-to-end runs on a real Whonix <version> gateway with two workstations (stock, fix, fix reverted, plus the must-keep-working list).
