# Whonix/kloak#60: decision

Decision: rewrite (code changed, one commit), kind `pr-revision`.

## State read (16 Dec 2026)

- PR head 2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4, base master bf7ab35 (still upstream
  master on 16 Dec), one commit, +11/-0 in `usr/libexec/kloak/find_wl_compositor`.
- No reviews, no comments, no labels (GitHub snapshot taken 2026-12-16T05:11:57Z).
- No earlier rework: no held, done or queued item for #60 in JUDGE-QUEUE. Issue #59 has a
  held issue-edit (RESUBMIT-V3-ISSUES-other-5-kloak-59) that links #60's proof page.

## Why rewrite

1. Authorship: RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB) records the patch step as
   unknown: "the original commit was written by an unrecorded session". Code without a
   readable Claude transcript is written again in this lane.
2. Owner: `scan()` already filters its candidates in two places, the
   `xdg_runtime_dir_set` loop (skips empty or undecodable values) and the
   `wayland_socket_list` loop (`startswith("wayland-")`). The old patch added a third
   place after selection that aborts the whole scan. Tightening the two existing filters
   puts the check where the state is collected, follows the file's skip-silently idiom,
   and lets the scan go on to a usable socket.
3. Size: the new diff is smaller (shortstat before 11 insertions; after, see SUMMARY.md).

## Tests

kloak keeps no tests in its repository ("Tests ... live in the AI-maintained dist-ai repo,
not here", AGENTS.md at bf7ab35). The PR stays one fix commit; there is no test commit to
split. The pattern checks and end-to-end runs live on the proof page and exercise the
installed scanner.

## Reused material

- The 12 Dec end-to-end harness `kloak-e2e.sh` (lane L5-e2e-whonix, Claude Opus 5.5 and
  Gemini 4 Carbon per attribution.json) is reused as a test script only; no code from it
  goes into the patch. It is extended with a mixed run (council round 1, point 2).
- The old proof (tree of 2c0d2db6) no longer matches the new tree, so the runs are redone.
