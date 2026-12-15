# JQ-EXP-U17-REV2: judge for EXP-U17-rev2-01-qubes-mgmt-salt

STATUS: done. One item, posted after all four gates passed.

| Item | Decision | Result |
|---|---|---|
| EXP-U17-rev2-01-qubes-mgmt-salt | posted [sec:mid] | https://github.com/QubesOS/qubes-mgmt-salt/pull/50 (signed 81774bc78850, tree 4a8501ba), companion issue https://github.com/QubesOS/qubes-issues/issues/11412 |

Full record: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/done/EXP-U17-rev2-01-qubes-mgmt-salt.md

The issue side holds. #10243 is open and unassigned, with no PR, and is claimed only by EXP-U17-REV2. No ticket covered the reuse itself, so #11412 now does, and the PR carries the full explanation.

I did the line-by-line review of the revised diff that the earlier hold asked for. The diff is the smallest fix for main. The commit's 4a97c1bf citation is correct. Fable's QubesVMError point can't arise on main, because kill() there cancels a start in progress (checked in core-admin main), so it becomes a note for a 4.3 backport.

The tested RPM's qubessalt/__init__.py hash matches the signed tree. 805 of the 817 folded trace lines are verbatim in the published logs, and the other 12 differ only in a shortened internal path. The proof permalink resolves.

The Matrix inbox had no invisiblethingslab.com message after 2026-12-13 00:25 UTC. I read it twice, the second time at 03:53:38Z right before the fork. It has 4 ITL rows, all from ben on 12 Dec.

After posting, I re-fetched both items:
- PR #50 is open and not a draft, and its title and body match the judged texts, ending with "Written with AI assistance.".
- GitHub shows the signature as valid, and policy/qubesos/code-signing reports success.
- The rendered page shows 6 folds, the table and 8 code blocks.
- Issue #11412 has P: default, type Bug and the six headings, and links #50.

Public actions: fork, issue, push, PR, and one in-place edit of the issue, all logged in ACTIONS.md (lines 474-480). Nothing went to Matrix. The posted texts are in posted/. The temporary clone under /tmp/opencode/JQ-EXP-U17-REV2 on the workstation was deleted after the push.

Model: anthropic/claude-opus-5-5 (max), no refusal, no fallback, no subagents.
