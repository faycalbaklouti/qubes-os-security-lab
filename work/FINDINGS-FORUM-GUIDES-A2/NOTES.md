# FINDINGS-FORUM-GUIDES-A2 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-16T15:15:45Z
model: anthropic/claude-fable-5-1 (writer gate switched this lane from fable-5-2 to fable-5-1 at start; family.note)

- 2026-12-16T15:15:45Z lab host aws (and e2e1) unreachable over ssh from aws2 (TCP connect timeout). Sources taken from the tracker's
  work/ mirror (commit 043a9c61, taken 14:40Z): work/EXP-U30 (SUMMARY.md, findings.json, finding-0N/report.md,
  covered-clean.md, lab scripts, interactive-checks.txt). The mirror has no .log files for EXP-U30, so raw logs are
  still needed from aws; monitor mon_66PV9VBSY50QFY63 wakes me when ssh aws answers.
- FINDINGS-FORUM-GUIDES (stranded on lanes4) left only a STATUS file in the mirror: nothing to build on; no queue items.
- Tracker clone: https://github.com/faycalbaklouti/qubes-os-security-lab at 1229df25 (15:00:47Z), cloned over https
  because ssh://aws is down; BASE.txt records that. Will compare with the aws checkout once reachable.

- 2026-12-16T15:35:52Z Drafts written: docs/audits/forum-guides-dom0-xen-qrexec-2026-12-13.md and four proof READMEs
  (forum__18987__nvidia-driver-rpmfusion-dom0-install, forum__20126__salt-sys-backup-firewall-xml,
  forum__9515__cuda-stubdomain-patch-r41, forum__guides__top10-dom0-xen-policy-checks). Decision: no advisory page,
  none of the three findings is sec (01 documentation gap, reader runs the privileged step; 02 no attacker, guide method;
  03 availability only). Tags bug:mid / bug:low / bug:low, reasons on the audit page.
- style-check --kind issue: 0 FAIL 0 WARN on all five after revision (dnf5 version written as "version <version>" so the
  IP detector skips it; "nested lab" replaced by "lab virtual machine"). render_md --check: 0 errors; WARN long table
  rows (>400 chars) in two tables, kept.
- Scripts and small outputs copied from the mirror into the proof folders through the scrub function (see SUMMARY.md).
  Raw .log files still missing: the tracker ignores *.log outside proofs/, so the mirror has none; they must come
  from aws (lane dir EXP-U30 on the lab host).
- Council round 1 (prose, author anthropic/claude-fable-5-1) started in the background on the five drafts
  (council-in/*.md, context: EXP-U30 SUMMARY.md, findings.json, covered-clean.md). Monitors: aws reachability
  (mon_66PV9VBSY50QFY63), council done (mon_FMT7MSDWZZ1AC4QH).

- 2026-12-16T17:09:48Z session resumed (attempt 2). skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-16T17:09:48Z. aws reachable again (host rebuilt today, up 23 min at 17:08Z); EXP-U30 lane dir on aws has no .log files and no copy exists on aws, aws2 or in tracker history; lab was on aws3 (unreachable, destroyed 13 Dec). Council round 1 of attempt 1 finished only audit-notes (cut+reader) and the proof-18987 cut; must be re-run.
- 2026-12-16T17:20:23Z pages rewritten (audit notes + 4 proof READMEs): results now quoted from the finding lane's 13 Dec reports, Records tables list only files present, log loss stated. Model route: the session fell back from anthropic/claude-fable-5-1 to ai-gateway-anthropic/claude-fable-5-1 (same model, other route) during the 18987 README write; pages name Claude Fable 5.1.
- 2026-12-16T17:50:40Z council round 1 clean (critic+reader openai/gpt-6.3-astra on all five pages); author's pass applied over the cut texts (facts restored, reader points answered); links into work/EXP-U30 removed again because style-check FAILs on the lane ID in the path; final style-check 0 FAIL 0 WARN, render --check 0 errors, docs.patch applies cleanly on BASE (30 files, verified in a scratch worktree). Deliverable copied to the lane dir on aws; STATUS written last; tracker clone deleted.
