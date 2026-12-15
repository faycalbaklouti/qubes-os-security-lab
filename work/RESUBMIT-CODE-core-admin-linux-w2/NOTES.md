# RESUBMIT-CODE-core-admin-linux-w2 lane notes

host aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330 (<lab-host>); lab host aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
model: Claude Opus 5.5 (anthropic/claude-opus-5-5). The lane is configured for Claude Fable 5.2; the writer gate fell back to Opus 5.5 at 2026-12-15T11:54:43Z because Fable was unavailable (lane family.note). Every assistant message of this session so far is claude-opus-5-5 (out.jsonl). So "Fable 5.2, which is you" in the brief reads as Opus 5.5 here, and council.py runs with --author anthropic/claude-opus-5-5.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T12:05:58Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md 0e0b8e30, families/agent-dom0.md 3549dd25) 2026-12-15T12:05:58Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), JUDGE-QUEUE/README.md, OPS-RESUBMIT-APPLY-REPLY/TEMPLATE-NOTES.md 2026-12-15T12:05:58Z

upstream main: 2532b67d2b53c8fd70f602c180edbab4c949d0a2 (2026-12-14, "Use admin utils wrappers for vm actions")
PR heads read from GITHUB-SNAPSHOT taken 2026-12-15T11:00:23Z and from git (pull/N/head):
- #250 c8d37420 (2 commits, base a2ff2c3b), no review, only the Codecov comment
- #251 f2ca1b27 (1 commit, base a2ff2c3b), no review, no comment; Fixes QubesOS/qubes-issues#11359 (our issue)
- #253 6b501059 (1 commit, base f2120f69), no review, only the Codecov comment; Related to QubesOS/qubes-issues#11373 (our issue)
No maintainer asked for any change on these PRs, so no reply.txt is owed for any of them.


## Session 2 (resume, 2026-12-15T13:34:08Z)
The first run (attempt-1, 11:54-13:08 UTC) stopped in the reading phase after the direct Opus 5.5 route answered "suspended for this organization until 2026-12-18T11:00:23Z"; it started no VM, lab, build or lock (checked aws3, aws4, perf2bm, perf3bm SWAP.log and the queue at 13:32 UTC).
model: this session runs on Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic); the writer gate chose Opus 5.5 again at 13:30:44Z because Fable was unavailable (family.note).
skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T13:33:47Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md 0e0b8e30, families/agent-dom0.md 3549dd25) 2026-12-15T13:33:47Z
also read again: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, OPS-RESUBMIT-APPLY-REPLY/TEMPLATE-NOTES.md 2026-12-15T13:33:47Z
GITHUB-SNAPSHOT taken_at 2026-12-15T13:08:50Z: #250 updated 2026-12-12T13:59:39Z, #251 2026-12-12T17:27:36Z, #253 2026-12-12T13:50:56Z (no change since the first run's read)

## Session 2 record (15 Dec, 13:30-15:15 UTC, Claude Opus 5.5)
- Commits: the git skill's default asks for a Co-authored-by: sisyphus-dev-ai trailer; the user's 14 Dec rule (C5.3) forbids it, so no commit of this lane carries one. Identity faycalbaklouti noreply set in the scratch clone's config; nothing signed (the judge signs).
- CI image for checks: Fedora 45 with the packages and astroid patches of the shared .lint job plus the mypy and test jobs' packages (removed at the end). main 2532b67: black, pylint 10.00/10, mypy clean, 45 tests pass.
- #251: owner = the cmdline hook qubes-pciback.sh, the only reader of rd.qubes.hide_pci. C3.7 count: option read with getarg in 1 place on base, with getargs in 1 place on head. Tree kept (5ba87bf2); message-only commit 32b4331d. style-check commit-msg 0/0, shape 0/0. No-hostonly dracut-103-4.fc41 harness, three arms (stock, PR, revert). Council RCALW2-251: round 1 plan incomplete (Astra only, 1 blocking point answered by the harness); round 2 shape clean (Astra ship, Neon ship, Carbon not done). release4.3 cherry-pick clean (261db2e). Proof README style-check --kind issue: 0 FAIL; its one WARN is the long Models used line, which follows the fixed trailer form of every published proof.
- #253: withdraw. Council RCALW2-253 round 1 clean (Astra and Neon both chose withdrawal). Attribution record: commit 6b501059 mostly by Gemini 4 Carbon. GitHub API rate-limited (15 Dec 14:50 UTC); the qubes-issues search for "gntalloc" used the web page, where titles and numbers were not visible.
- #250: stopped as duplicate work: lane RESUBMIT-CODE-core-admin-linux revises #250 at the orchestrator's request (its PLAN.md 11:45 UTC, council RESUBMIT-CODE-core-admin-linux-250 rounds 1-2, perf2bm runs from 11:55 UTC). This lane's council RCALW2-250 round 1 (plan) is incomplete (Astra only). The option-B prototype (tree 5a1a4647 on main) was local scratch, never queued, now deleted. Handover: PR-250/HANDOVER.md and PR-250/feeds/ (real dnf5 and apt upgrade feeds; counts only, measured in containers on a build host with KSM on).
- Lab use: no VM, qube, lock or dom0 package change on any host; only podman containers with --rm on aws2. Checked at 15:10 UTC: no entry of this lane in the SWAP.log of perf2bm or perf3bm, no files in their /var/tmp.
