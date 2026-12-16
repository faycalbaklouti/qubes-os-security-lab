# PLAN: mirage/mirage-qubes#84 rework (RESUBMIT-V3, 16 Dec)

## Problem
#84 fixes four parsing bugs reported in mirage/mirage-qubes#83: `Flow.read_line` returns "" forever after the first line, every dom0 clipboard message is rejected, a QubesDB path that fills the 64-byte field raises `Not_found`, and a negative body length raises `Invalid_argument` from `String.sub`. No maintainer has commented or reviewed yet. The code (4 commits, +8/-14 in lib/) was written by our MV2 lane, whose transcript is not on the lane host, so the brief says the lines must be written again in this lane, keeping behaviour and commit layout. The body must be rewritten to the 15 Dec standard.

## Facts that constrain the options
- The repository has no tests, no CI workflow and no formatter (`ls`, `.github/` absent). C4.1: verify by building and by the end-to-end run, no new test machinery (C3.2).
- Most recent non-merge commit subjects on `main` are short lowercase sentences without a `Module.fn:` prefix (palainp: "String.sub expect a length and not a position, as Cstruct.shift did. So give a length", "fix raise error, our qrexec request_id is already exactly 32 bytes"; median 38 chars); a few use a prefix ("dune: remove unused ..."). Our four subjects use a `RExec.Flow.read_line:` style prefix.
- One-line `match ... with Some x -> ... | None -> ...` already appears in lib/gUI.ml:195; lines over 100 chars are common, so the dB.ml one-liner fits the file.
- CHANGES.md is updated by the maintainer at release ("update CHANGES"): don't touch it (C2.8).
- The end-to-end proof (bare-metal Qubes OS 4.3.2, real vchan, main vs branch, firewall ProxyVM regression) was run on tree bd97c03, which is the tree of the current PR head 2660400.

## Options
A. Keep commits as they are, new body only (`pr-keep`). Cheapest. But leaves code whose writer can't be checked from the lane host, and subjects that don't match the repository's log.
B. Write the four commits again in this lane from `main`, one fix per commit, same behaviour, each line re-derived from the cause; commit subjects in the repository's style and short bodies that say why. If every commit's tree equals the PR's, the existing proof still applies (`pr-revision`, tree unchanged).
C. Shrink: drop commit 4 (negative size only changes which exception is raised: `Failure` instead of `Invalid_argument`) and/or commit 3 (only a malformed message from dom0 reaches it). Smaller PR, but it removes fixes #83 asked for, and the tree change needs a new end-to-end run.

## Trade-offs
- A vs B: B costs one force-push for message changes; it gives a checkable writer and repository-style history. Behaviour identical.
- C: commit 4 gives a clear error at the single place all three protocols read through, instead of an exception from the stdlib; 3 lines. Commit 3 is one line. Both are already in the issue maintainers can see (#83). Dropping them saves little review time and costs a new proof run.

## Maintainers' preference (evidence)
- palainp merges small separate fix commits of exactly this kind ("String.sub expect a length...", "fix raise error ..."), one change each.
- hannesm/reynir in #45 chose to close the connection and return `Eof` on an unknown qrexec message type rather than raise. #85 question 2 asks whether `start_connection` should do the same. #85 does not ask about negative lengths: its first sentence says #84 rejects them, so commit 4 is the disposition of #83 item 1.
- C2.8: changelog is the maintainer's.

## Text
Body by prose_writer from FACTS.md: what breaks (read_line and clipboard first: those are the user-visible ones), cause and fix per commit in one sentence each, `Fixes #83`, design questions pointer to #85. Bold Testing and verification fold: 3-5 sentences, decisive before/after lines only, link the MV2 proof page. Title: unchanged unless the critic finds it unclear.

## Choice
B, unless the plan round gives evidence for C. Tests: none (repository has none).

After round 1: B. Commit 4 stays (it is #83 item 1, and #85 already says #84 handles it); the body describes it as a clear `Failure` at the one length check instead of `Invalid_argument` from `String.sub`, and says the QubesDB failure stays fatal. Trees checked identical to the tested commit bd97c03 (tree 415f0f9c) on base 9196ab92, so the live proof holds. Each commit gets `dune build @install` and `dune runtest`.
