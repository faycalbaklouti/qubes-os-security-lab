# Lane notes RESUBMIT-CODE-unman-shaker-w2

Model: claude-opus-5-5 (writer gate replaced claude-fable-5-2; family.note on aws2)
Earlier attempts 1 and 2 (15 Dec 11:55-13:08 UTC) ran no tools: every model turn ended empty. Nothing to resume.
skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-15T13:36:17Z

15 Dec 15:37 UTC: PR-37 kept code, new commit message (77d9a251, tree a01e116d); PR-38 rewritten to drop the logging cat (2020c198, tree 3ba53389). Council round 1 answered; round 2 (patch) queued for critic slots. Live runs: PR-37 on clones of fedora-42 and fedora-43-minimal (aws3 lab), PR-38 three arms (perf2bm, waiting for LOCK). First PR-38 attempt on the aws3 lab stopped before any test (management qubes could not get memory); its qubes were removed (SWAP.log NOTE END).

15 Dec 15:56 UTC, queue check: both PRs are non-security ([bug:mid]). The 14 Dec stop covers new non-security submissions (orchestrator hold reason on EXP-U14-VER-R2: 'new non-security submissions are stopped'). Revisions of already open non-security PRs are queued by the other RESUBMIT lanes (core-admin-linux-w2-251, core-agent-linux-w2b-714/716, manager-w2-485/486, core-admin-w2a-997: all open); the one held non-security revision (core-agent-linux-w2b-711) was held for missing independent shape-review verdicts, not for being non-security. So both items are queued as pr-revision, nothing new is opened, and the pacman-key/nodejs naming problem stays a tracker note (TRACKER-NOTES.md). Lesson from 711 applied: the shape round needs ship verdicts from two families outside the author's, each critic on its assigned model (council SUMMARY 'actual' column).
