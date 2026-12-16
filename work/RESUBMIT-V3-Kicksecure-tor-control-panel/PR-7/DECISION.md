# Kicksecure/tor-control-panel#7: decision

Decision (2026-12-16T05:51Z, Claude Opus 5.5): **stop, duplicate of an earlier open PR.** No rewrite, no commit split, no body, no queue item.

Duplicate of https://github.com/org-ai-assisted/tor-control-panel/pull/18

## What PR #7 does (head 7d03d4939c58025b560c9d8c13d405c05b858ff0, base master 1c65cc0f, read 2026-12-16T05:51Z)

One commit, 2 files, +13/-1:
1. `tcp-write-torrc`: drop the `--` that makes `unicode-show` fail on every call; exit 1 when `unicode-show` or `tcp-validate-torrc` fails, before the file is moved into place.
2. `tcpl_parse_torrc()`: accept a `ClientTransportPlugin` line only when its command equals `tcpl_bridge_transport_dict[transport]`.
No comments, no reviews, no labels. Kicksecure master is still at the PR's base 1c65cc0f.

## Why it stops

Kicksecure/tor-control-panel takes its development from org-ai-assisted/tor-control-panel (Patrick Schleizer merges `org-ai-assisted/master` into Kicksecure master, e.g. "Merge remote-tracking branch 'refs/remotes/org-ai-assisted/master'" in the Kicksecure log; the Qt6 rewrite came that way through org-ai-assisted#4, merged 2026-11-10).

org-ai-assisted/tor-control-panel#18 "Harden torrc write path with structured IPC" (branch `ai`, head 9852b1e, opened 2026-11-28T17:10:48Z by assisted-by-ai, open, mergeable "clean") fixes all three symptoms of PR #7, two weeks before PR #7 was opened (2026-12-12T04:30:11Z):

| PR #7 symptom | Fixed in #18 by |
|---|---|
| `unicode-show --` fails on every call | e8c7318 "Make tcp-write-torrc source-able; fix unicode-show call" (drops the `--`) |
| a failed check doesn't stop the install | `tcp_generate_and_install_torrc()` returns 1 before `mv` on generator rejection or a failed `unicode-show` (evidence/ai-write-torrc-27-70.txt, lines 20-33) |
| any `ClientTransportPlugin` command is accepted | 2d89a86 "Generate torrc privileged-side from structured input": root builds the torrc from a JSON payload and takes the exec path from the transport table; `tcpl_parse_torrc()` also pins the command ("Unexpected ClientTransportPlugin command for transport ...") |

#18 is also the more general fix (C1.4): the client no longer sends torrc text across the privilege boundary at all, so PR #7's parser check becomes a second line of defence that #18 already carries. The package's CI (`consumer-dist-ai-tests.yml`, suites in org-ai-assisted/dist-ai `usr/share/tor-control-panel-tests/`) is written for #18's design: `test_write_torrc_install.py` drives `tcp_generate_and_install_torrc` and `tcp-generate-torrc`, which don't exist on Kicksecure master or on PR #7. A revision of PR #7 in the same files would conflict with #18 when the maintainers merge it, which is the maintenance burden C0.6 and C1.4 rule out.

Rules applied: the lane brief ("If ours, or anyone's open PR, already covers it, stop that item: write `duplicate of <link>`"), AGENTS.md "No duplicate submission of any kind", qubes-code-quality C0.6 (no downstream fix for something being upstreamed) and C1.4.

## Other checks done before stopping

- Patch attribution (RESUBMIT-ATTRIB/attribution.json, item 163): Claude Opus 5.5 wrote 6 of the 9 distinct added lines (session ses_d97be970effeOy4BpSLUpk6k9k); the commit was made in a Gemini 4 Neon session (ses_da7909c37ffe5Dsrj3QQ4YhLsW), and the other 3 lines have no recorded author. A revision would have had to be rewritten in this lane; moot now.
- Kind: SEC-KIND-XFAM (Claude Opus 5.5, 14 Dec) kept [bug:low]; non-security submissions are stopped (user, 14 Dec), which also argues against new work here.
- Issue Kicksecure/tor-control-panel#6 (ours, same bugs) is covered by #18 too. Another lane holds an item for it (JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-tor-control-panel-6.json); that lane or the orchestrator should see this note.

## Recommendation for the orchestrator (not queued: a public action outside this lane's brief)

Withdraw Kicksecure/tor-control-panel#7 (and close #6) with one short comment saying org-ai-assisted/tor-control-panel#18 already fixes the same three problems with a more general design, so ours isn't needed. That is the user's or orchestrator's call; this lane queued nothing.
