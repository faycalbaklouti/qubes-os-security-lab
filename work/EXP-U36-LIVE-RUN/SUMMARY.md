# EXP-U36-LIVE-RUN summary

Environment A of NEUTRAL-TEST-PLAN.md ran in full on perf3bm (bare metal, Qubes OS 4.3.2, dom0 boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, dom0 KSM off), 02:55 to 03:26 UTC on 17 Dec. Environment B (R4.4 development build on aws4) did not run: aws4 timed out on SSH at 02:51Z and again at 03:26Z, and the brief names only a 4.3.2 host. GPT 6.3 Astra gave verdicts from the recorded outputs on the second attempt. It declined to judge item 05. The proof folder is ready for publication and is not published.

## Verdicts (GPT 6.3 Astra, `VERDICT-GPT.md`)

Environment A: perf3bm, Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1.fc41, KSM off. Environment B: not run, R4.4 lab host unreachable, for every item.

| Item | Part | Verdict on A | Source line in VERDICT-GPT.md | Decisive raw lines |
|---|---|---|---|---|
| EXP-U36-01 | cases A, B, K, N | not applicable on this build | line 7 `EXP-U36-01, cases A, B, K and N \| Not applicable on this build \| Not run` | `proof-raw/01/P-A-perf3bm.log`: `active_template lines in 'qvm-prefs e2e-u36v-g1': 0`; `qvm-prefs: error: Cannot change template while qube is running` `(rc=1)` |
| EXP-U36-02 | path 1, path 2 | not applicable on this build | lines 8 and 9 | `proof-raw/02/P-A-perf3bm.log`: the same error for `e2e-u36v-g2` (rc=1) |
| EXP-U36-03 | all trials | absent | line 10 `EXP-U36-03 \| Absent \| Not run` | `proof-raw/03/03-A-perf3bm.log`: `SUMMARY 03-A: baseline_differing=0/10 calibration=8.13s shutdown_timeout=20s sweep_differing=0` |
| EXP-U36-04 | running qube | present | line 11; line 124 `**Running qube: present.**` | `proof-raw/04/04-A-perf3bm.log`: `qvm-features: error: Got empty response from qubesd` (rc=1) with `stored by qubesd: 3072 bytes` and the journal line `qubesdb.Error: (0, 'Error')` |
| EXP-U36-04 | halted qube | present | line 12; line 161 | 4,096-byte value set with rc=0, then `qvm-start` `Error: Got empty response from qubesd` (rc=1) |
| EXP-U36-04 | state after the failed start | absent in the recorded observations; 120-second observation missing | line 13; line 173 | `STATE [04-2-after-start] e2e-u36v-cfgb power=Halted xid=none`, `xl list` header only, libvirt `shut off` |
| EXP-U36-04 | controls | both behaved as required | line 199 | control A read 3071 bytes; control B `Cannot connect to qrexec agent for 1 seconds` and Halted |
| EXP-U36-05 | part 1, part 2 | no verdict: GPT declined both parts | lines 14 and 15 (`security verdict excluded`); line 265 `I can't provide the requested vulnerability-validation verdicts for the policy behavior or guest-controlled inputs to dom0.` | GPT reported only that the 05-5 disposable came from `e2e-u36v-dvma`, the `default_dispvm` at the time, and that qubesd stayed active |
| EXP-U36-06 | parts a to e | not applicable on this build | line 16 | `proof-raw/06/P-A-perf3bm.log`: neither `/etc/qubes-rpc/qubes.Log` nor `/usr/lib/qubes/vm-log` exists |

## Points for your decision (no verdict from me)

- Item 05 has no GPT verdict. The brief allows a retry only after a filter rejection, and this was GPT's own decline inside a successful run, so I didn't call GPT again. The item needs another verifier if a verdict is wanted.
- Item 04, third part: GPT notes a missing reading 120 seconds after the failed start. A fact about the kit: `settle` in 04.sh polls `qvm-ls` every 5 s for up to 120 s and returns as soon as the qube is Halted, and the STATE block is taken right after. The kit has no separate 120-second reading by design.
- Items 01, 02 and 06 only show that 4.3.2 lacks the functions. Their behaviours need a B run once aws4 answers SSH.
- How independent the verdict is: GPT's session carried the global `/root/.omo/agent/AGENTS.md`, which describes the audit. GPT also opened `clear-human-communication/SKILL.md` and, on its own, started a Claude Opus 5.5 subagent (task st_01a2820d) for two sentences restating the environment fact (it was given only that fact sentence). GPT read no EXP-U36 analysis: its only tool calls were four reads of gpt-input.md, the skill read, todo calls and that task.
- The first GPT attempt was rejected on its very first request: 0 tokens, no tool call, before it read the input ("flagged for possible cybersecurity risk", failure category policy_refusal). So the flag came from the session context (cwd under /srv/lanes, which loads /srv/lanes/AGENTS.md), not from the input. The retry used the cut input the brief prescribes and a fresh work dir outside /srv/lanes (`/srv/gpt-oneshot/EXP-U36-LIVE-RUN/try2/work`; the brief's path was an example). Council GPT critics that fail after 10 s with 0 tokens show the same pattern.

## What differed from the plan

1. Environment B did not run (above). All B parts: "not run: R4.4 lab host unreachable".
2. Helper fix in `bin/lib.sh`, before 03.sh: `busy` always listed the dom0 process `watch-screen-layout-changes qvm-start-gui ...` (PID 2645, running since boot), so every `locked` step would have been skipped. v1 (it drops every line containing the watcher's name) ran for 03.sh and cleanup.sh. No `locked` step ran, so no result depends on it. A GPT 6.3 Astra review found that v1 also hides a real command naming the watcher. v2 matches only the watcher's executable path, has a filter replay and a host check, and its round 2 was clean. Use `proof-raw/00/kit-fix/lib.sh.fixed-v2` in later runs. An idle-host `quiet_wait` with v2 wasn't tested live, because the host was never idle.
3. Launch form: `ssh perf3bm 'cd X && nohup bash steps/S.sh > log 2>&1 < /dev/null &'` keeps the ssh session open until the step ends, because bash backgrounds the whole `&&` list in a subshell that holds the session's output. The aws2 cell that launched 03.sh was stopped after 300 s; the step kept running and finished. A later plan could use `cd X && { nohup ... & }`.
4. The plan's section 1.3 upstream command ran as a script file (`upstream-hashes-A.sh`, `ssh aws bash -s`), with the same commands and `B=origin/release4.3`, because of the lane rule against `$(` in remote shell strings.
5. Plan section 6 (RESULTS.md, results.json) was not written: the brief gives the verdicts to GPT.
6. gpt-input.md: the instruction also allows the other results the rules name ("not applicable on this build", "inconclusive", "not run"). For the retry, the NOTES files were replaced by one factual line saying that only environment A ran. The rules are copied verbatim from the plan, and neither input has any wording about attacks, vulnerabilities, severity or the audit (regex check: 0 lines).
7. The kit hardcodes `/root/e2e/EXP-U36-VER-GPT2` and the SWAP.log label EXP-U36-VER-GPT2; both were kept. No SWAP.log line was written, because no locked step ran.

Host state at the end (`proof-raw/00/cleanup-A-perf3bm.log`, last entry of `commands.txt`): no e2e-u36v qube, no e2e-u36v policy file, `rpm -V` the same single baseline line (`.M....... /var/run/qubes`), qubesd active, no LOCK holder. The host copy of the logs stays in `perf3bm:/root/e2e/EXP-U36-VER-GPT2/`.

## Publication state

- `proof-for-publish/QubesOS__EXP-U36-live-verdict/` (73 files, 1.8 MB): README.md, `proof-raw/` (identical to the lane's `proof-raw/`), and `verdict/` (gpt-input.md, VERDICT-GPT.md, VERDICT-GPT.models, the compact transcript of attempt 2, the subagent transcript, and the events and input of attempt 1). Not published: I have no credentials.
- Checks: prose council `EXP-U36-LIVE-RUN-PROOF` rounds 1 and 2 clean (cut and reader by GPT 6.3 Astra; RESPONSES.md in both rounds, on aws in COUNCIL/). `style-check --kind issue` 0 FAIL, 1 WARN. `render_md.py --check` 0 errors on the final text. I looked at the desktop light, desktop dark and phone light renders of the round-1 text; round 2 changed text only. The tracker .gitignore check is clean (only the `!proofs/**/*.log` re-include matches). The secret, IP and instance-ID scan is clean.
- The README excerpts use role names for the e2e-u36v qubes and `dom0` for the host (PROOF-RULES item 3, with a mapping table). The raw logs keep the original names, the host name perf3bm and other lanes' qube names (V log, quiet checks).
- Suggested index row: `| EXP-U36 items 01-06 | live run on Qubes OS 4.3.2 bare metal, verdicts by GPT 6.3 Astra | 03 absent; 04 present (running and halted qube); 01, 02, 06 not applicable on 4.3.2; 05 no verdict | LINK |`.
- Nothing was queued in the JUDGE-QUEUE, because no PR, issue, comment or mail was prepared. The duplicate check doesn't apply for the same reason.

## WARN answers

- `style-check` WARN models-line ("the per-step model list belongs on the proof page"): this file is the proof page, and the brief asks for the per-step table here; it sits in a fold.
- INFO prompts (agentless passive in the behaviour descriptions, one heavy subject): the behaviour is the subject there; left as is.

## Model record (from the transcripts)

| Step | Model |
|---|---|
| Running the plan, recording, NOTES, helper fix v1 and v2, gpt-input.md, GPT runner, README, RESPONSES, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 82 assistant messages of this lane's transcript so far, no refusal fallback |
| Test plan and kit | Claude Opus 5.5 (EXP-U36-PLAN, 295 messages, per its SUMMARY.md) |
| Verdict, attempt 1 | `openai/gpt-6.3-astra`: no answer, rejected by OpenAI's filter (`gpt-runs/try1/events.jsonl`) |
| Verdict, attempt 2 | `openai/gpt-6.3-astra` (thinking high): 14 messages and 1 transient provider error; `anthropic/claude-opus-5-5` subagent st_01a2820d: 3 messages, the two environment sentences (`VERDICT-GPT.models`, `gpt-runs/try2/`) |
| Prose council, rounds 1 and 2, cut and reader | `openai/gpt-6.3-astra` (council.py: actual gpt-6.3-astra) |
| Review of the helper fix, rounds 1 and 2 | `openai/gpt-6.3-astra` (actual gpt-6.3-astra) |

Skills loaded: qubes-submission-council 2026-12-17T02:53Z; qubes-description-quality and clear-human-communication 2026-12-17T03:09Z; qubes-code-quality (sections 0 to 5) 2026-12-17T03:10Z. I observed no context compaction. No repository was edited, so no repository guide applies. The one function I changed, `busy()`, was read in full after each edit.

## Files in the lane dir on aws

`proof-raw/` (00 environment, commands, kit fix and cleanup; 01 to 06 per item, each with NOTES.txt; plan/ with the plan and its kit), `gpt-input.md` (the input of the accepted attempt), `VERDICT-GPT.md`, `VERDICT-GPT.models`, `gpt-runs/try1/` and `gpt-runs/try2/` (the commands and records of both attempts, `events-full.jsonl.gz` with every raw event of attempt 2), `proof-for-publish/QubesOS__EXP-U36-live-verdict/`, this SUMMARY.md and STATUS.
