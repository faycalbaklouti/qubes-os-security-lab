# FINDINGS-EXP-11352-ORDER: summary

The results of audit EXP-11352-ORDER (sys-firewall start-up, shutdown and left-behind rules, for
QubesOS/qubes-issues#11352) and of its verification EXP-11352-ORDER-ver are written up as three new tracker pages and one
new proof folder, in `docs.patch` against tracker `a53c43d6` (BASE.txt). Nothing was pushed, posted, published or sent to
Matrix, and no subagent was started.

## Files (FILES.txt)

| File | What |
|---|---|
| `advisories/02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md` | advisory for the security finding (left-behind rules, `sec:low`) |
| `docs/audits/exp-11352-order-2026-12-14.md` | audit notes page: every finding, its verdict, kind and where it went, withdrawn claims, clean checks, scope |
| `proofs/QubesOS__qubes-core-admin__start-while-net-qube-shuts-down/` | new proof folder for the qubesd error: README.md, events.log, qubesd-journal.txt, dom0-env.txt, tools/run-start-while-shutdown.sh |

## Each finding

| Finding | Page | Verdict | Kind | Source files |
|---|---|---|---|---|
| Start-up and shutdown answer (ANSWER.md rows 1-16, 18) | audit page; existing proof `proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown/` reused | confirmed by the verifier | answer, no tag | finder ANSWER.md, SUMMARY.md, proof-raw/runs; verifier SUMMARY.md section 1, findings.json; RECOUNT.txt of the Fable recount (EXP-11352-ORDER-FABLE-A2) |
| Left-behind rules of a qube (ANSWER.md row 17, verifier finding 2) | advisory 78 and audit page; existing proof `proofs/QubesOS__qubes-core-admin__stale-firewall-rules/` reused | finder: not observed; verifier: confirmed, raised to `sec:low`. The verifier's verdict is on the pages, and the audit page says the verdict changed | `sec:low` | verifier SUMMARY.md section 2, findings.json, f2-handoff-for-fable.md, raw/perf2bm/11352ov/logs3 and logs4 (recounted here); EXP-11352-F2-FABLE SUMMARY.md and its published proof; PR QubesOS/qubes-core-admin#1042 (done/EXP-11352-F2-FABLE-pr.md) |
| qubesd error when a qube starts while its net qube shuts down (finding 1) | new proof folder and audit page | confirmed (first pass 3 of 7 starts, verifier 5 of 5) | `bug:low`, tracker only | finder SUMMARY.md finding 1, runs A4-d1, A4b-d0.6, A4b-d0.9, a4-qubesd-exception.txt; verifier raw/perf2bm/11352ov/logs (S3), dom0-env.txt, run_suites_1_4.sh |
| Failed start of `qubes-firewall` still turns forwarding on (finding 3) | audit page; existing proofs reused | confirmed, known (QubesOS/qubes-issues#2248) | `bug:low`, tracker only. Below the maintainers' `security` label on #2248, with the reason on the page: the failure was injected inside the firewall qube and no trigger from a connected qube was shown | finder runs A5-fail-once-d0, A5-fail-always-d0; verifier findings.json item F3; `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/` |
| Stop or restart of `qubes-firewall` by hand | audit page; advisory 05 | confirmed again, known | no security impact | finder run C1-restart; verifier logs2 S5-restart (9 / 9 / 2, not published) |
| Second copy of the base rules after `kill -9` | audit page; existing proof `proofs/QubesOS__qubes-issues__11352/` | seen again, known | no security impact | verifier raw/perf2bm/11352ov/logs3/4b-stale-*.txt |
| "No connected qube can make `qubes-firewall` fail" | audit page, claims table | not shown, withdrawn; our reply 7752658628 (posted 15 Dec 22:58Z) takes it back | n/a | finder SUMMARY.md, ANSWER.md row 18; EXP-11352-ORDER-FABLE-A2/reply.md; done/EXP-11352-ORDER-FABLE-A2-comment-7695607994-edit.md |
| Draft counts (20 starts during the boot, "2 failed starts") | audit page, claims table | corrected to 16 starts and 2 injected runs | n/a | finder SUMMARY.md council record (rounds 5, 6); start-timing.txt |
| The verifier's close date of QubesOS/qubes-issues#6733 | audit page, claims table | corrected: closed by a bot on 2023-08-05, last update 2025-01-18 | n/a | GitHub API (anonymous, 15 Dec) |

## Decisions

- Proof folders: four existing ones reused. One new folder for the qubesd error, because no folder is about it and its
  first observation is a side note of the start-up page. The pinned start-up README (43e92464, linked from the posted
  reply) is unchanged.
- Advisory 78 in folder 02 (LOW): a documented protection breaks, but only for seconds and only after the net qube held
  less strict rules for the same address, so it doesn't meet the QSB bar of folder 01 (the verifier said the same).
  The page was written as 77, which was free at 23:48Z. FINDINGS-EXP-U57 put its own folder-02 advisory 77 on the lab
  host at 00:28:00Z, before this lane's docs.patch (00:29:48Z), so this page moved to 78, free in the tracker
  (b91e78a5) and in every FINDINGS docs.patch and clone at 00:33Z. FINDINGS-EXP-U56, still running, also has a 77 in
  its clone and needs a free number of its own.
- The verifier's own counts for the left-behind rules are not quoted: the advisory and the audit page cite the published
  proof of the fix (stock, fixed, stock again), and the audit page says the verdict rests on it.
- The verifier's repeats of Fedora 44 cases on the second machine are not published. The audit page says so and gives
  no counts from them. I recounted every phase of the verifier's raw logs; all agree with its SUMMARY.md (NOTES.md).
- Everything else came from raw files, not from lane summaries: run events and counts, code lines at v4.3.53, v4.3.48
  and `main` (git show on the lab host clones), issue states (anonymous GitHub API), queue states (JUDGE-QUEUE dirs).

## Follow-ups for the orchestrator (not in docs.patch)

1. `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md` on tracker main
   still has the withdrawn sentence (line 58). Its correction (the tracker fix of EXP-11352-ORDER and its copy in
   EXP-11352-ORDER-FABLE-A2) was bundled with the reply item, which done/ marks posted with the comment only. It needs
   its own gate_push.py run. I left it out of docs.patch so it isn't applied twice.
2. `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md` (second paragraph) says "No qube
   behind the net qube can cause this." It is the same unshown claim, with no correction queued. A one-sentence fix
   by a documentation lane would match the reply.
3. `held/EXP-11352-ORDER-comment-7695607994-edit.md` and `held/EXP-11352-ORDER-FABLE-comment-7695607994-edit.md` are
   superseded by the posted A2 reply and can be retired.
4. Index pages (README.md, advisories/README.md, the folder 02 README, WORKAROUNDS.md) need links to advisory 78 and
   the audit page; the brief leaves that to the documentation lanes.
5. Round 3 left non-blocking suggestions that the round cap kept out (round-3/RESPONSES.md): the reason for folder 02
   in the Classification row of the advisory, a command in "Verify the fix" that lists the chain the net qube
   enforces (the check script of the proof ran it), and shorter wording. `round3-suggestions-unreviewed.patch` in this
   lane dir holds them as a full alternative to docs.patch against the same base (sha256 0e837ad7...). It had no
   council round, so it goes out only after a review, and it still uses the number 77, which needs the same rename.

## Checks

| Page | render_md.py --check | style-check --kind issue | WARN answered |
|---|---|---|---|
| proof README of the qubesd error | 0 errors, 0 warnings | 0 failures, 1 warning | lead: the checker reads the bold label "This bug has no security impact." and the next sentence as one sentence. The label names no code. The follow-up patch rewords the next sentence |
| advisory 78 (also `--sec`) | 0 errors, 0 warnings | 0 failures, 1 warning | S6 on the `Models used:` line: the disclosure rule needs every step and model in one line |
| audit page | 0 errors, 0 warnings | 0 failures, 1 warning | S6 on the `Models used:` line, same reason |

Screenshots looked at: desktop light (audit page, advisory), desktop dark (proof README), phone dark (audit page). On
a phone the four-column results table of the audit page scrolls sideways, like the results tables of the other audit
pages. The first check pass had 6 FAILs (KSM outside a timing sentence, "three-arm" as process vocabulary) and high
WARNs (long sentences, identifier density, parentheticals, code in the first sentence); all were fixed in the text.
Lab-name scan over every added line of docs.patch: one hit, the prescribed file name of the audit page. Five lines of
events.log end with a space, as in the raw log; `git apply` warns about the trailing whitespace and applies them.

## Council

Item FINDINGS-EXP-11352-ORDER (aws2 `/srv/lanes/council/FINDINGS-EXP-11352-ORDER`, lab host
`R/COUNCIL/FINDINGS-EXP-11352-ORDER`). PLAN.md is in this lane dir. Every round has SUMMARY.md and RESPONSES.md, and
every point is answered.

| Round | Kind, author | Critic | Result | Outcome |
|---|---|---|---|---|
| 1 | prose on docs.patch, Claude Opus 5.5 (context NOTES.md) | GPT 6.3 Astra, cut and reader | clean, 0 open reader points | 29 cuts: 25 taken (some reworded), 2 in part (they dropped the condition of the bug), 1 rejected (the sentence that the verdict changed), 1 deleted instead; reader: the case the fix leaves open added to the advice, IPv6 under Not covered corrected, how to run the script added |
| 2 | prose, same | GPT 6.3 Astra | clean | 18 cuts: 15 taken, 1 in part, 1 rejected ("The audit also found a security issue."), 1 deleted instead; reader: "one case open" against the gaps listed later, "every system" given its source, why the restart by hand isn't a security issue |
| 3 | prose, same | GPT 6.3 Astra | clean | nothing applied: council.py stops after round 3 (round 4 refused with exit 4, COUNCIL-ROUND-CAP), so docs.patch stays the bytes round 3 judged; the decisions are in round-3/RESPONSES.md, the suggestions in follow-up 5 |

The only change after round 3 is the advisory number, 77 to 78, in the file name, the link targets and the words
"advisory 77" (7 lines of the audit page, 1 of the proof README). docs.patch (sha256
d0c1b5bb38239056b9f48550389e761f2eb12350dd041d5a1df81fb3168d2eee) equals `round-3/inputs/docs.patch` (sha256
003a872d...) after the substitutions `\b([Aa]dvisory) 77\b` to `\1 78`, `adv77` to `adv78` and `77-LOW-qubesd` to
`78-LOW-qubesd`, apart from the `index` lines (blob hashes). No other byte changed, and the render and style checks
gave the same results after the rename. Diff size: 631 added lines before round 1, 633 after it (run instructions and the
open case of the fix), 631 after round 2. council.py counts a critique only when its session ran on the configured
model, so all three rounds were reviewed by GPT 6.3 Astra.

## Models (from the transcripts)

| Step | Model | Source |
|---|---|---|
| This lane: reading the sources, fact checks against the raw logs, recount of the verifier's phases, the proof folder excerpts, all three pages, this summary | Claude Opus 5.5 | this session: 57 assistant messages on anthropic/claude-opus-5-5 (22:51Z to 00:09Z) and 28 on ai-gateway-anthropic/claude-opus-5-5 (23:06Z to 23:27Z, retry engine), no other model. The writer gate chose Opus 5.5 because Fable 5.2 was unavailable at start (family.note), as the user's rule of 15 Dec allows |
| Finding, code analysis and the first test runs | Claude Opus 5.5 | EXP-11352-ORDER SUMMARY.md (one read-only Gemini 4 Neon turn did none of the steps) |
| Verification pass and its test runs, one recount | Gemini 4 Neon | EXP-11352-ORDER-ver (100% gemini-4-neon:xhigh, no fallback) |
| Second recount of the 77 runs | Claude Fable 5.2 | EXP-11352-ORDER-FABLE-A2 SUMMARY.md (RECOUNT.txt) |
| The fix for the left-behind rules and its test runs | Claude Fable 5.2 and Claude Opus 5.5 | EXP-11352-F2-FABLE SUMMARY.md |
| Review of these pages | GPT 6.3 Astra (cut and reader, rounds 1 to 3) | council SUMMARY.md files |
