# DOCS-PROOFS-05 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-14T20:02Z

## Facts verified for the rewrite (sources in brackets)

- Base commit 57913c40797a55051cc127772b5e4c481f65f2d8. Snapshot taken 2026-12-14T19:17:46Z. submissions.md as of 2026-12-14 17:48 UTC.
- All numbered PRs are OPEN with the README's tested head still the PR head [snapshot]: agent-linux 705 64d6fd7d, 707 584cd300, 709 594b7e6f, 710 a70960a7, 711 672cdac4, 712 ba4c3a6e (title now [sec:high]); agent-windows 19 4a00bf6d (+ windows-utils#11 69793a08), 20 5c563688 (approved by omeg 10 Dec), 21 c37142d9; qrexec 256 0bc12b62, 257 3f4e0451, 259 5bd47686, 261 2e2737bf, 262 b63afa9a; qubesdb 88 d6b5e283.
- agent-linux#706: CLOSED, not merged; we closed it 2026-12-12 20:18 UTC with comment https://github.com/QubesOS/qubes-core-agent-linux/pull/706#issuecomment-7659115437 [docs/submissions.md Closed section; ops/completion-2026-12-12/ACTIONS.md line 404].
- agent-linux#714 "firewall: match IPv6 protocol with meta l4proto [bug:low]", opened 2026-12-12T15:26:39Z, open, head 0392af3d18f251f41b12b4a0ad4bf0bc27465ed8, body links the ipv6-nexthdr-padn README [snapshot; held/L1b-i2-ipv6-l4proto.md: the i2-l4proto branch was not opened, duplicate of #714]. Advisory 24 itself now carries the CAP_NET_RAW correction (12 Dec) [advisories/02-.../24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md line 3].
- agent-linux#715 "qubes-open: refuse to open desktop entries [bug:mid]", opened 2026-12-12T18:19:09Z, open, head eb8df40478e1cab2900d419b6b7c37721b790e3f, one commit from fix01-main.patch [snapshot; done/EXP-U12-ver-qubes-open-desktop.md].
- qubes-issues#11405 file-sender symlinks, opened 2026-12-12T16:46:49Z, open, [bug:low] [snapshot; done note]. Log shows link-to-parent: "sender still running after 15 s (pid ...); stopped by the test"; nothing about path length limits.
- qrexec#263 "policy: pass the resolved target to the RemoteVM transport [sec:mid]", opened 2026-12-14T04:15:31Z, open, signed commit b545286fe3f64a9dad974052978e140a6c5be442, same tree 750bede58f66cdd538d2f75e1253fad1f9c75e03 as tested commit 96ed0514 [snapshot; done/ADV20-REMOTEVM-10914-pr.md]. A second record of 14 Dec exists: proofs/QubesOS__qubes-core-qrexec__263/README.md.
- #9582 patch (33e5bd82): NOT sent. Review of 13 Dec: in foreign mode it drops the resolver from /etc/resolv.conf whenever a per-link DNS exists, which changes the servers for setups that take their resolver from /etc/resolv.conf (the Tailscale case of upstream commit 59736122); checked with a model of get_dns_resolved(), not live; the record has no run for such setups; the runs show DNS outages, not leaks [held/IF5-9582-pr.md].
- ValidateParser patch (2148ad7f): NOT sent. Code review of 13 Dec: the check covers only include lines in the file a request replaces; an include file written first and then a policy file that includes it still gets the outside file parsed (scratch probe, cases B and C same as main); a policy file that already has an outside include can no longer be saved unchanged (F1); a file that includes itself still ends in RecursionError [held/EXP-U17-rev-02-qubes-core-qrexec.md].
- forwarding-waits-for-firewall: not sent; rated [bug:low], stays in the tracker [held/EXP-U27-ver-forwarding-waits-for-firewall-pr.md, 2026-12-14T17:57Z].
- agent-windows#21: omeg, 2026-12-14T17:14:49Z, https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649: keep opening documents with system handlers from an approved list; files without an approved handler open in a default text editor ("we can use the current PR version for that") [snapshot].
- 261 README cites swaplog/qrexec-qrexec-261-f41.log, which is not in the folder; swaplog-qrexec-261.log and run.log hold both daemon hashes. 88 README cites swaplog-*.log; the folder has swaplog.log. 19 README's build-all.ps1 and variants.txt are in the #20 folder. ipv6-meta-l4proto names a patch file that is not in its folder.
- No tracker page outside ops/ links an anchor in these 26 files; upstream bodies link them at commit permalinks without anchors.

## Models that ran the tests (lane records on the lab host)

- 9582 record: Gemini 4 Carbon. assume-yes and ValidateParser: Gemini 4 Neon (verification), Claude Opus 5.5 (patch, builds, first live setup of the revision), Gemini 4 Neon (completion). forwarding: Claude Fable 5.2 (verification run), finding by Claude Opus 5.5. remotevm: Claude Fable 5.2. file-sender: finding by Claude Fable 5.2, verification by Gemini 4 Carbon.
- No model named in the run records: agent-linux 705-711 and 707, 712, both IPv6 records, qopen, qubes-open, agent-windows 19-21, qrexec 256-262, qubesdb 88.

## Checker rules (style-check --kind issue) that shape the text

FAIL: no last line `Models used: ... .`; model names elsewhere; `e2e-x-y` qube names, AWS (matches a host-name rule), "three-arm", lane IDs; a sentence with "nested ... lab" without a timing word; KSM without a timing or memory word in the sentence or anywhere in the prose; public IPv4; bold-label list items; em dashes; emoji; a fold without summary.
WARN: sentences over 35 words, semicolons, two parentheticals in a sentence, three code identifiers in a sentence, a first sentence that names code.

## Council round 1 (plan): blocking, 11 points, all accepted; see council round-1/RESPONSES.md and PLAN.md revision. Decisions: glossary terms (net qube, app qube, interface qube), ALL_CAPS placeholders, suffix mapping for log names, 257/262 sketches take placeholders, forwarding keeps headings 'What is tested' and 'Versions', model line from records + 'Written with AI assistance.' last, sec grounds first on 712 and remotevm (--sec), embed win 20/21 screenshots after visual check, CHANGES.md allow-list for council.

## 26 pages rewritten; checks: style-check 0 FAIL, render --check clean; council round 2 (prose) started. Files: docs.patch, CHANGES.md, CONTEXT.md in /srv/lanes/DOCS-PROOFS-05. Real PNGs copied into the clone for rendering (6 files) must be restored with git checkout before finishing.

## Resumed 2026-12-14T23:02Z after a declined turn (refusal fallback to Claude Opus 5.5)

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (sections 0-7), references doc-style and security-writing 2026-12-14T23:02Z

- Round 2 answered in /srv/lanes/council/DOCS-PROOFS-05/round-2/RESPONSES.md; revision written by Claude Opus 5.5; CHANGES.md has a section for it; CONTEXT.md rewritten for round 3.
- Snapshot facts used: #20, #21, #715 are [sec:mid] (grounds copied from their PR bodies); #262 [bug:mid]; qubesdb#89 open PR; qubes-issues#11350 comment 7585578905 (marmarek, community templates not under security support).
- Default policy checked in qubes-core-admin 90-default.policy (repo HEAD 2f4ebb5d, file last changed 4b5ce64f): qubes.OpenInVM/OpenURL @anyvm @dispvm allow, @anyvm @anyvm ask; policy.RegisterArgument deny for all. QSB-099 for the U2F exception.
- Model records: 9582 review by JQ-IF5 on Opus 5.5; assume-yes fix.patch (md5 0c8c6e01) is the EXP-U17-ver proof file, lane on Gemini 4 Neon, from an EXP-U17 draft (md5 67c890c6) whose model is not recorded.
- Checker FAILs left on purpose: link targets to existing files/folders (712 two logs, ipv6-meta-l4proto part-B log, RemoteVM logs/three-arm-sequence/ x3). Brief exempts verbatim content; files can't be renamed.
- Real PNGs restored to LFS pointers before docs.patch (copies in lfs/).

## Resumed 2026-12-15T09:54Z on claude-fable-5-1 (writer gate: Fable 5.2 constrained)

skills loaded: qubes-description-quality (with references doc-style, security-writing), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-15T09:54Z

## Resumed 2026-12-15T10:39Z on claude-opus-5-5 (writer gate moved from Fable 5.2 at 10:36Z; attempt 3 on Fable 5.1 only fast-forwarded the clone to d0a473e9, then 503 errors)

skills loaded: qubes-description-quality (with references doc-style, security-writing), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-15T10:39Z

### Session of 15 Dec (Claude Opus 5.5; from 11:2x UTC through the ai-gateway route of the same model)

- Attempt 3 (Fable 5.1) made no page edits: it fast-forwarded the clone to d0a473e9 and rewrote docs.patch, then 503 errors. Attempt 1 made the first fixes after round 3 (9582, forwarding, long path, 261) on Claude Opus 5.5 (transcript: those edits at ~23:10Z on 14 Dec, model claude-opus-5-5). Attempt 1 README edits overall: 96 by Opus 5.5, 62 by Fable 5.2.
- Snapshot taken 2026-12-15T09:56:31Z: all PR heads unchanged (705 64d6fd7d, 707 584cd300, 709 594b7e6f, 710 a70960a7, 711 672cdac4, 712 ba4c3a6e, 714 0392af3d, 715 eb8df404, win 19 4a00bf6d, 20 5c563688, 21 c37142d9, utils 11 69793a08, qrexec 256 0bc12b62, 257 3f4e0451, 259 5bd47686, 261 2e2737bf, 262 b63afa9a, 263 b545286f, qubesdb 88 d6b5e283, 89 26bc7ef9); 706 closed; qubes-issues#11405 open (P: minor). Queued revisions of 711, 714, 715 and qrexec#263 not posted. SEC-KIND-XFAM verdicts: 715, win 20, 21 sec:mid applied; 711 stays bug:mid; 714 held (CAP_NET_RAW sentence too broad).
- Base moved to 66aa8232 (origin/main 11:30:57); the 26 files are identical in 57913c40, d0a473e9 and 66aa8232.
- Round 3 answered in round-3/RESPONSES.md (7 blocking, all fixed; one fixed by another route: the six checker FAILs, links now name the file inside a folder link).
- Facts checked against logs this session: 9582 before.log scenario 3 (one query to 10.64.0.1 timed out, one to 10.139.1.1 answered); forwarding traces-all.md start durations (44.9/37.2 change, 38.0/43.9 stock); f03.log stray file one level up and the exact rename error; fw24-before.txt PermissionError line 23; win 19 after log line 32; win 20 procs.ps1 Stop-Process -Force on msedge and the Restore pages dialog in the capture; win 21 omeg comment 7707470649; 261 run.log lines 10-13 and 33-35; ValidateParser regression log lines 12-15, 28-31; policy daemon services EvalSimple/EvalGUI at qubes-core-qrexec 71d1121.
- Checks: style-check 0 FAIL on all 26 (sec on 5); render --check 0 errors, 2 warnings (link source in a table cell); fence comparison identical except the 257/262 sketches.

## Resumed 2026-12-15T13:52Z on claude-opus-5-5 (session 01a279f6, long-lived; writer gate: Fable 5.2 unavailable, Opus 5.5 writes)

skills loaded: qubes-description-quality (with references doc-style, security-writing), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-15T13:52Z

- State found: attempt 4 answered GPT 6.3 Astra's round-4 points at 11:52-11:55Z (ValidateParser row 2, RemoteVM run date and result-table header), then the model was suspended; no page edits for the Gemini 4 Neon points; Gemini 4 Carbon (spare critic) said ready after the non-blocking changes.
- Session model: Claude Opus 5.5 (anthropic route, then from ~14:40 UTC the ai-gateway route of the same model after a provider failure).
- Base moved to 497ba4f4510a578a3fe1ae76a04887132752286d (lab tracker HEAD 14:46:56Z); the 26 files and their proof folders are unchanged since d0a473e9. Clone fast-forwarded with GIT_LFS_SKIP_SMUDGE=1.
- Snapshot of 14:13:10Z: all PRs OPEN, heads unchanged except qrexec#263: new head ff1fdbdfaf54 (tree ce404c673990, posted 13:56:05Z, JUDGE-QUEUE/done/RESUBMIT-CODE-core-qrexec-263.md); that tree is the one tested in proofs/QubesOS__qubes-core-qrexec__263/README.md line 48. RemoteVM page corrected.
- Round-3 Anthropic slot was answered by Claude Opus 5.5 (its critique says so); round-4 Fable slot failed. Model line: text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
- Facts checked against logs this session: 710 after-pr710.txt lines 22-28 (ip6 qubes without base chains) + PR diff (qubes-ipv6-disabled.nft keeps empty custom-input/custom-forward); 707 trace-0..3 and t707c.log (same run 2026-12-12T11:29:19Z; t707c.log stops at the PR header), t707.log PR phases (39452 kB); padn unit-main.txt (3 failed, 19 passed); ValidateParser after-patched lines 73-85 (CONFIRMED_NOT_CREATED only for 2d, 2e); 261 t261.sh line 22 (4500 x 'a'); 9582 six .pcap files exist (LFS).
- RemoteVM sequence-folder links: kept as folder links to logs/ (exact path holds a checker-rejected word; nothing publishes with a FAIL); arbiter question in round 5.
- Phone overflow fixed by moving long strings out of table cells: 256 143->14, 262 115->33, 257 30->0, 711 93->31, forwarding result table 143->23 px.
