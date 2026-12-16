# FINDINGS-EXP-U36-A2: audit EXP-U36 written up for the public tracker

`docs.patch` adds 36 new files to the tracker and changes none. It holds the audit notes page `docs/audits/exp-u36-2026-12-14.md` and six proof folders, each with a README written here and the scrubbed raw logs of both runs (29 logs). Base: `9f3c4103a345b1e0b711872b3d3bea1721fba8b6` (BASE.txt). The publisher sequence was tested with the final docs.patch (sha256 `97dcd627bc425552040eabcc01834207a24da2be11a9607c2a8c8f28c29580e8`) on fresh clones at the base and at the tracker head of 13:05 UTC, `5a0c2727`. `git apply --3way --whitespace=nowarn docs.patch` exited 0 on both, and `git add -A` staged the same 36 files as FILES.txt. The patch adds only text files, and no LFS attribute covers them.

This lane continues FINDINGS-EXP-U36, which was stranded on lanes4. That lane left only its STATUS on the lab host: no plan, drafts, council rounds or queue items. The only queue items about this audit belong to other lanes and are about finding 1 (EXP-U36-01-FABLE, RESUBMIT-V3 and REV-1041-BEN), all done. So this lane started from the audit's sources.

The audit has no security finding now, so there is no advisory page and no judge-queue item. Finding 1 was filed as `sec:low` and re-tagged `bug:low` with the maintainers on 15 December. Findings 2 to 6 were `bug` from the start.

## Findings: page, verdict, sources

`R` is `/srv/qubes-lab/runs/completion-20261212` on the lab host. Where the verifier (EXP-U36-ver) corrected the finder (EXP-U36), the pages carry the verifier's result and say so, in "Where the second run changed the first" on the audit page.

| Finding | Verdict on the pages | Kind:priority | Where it went | Pages | Source files |
|---|---|---|---|---|---|
| 1. Whonix/Kicksecure tags of a running qube change at the first template change, before the new template is in use | confirmed; first `sec:low`, `bug:low` since ben-grande's review of #1041 (15 Dec) | `bug:low` | [qubes-issues#11418](https://github.com/QubesOS/qubes-issues/issues/11418), [qubes-core-admin#1041](https://github.com/QubesOS/qubes-core-admin/pull/1041) (open) | audit page row 1; existing proof `proofs/QubesOS__qubes-core-admin__deferred-template-tags/` reused unchanged | `R/EXP-U36/logs/w1_whonix.py.log`, `R/EXP-U36-ver/logs/f01*.log`, snapshot JSON of #1041 and #11418 |
| 2. A disposable from a running disposable template with a pending template change fails, and `qubes.xml` then stops qubesd from starting | confirmed in both runs (direct request and preload refill) | `bug:mid` | tracker only | `proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/` | `R/EXP-U36-ver/logs/f02.log`; `R/EXP-U36/logs/d3_dvm_running.py.log`, `d3b_leftover.py.log`, `d3c_recover.log`, `p1_preload_main.py.log` |
| 3. A qube that halts right at its shutdown timeout stays "Running" in qubesd | confirmed once unforced (first run) and with forced timing (second run); control 7/7 Halted | `bug:mid` | tracker only | `proofs/QubesOS__qubes-core-admin__shutdown-timeout-stale-running-state/` | `R/EXP-U36-ver/logs/f03.log`, `f03b.log`; `R/EXP-U36/logs/l3_log_edge.py.log`, `l3b_log_enospc.py.log` |
| 4. A `vm-config` value of 3,072 bytes or more breaks the start and leaves a paused domain | confirmed in both runs; fresh-qube control clean | `bug:mid` | tracker only | `proofs/QubesOS__qubes-core-admin__vm-config-large-value-failed-start/` | `R/EXP-U36-ver/logs/f04.log`, `followup.log` part A; `R/EXP-U36/logs/v1_vm_config.py.log`, `v1b_template_noninherit.log` |
| 5. System-info cache keeps a halted named disposable's old default disposable template; 4,500-digit `qubes.NotifyUpdates` count raises an unhandled error | confirmed; non-ASCII digit claim refuted | `bug:low` | tracker only | `proofs/QubesOS__qubes-core-admin__system-info-cache-and-notify-updates/` | `R/EXP-U36-ver/logs/f05.log`; `R/EXP-U36/logs/d5_admin_matrix.py.log`, `d5b_target_dom0.py.log` |
| 6. `qubes.Log` file back end mixes lines of two senders and answers "OK" on a full disk | downgraded to these two effects; journald cross-sender loss and the `<0>` terminal message are first-run only | `bug:mid` | tracker only | `proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/` | `R/EXP-U36-ver/logs/f06.log`, `followup.log` part B; `R/EXP-U36/logs/l0_probe.py.log`, `l1_log_identity.py.log`, `l2_log_flood.py.log`, `l3c_log_rest.py.log`, `src-grep-qubes-log.txt`, `asan/harness-output.txt` |
| Lab record and checks that passed | versions, hashes, KSM state; deferred-template checks that held | - | - | `proofs/QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/` | `R/EXP-U36/logs/00-lab-versions.log`, `d1_appvm.py.log`, `d2_disp.py.log`, `d4_clone.py.log`; `R/EXP-U36-ver/logs/log_u36v_probe.txt`, `log_qrexec_exc_and_sha1s.txt` |

## Downgraded, refuted and unsupported claims

- Finding 1: `sec:low` changed to `bug:low` on 15 December (maintainer review, kind council REV-1041-BEN-kind). The issue body already says it isn't a security issue.
- Finding 5: "non-ASCII Unicode digits pass `isdigit()`" refuted by the second run (f05 lines 27-32). The payload is bytes.
- Finding 6: journald losses of another sender (first run 39/150) not reproduced (second run 200/200 kept). The `<0>` wall message wasn't checked on a terminal in the second run. Both are first-run observations on the pages.
- First-run claims left off the pages because the logs don't show them: cache refresh on qube creation (the qube already existed, d5 lines 6-7); `volume.CloneTo` refused on a running qube (failed on a missing payload); `maxmem` change refused on a running qube (returned 0); negative, non-ASCII and text memory values "ignored" (not shown). In the first Admin API probe (d5, 19:15) every call to the other qube returned 127, so only the second probe (d5b, 19:28) is cited for refusals.
- Not republished: the verifier's `f01*.log` (finding 1 already has the fix lane's three-arm proof), the finder's notes files, `00-lab-identity.md` (prose), the run record (internal paths), the GitHub search dumps, the run scripts and PoC folders (writer note: no PoC code opened or published).

## Duplicate check (16 December)

- `docs/submissions.md` at the base: finding 1 is ours as qubes-issues#11418 and qubes-core-admin#1041. Nothing for findings 2 to 6.
- JUDGE-QUEUE items, claimed, done and held: EXP-U36-01-FABLE-issue and -pr (posted 15 Dec), RESUBMIT-V3 items for #1041 and #11418, REV-1041-BEN-* (all done). Nothing for findings 2 to 6, and FINDINGS-EXP-U36 queued nothing.
- GitHub snapshot (taken 11:37 UTC): #1041 open, last comment ours (23:39 UTC 15 Dec); #11418 open. This lane answers no thread.
- Anonymous search of qubes-issues since 13 Dec for the topics: only our #11418 and #11414. Related threads #7276 (open), #11182 (closed), core-admin #941 (closed), addon-whonix #31 (closed) are linked on the audit page.
- Tracker: no existing proof folder for findings 2 to 6. Advisory 42's patch 1/7 covers the vm-config name check after store; the audit page links it instead of repeating it.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all seven pages. Rendered and viewed: the audit page on desktop light and dark, the qubes.Log README on phone dark. Four-column tables scroll sideways on a phone, as GitHub shows them.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the final pages: 0 FAIL on all seven. WARNs, each answered: S6 long_sentence on the one-line "Models used:" disclosure of every page (the tracker's fixed one-line form, kept as one sentence like other tracker pages); W5 "meaningful" on the audit page, inside a verbatim quote of ArrayBolt3's comment, kept as quoted.
- Leak scan of the 36 files and their names (hosts, lane IDs, internal paths, IPv4, instance IDs, credentials): the only hits are the prescribed audit page name `exp-u36-2026-12-14.md` and its links. The only IPv4 is the documentation address 198.51.100.7 of a test firewall rule.
- Logs: verbatim except the substitutions in NOTES.md (test names, internal paths, host-named variables, other audit IDs). Line counts unchanged.
- Every claim on the pages is mapped to file, line, command and return code in FACTS.md.

## Council

| Item and round | Kind | Author | Critics that answered (actual models) | Result | Answers |
|---|---|---|---|---|---|
| FINDINGS-EXP-U36-A2 round 1 | plan | Claude Opus 5.5 | GPT 6.3 Astra | blocking, 4 points | round-1 `RESPONSES.md`; choice in `PLAN.md` |
| FINDINGS-EXP-U36-A2 round 2 | prose (cut and reader, seven pages) | Claude Opus 5.5 | Gemini 4 Neon (cut and reader); the GPT 6.3 Astra cut critic returned an empty file | clean, 0 open reader points | round-2 `RESPONSES.md` |
| FINDINGS-EXP-U36-A2 round 3 (last) | prose, the revised pages | Claude Opus 5.5 | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | round-3 `RESPONSES.md` |

Round 2's reader raised accuracy points that the revision fixed. The log boilerplate overstated what the logs show, finding 2 didn't explain how the bad value reached `qubes.xml` and overstated the restart scope, finding 3 misdescribed its control, finding 4 lacked the source limit and the 4.3 scope, and finding 6 had a truncated hash and an unexplained ` ... `. While re-checking, I also found that the first Admin API probe (d5) got exit code 127 for every call to the other qube, so the Admin API rows now cite d5b. Round 3 judged the revised pages. From its 59 cuts, 48 are in the final text and 11 were declined with reasons: lead rule, source-reading label, a false subject, an ambiguous sentence, a lost referent, a semicolon, and the KSM rule. Its reader's two precision points are fixed: no claim about a computer restart, and the untested 3,072-byte start is listed under Not covered. The final pages are the round-3 cut text with those declines, the two fixes and one restored referent; every sentence in them was in round 3's input or its cut text, apart from the Not covered line, the restored link and the model lines.

Prose patch size: 64,700 bytes before round 2, 65,866 bytes after it (the accuracy fixes added the commands as run, two source citations and scope notes, while 23 cuts removed repetition), 64,210 bytes final.

## Follow-ups for the documentation lanes (this lane may not edit index pages)

- Link `docs/audits/exp-u36-2026-12-14.md` from the audit index or README, and the six new proof folders from the proofs index, if there is one.

## Models per step (from the transcripts and council records)

| Step | Model | Record |
|---|---|---|
| Finding, first run (EXP-U36) | Claude Fable 5.2, then Gemini 4 Neon and Gemini 4 Carbon as refusal fallback | `/srv/lanes/EXP-U36/out.jsonl`: claude-fable-5-2 348, gemini-4-carbon 153, gemini-4-neon 102 assistant messages |
| Verification, second run (EXP-U36-ver) | Gemini 4 Neon and Gemini 4 Carbon (lab, tests, logs), GPT 6.3 Astra (review, verdict) | `/srv/lanes/EXP-U36-ver/out.jsonl`: gpt-6.3-astra 168, gemini-4-neon 141, gemini-4-carbon 39 |
| Finding 1 fix, proof and upstream texts (other lanes) | as listed on the existing proof page | `proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md` |
| Source checks, log scrubbing, FACTS.md, all seven pages, council answers, this summary (this lane) | Claude Opus 5.5 only, no fallback | this lane's transcript: claude-opus-5-5 only (no other model in out.jsonl or the session file at the count) |
| Council critiques | GPT 6.3 Astra (round 1, plan), Gemini 4 Neon (round 2, cut and reader; the GPT 6.3 Astra cut critic returned an empty file), GPT 6.3 Astra (round 3, cut and reader) | `R/COUNCIL/FINDINGS-EXP-U36-A2/` |

The model lines on the pages match this table. No patch, PR, issue, comment or mail was written.

## Files in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `STATUS`, `PLAN.md`, `NOTES.md` (with the internal substitution map), `FACTS.md` (the council's fact sheet), and `council/` (copies of the council rounds; the originals are in `R/COUNCIL/FINDINGS-EXP-U36-A2/`).
