# EXP-U17-rev-02-qubes-core-qrexec: held

Judge: JQ-EXP-U17-rev, the independent maintainer-view, clarity and priority judge, running on Claude Opus 5.5. I wrote none of the lane's texts or code. Record written 2026-12-13T03:53Z.

Planned title: "policy: restrict ValidateParser includes in overrides to policy_path [bug:low]". Commit 2148ad7ff66428a5c7e8fe6dd71a64521836cf33 (unsigned; tree 216dfb255e65; parent upstream main af105736920a), planned branch fix/validateparser-override-includes. Nothing was pushed, opened or posted, so there was nothing to log. The planned companion issue should not be opened either.

## Decision

Held. The revised patch still doesn't do what its commit message says. As a non-security hardening change found by code analysis, it has no user report, so rule 7g keeps it in the tracker even after a fix.

## Failed gates

- Gate 2, second-family review of the patch. The Fable code review ran on anthropic/claude-fable-5-2 with no fallback (/srv/qubes-lab/runs/completion-20261212/EXP-U17-fablecr/SUMMARY.md, "Diff 2"). Its verdict on 2148ad7f is "Needs changes". The new check applies only to include lines inside a file this request replaces (`if filepath not in self.overrides: return`). Two requests get around it. First, policy.include.Replace writes a new include file that nothing references yet, so it isn't parsed. Then policy.Replace writes a policy file that includes it. The nested include now comes from disk, so it isn't checked, and the validator opens and parses the outside file just as on main. In Fable's scratch probe, cases B and C behave the same on main and on the patch.
- Gate 2, regressions and message accuracy. A dom0 admin's policy file that already contains an outside !include or !include-dir can no longer be saved through PolicyAdmin, not even unchanged (Fable case F1, seen at the PolicyAdmin level; the dom0 tools were not run). The commit message doesn't mention this, and the lane's dom0 regression only covered saving other files (F2). The message's recursion claim is only half true: a policy file that includes itself still ends in RecursionError (case D). And "parser errors containing tokens" should read "can contain".
- Gate 1, rule 7g. The item is [bug:low] defense-in-depth hardening found by code analysis, with no open user report. My searches of qubes-issues found none ("policy.Replace include" and "ValidateParser" return only unrelated issues). The previous judge found that the nearest user issue, #9912 (policy editor validation of include files), is marked "S: in progress" by someone else.

## Evidence

- Fable's probe results (EXP-U17-fablecr/probes/probe_f02.py, probe_f02.out; rerun steps at the end of Fable's SUMMARY.md):

| Case | main af105736 | patched 2148ad7f |
|---|---|---|
| A. One request; policy file includes an outside file | outside file parsed | refused |
| B. Include file first, then a policy file including it | outside file parsed | outside file parsed |
| C. Like B with !include-dir of an outside directory | outside file parsed | outside file parsed |
| D. One request; policy file includes itself | RecursionError | RecursionError |
| E. One request; !include-dir . | RecursionError | refused |
| F1. File with an outside include saved again unchanged | accepted | refused |
| F2. Another file saved while F1's file exists | accepted | accepted |

- The shipped default policy grants policy.include.Replace and policy.Replace through the same include file (policy.d/90-admin-policy-default.policy lines 22-23, include/admin-policy-rwx). A caller who gets these services through that file has both, so route B needs no extra permission.
- The lane's live runs (EXP-U17-rev/logs/f02-before.txt, f02-after.txt, f02-dom0-regression.txt) and the two new unit tests cover only the one-request forms. That's why they pass.
- Security rating: the second review (EXP-U17-sec2, google/gemini-4-neon after Fable declined) removed the security rating. Fable did not rate security. I agree with [bug:low]: no default or common setup delegates policy.Replace or policy.include.Replace to a qube, and the only shipped delegation already grants full control over policy. The planned title carries [bug:low], so no security claim was going to be made.
- Pacing: we already have 5 open PRs in QubesOS/qubes-core-qrexec (#256, #257, #259, #261, #262; #258 and #260 are closed). None was opened in the last 24 hours, so the 24-hour spacing alone would not block it. A sixth, low-priority hardening PR would still add review load in a repo where marmarek defers low-priority PRs.

## Priority call

[bug:low] would stay right after a revision: hardening with no demonstrated security impact in any default or common configuration.

## Matrix inbox (gate 4)

Read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl twice: at about 03:47Z, and again at 03:55:45Z right before filing this record. Both times it had 10 rows, the newest from 2026-12-13 00:25:23 UTC. 4 are from invisiblethingslab.com accounts, all @ben, on 2026-12-12 at 15:29Z and 17:58Z (each logged twice). None is after 2026-12-13 00:25 UTC, so there is no stop, pause or slow-down request. The inbox did not cause this hold.

## What would unblock it

1. A revision that follows Fable's (d):
   - Close the two-request route: check include lines in any file loaded below an override, not only in the override itself. Fable's prototype (about 20 added lines, a depth counter around load_policy_file and load_policy_file_service, in EXP-U17-fablecr/probes/proto-vs-patched.diff) refuses B and C and keeps F2. It passed the 12 patched admin tests in a scratch harness only.
   - Decide F1 on purpose: either say in the message that a file with an outside include can no longer be saved through the policy API, or apply the check only to callers other than dom0 (the service reads QREXEC_REMOTE_DOMAIN).
   - Drop the recursion sentence or handle self-includes too, and write "can contain".
   - Add unit tests for B, C, D and F1, then re-run the live before/after and the dom0 tool regression, including re-saving a file that has an outside include.
2. Then, before any PR: a user report of the problem or a maintainer asking for it (rule 7g, marmarek on qubes-devel). Until then it stays in the tracker as hardening, where the tracker index already labels it [bug:low].
