# PLAN: QubesOS/qubes-issues#11373 (in-place edit of our open issue)

Problem: when the clock qube accepts a `qubes.GetDate` request and never answers, dom0 keeps one `qrexec-client` per request with no timeout, even after the calling qube gives up; any qube may call the service. Each such connection also holds dom0 grant pages (33 of a 1024-page default, per QubesOS/qubes-core-admin-linux#253), but running out of them was never tested. The current body states the exhaustion as fact in the title and summary, its steps are not pasteable ("Stall qubes.GetDate in clockvm"), Expected prescribes the fix, and it folds a long bare-metal log with lab qube names.

Fixes: QubesOS/qubes-core-admin#1016 (timeout for the wait) and QubesOS/qubes-core-admin-linux#253 (raises the grant-page limit), both open. A run of pasteable steps on stock Qubes OS 4.3.2 (15 Dec, earlier rework, never published) shows 5 connections left 60 s after five requests timed out; I publish that folder through this lane.

## Options
1. Pointer issue: six headings; the 15 Dec steps as run; Actual with the two `pgrep -fc` lines; Additional information with the cause permalink (qubes.GetDate L42-L50 at v4.3.53), the two PRs, the grant-page estimate marked as untested with #253 as its source, and the proof link. No fold.
2. As 1 plus one fold with the 15 Dec run log (it has no lab names).
3. Keep the bare-metal table and fold from the current body.

## Trade-offs
- 1: shortest; the log is one click away.
- 2: D3.7 wants one fold with the observed trace for a live result; the log is short and clean, and it shows the `exit=124` lines and process ages that the visible text summarizes.
- 3: lab names in a verbatim trace, numbers from a lock version of #1016 that may change.

## Maintainers' preference (evidence)
- ben, 12 Dec: the PR carries the explanation; the issue stays short.
- D3.6: Expected is an observation, not the fix design.
- PR #1016 may still change (an earlier rework noted the lock may be dropped), so the body says only that #1016 adds a timeout.

Choice (before round 1): option 2. Title changes, because exhaustion was not shown: `dom0 keeps a connection open for every clock request the clock qube never answers [bug:mid]`. Tag unchanged.

## Decision after round 1 (Claude Opus 5.5, 16 Dec)

Option 2 with a selective fold (timeout and process-age lines). "processes", not "connections". #253 is related work, not the fix. Grant pages appear in one untested-consequence sentence, without arithmetic. Title: `Time requests that the clock qube never answers leave processes running in dom0 [bug:mid]`.
Round 1 (GPT 6.3 Astra) and its answers: /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373/round-1/RESPONSES.md
