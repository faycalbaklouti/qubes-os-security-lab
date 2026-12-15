RESUBMIT-ISSUES-qi-3 lane notes

host that runs the agent: aws2 (<lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330); lane dir on the lab host (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725)
skills loaded: qubes-description-quality (SKILL.md, references issues-qubes, templates, security-writing, examples, linguistics, tools/README), clear-human-communication, qubes-submission-council 2026-12-14T19:46:34Z

WORKING: RESUBMIT-ISSUES-qi-3 - drafts (20:10 to 20:55 UTC)
Inputs read: GITHUB-SNAPSHOT (taken_at 2026-12-14T19:17:46Z) for the eight issues and their linked PRs, RESUBMIT-ATTRIB/attribution.json, SEC-KIND-XFAM/final (kind changes for 11363, 11364, 11372), RESUBMIT-20261214/ACTIONS.md, the proof folders and traces in the tracker checkout, the JUDGE-QUEUE items for these issues.
No issue is skipped: none has a maintainer dispute of the finding without a decision. #11364: two community members asked why executing is wrong, the QWT maintainer (omeg) steers the fix on the PR. #11365: unman and marmarek converged on "must not run at the same time", which is the issue's Expected behavior.
Quoted text: only #11364 has a quoted body sentence (Atrate quoted the first half of Expected behavior); it stays word for word. On #11365 unman quotes only the term "static IP", which he asked to replace.
New runs by this lane (Claude Fable 5.2), main lab dom0 through the lab host's shared mux route (the lane key of this aws2 host is not authorised on the lab dom0s; ssh aws3/e2e1/perf hosts refused or timed out): boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7, Qubes OS 4.3.2, stock qubes-core-dom0 4.3.53-1 (rpm -V: only the mode of /var/run/qubes), dom0 KSM off, host KSM on.
- #11371 steps as written (named disposables, two cases), 20:23 UTC, qubes never started, removed, 0 left.
- #11365 steps as written (qube and clone with one manually set IP), 20:24 to 20:25 UTC, both qubes shut down and removed, 0 left.
  A first attempt stopped after the versions (qvm-run read the script from stdin); nothing had been created.
Logs captured on the lab host without a terminal: proof-for-publish/QubesOS__qubes-issues__11365-same-ip-firewall/ and proof-for-publish/QubesOS__qubes-issues__11371-disposable-tags/ (README.md by Claude Fable 5.2, run.log, steps.sh).
Folds: one per issue with the run without the fix; lab qube names replaced by role names, cuts marked, each substitution declared in the text. #11369 (feature template) has no fold.
style-check --kind issue: all eight exit 0. WARNs left: S6 on the Models used line of every body (one-line disclosure format); title prefix on #11366 and #11368 (titles unchanged: the brief allows a title change only with a kind change).
Council: prose rounds with PLAN.md as context (the brief names prose rounds; critics are asked to choose the plan option in the same round).
WORKING: RESUBMIT-ISSUES-qi-3 - council round 1

RESUME 2026-12-15 (session on claude-opus-5-5; the writer gate replaced Fable 5.2 at 11:14 UTC)
skills loaded: qubes-description-quality (SKILL.md, references templates, issues-qubes, security-writing, tools/README), clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections 3-4) 2026-12-15T11:17:37Z
State found: round-1 council and RESPONSES.md done for all eight (written 21:46-22:11 UTC by Claude Fable 5.2); attempt 1 ended on a full disk at 22:11; round 2 not run.

2026-12-15T14:13:48Z (Claude Opus 5.5) Resumed after the kernel restart. Checked: no lab qubes or policy files left from the earlier runs (dom0 boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7, 11:30 UTC), no listener on the lab host. Earlier proof runs (11365 run and workaround, 11366, 11371, 11372 attempt) were issued by Claude Fable 5.2 (attempt-1 transcript).
Decisions: no title changes (the three kind-tag retitles are live since 14 Dec 21:05 UTC; round-1 title proposals kept as title.proposed-round1.txt for SUMMARY.md); model lines use "unknown" as the brief says; review entries name critics that actually answered (round 1: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, all as themselves; 11366 only the first two).
11369 body rewritten from EXP-U57's re-check (performance preset refuted, Xen 4.22 has no lazy FPU); PROOF_URL = /srv/qubes-lab/runs/completion-20261212/EXP-U57/proof-for-publish/QubesOS__qubes-issues__11369-recheck/.
style-check --kind issue: all eight exit 0; WARNs left: S6 on the one-line Models used line (all eight), title prefix on 11366 and 11368 (titles not part of this edit).
WORKING: RESUBMIT-ISSUES-qi-3 - council round 2 (author anthropic/claude-opus-5-5, work/run_council2.sh)

2026-12-15T15:10:55Z (Claude Opus 5.5) Council pool now: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon (Fable reserved for writing; CRITIC_TIMEOUT 900 s). With author Claude Opus 5.5 the critics are GPT, Neon, Carbon.
11366: round 2 blocking (GPT 3, Neon 2; Carbon timed out). Answered in council/RESUBMIT-ISSUES-qi-3-11366/round-2/RESPONSES.md, body revised; round 3 running. Review entry now "GPT 6.3 Astra and Gemini 4 Neon".
11363, 11364, 11365, 11368, 11372: their round-2 councils had not started a critic (slot limit); stopped, link labels and fold notes improved as #11366's critics asked, round 2 restarted.
11369, 11371: round 2 running on the texts of 13:4x UTC.
WARN notes: W11 on #11366 step 1 (template and two qube names the reader types).
