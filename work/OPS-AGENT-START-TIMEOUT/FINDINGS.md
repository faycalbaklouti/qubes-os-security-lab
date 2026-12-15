# OPS-AGENT-START-TIMEOUT: why lane turns failed with "subscriber #3 timed out during agent_start"

## Answer

The failing listener is omo's RPC stdout backpressure wait, not memory recall, the gateway or a lock. Before every agent event, omo waits until the client has read everything it already wrote to stdout. When the client stops reading for 60 s, the turn is aborted with this error. The error turns carry zero token usage, because no model request was ever sent.

The lanes that failed were all running an older `run_lane_rpc.py` loop. While the lane was idle, that loop read one stdout line, ran an ssh STATUS check, then slept 15 s. A memory-reflection run writes a spinner status line about 11 times a second, so the backlog grew while the lane waited on a monitor. The next woken turn (a monitor wake or a goal retry) then blocked at agent_start until the 60 s limit. Goal retries fire about once a minute, so each stall turned into a long streak of failed turns.

The fix is already deployed. The driver with a reader thread that drains stdout continuously (tracker ops sync `d7821f6`, 11:17 UTC; the 10:09 sync `913dabe` has no reader thread) has had zero of these failures in 108 lane attempts. No omo config change is needed, and none would help: `listenerTimeoutMs` is hard-wired to 60000 (`runtimeOptions.listenerTimeoutMs ?? 60000`, and nothing in the runtime passes that option).

One action remains. **EXP-U34** (driver pid 772867, started 09:49 UTC) is the only lane still running the old loop. It hit the timeout 7 times, most recently at 14:06. Restart its driver when convenient (`bash /srv/lanes/lane_stop.sh EXP-U34`, then `remote_resume.sh`) so that it picks up the current `run_lane_rpc.py`. Turning memory reflection off is not needed. It would only make the stall rarer, because it removes the main stdout writer during idle periods.

## Evidence

### 1. Which listener "subscriber #3" is (runtime 5.1.107 bundle)

- `Agent.awaitListener` names an anonymous listener `subscriber #<id>`. Ids come from `Agent.subscribe` in subscription order. When a listener's promise doesn't settle within `listenerTimeoutMs` (default 60000), the runtime logs `Agent subscriber timeout {...}` and aborts the run.
- In RPC mode, `installSessionSubscriptions()` subscribes `session.agent.subscribe(async()=>{await waitForRpcBackpressure()})`. `waitForRpcBackpressure` flushes events and awaits `waitForRawStdoutBackpressure()`, which loops until every queued `process.stdout.write` callback has completed. The earlier subscribers are created at session setup (the session's `_handleAgentEvent` and the client-admissions listener). The reproduction below confirms that #3 is the backpressure wait.
- Reproduction (scratch dir, real omo, user config unchanged). A client reads stdout normally for turn 1. Then it stops reading for 60 s while a test extension writes a status line every 90 ms, sends prompt 2, and resumes reading 75 s later. Result: `{"errors": [[175.4, "Agent subscriber subscriber #3 timed out during agent_start after 60000ms"]]}`, with `Agent subscriber timeout { listener: "subscriber #3", event: "agent_start", timeoutMs: 60000 }` in err.log. This is the lanes' exact message. The same client reading continuously, with and without the spinner, had no errors (two runs, 2 turns each).

### 2. Counts (out.jsonl `message_end`, stopReason "error", that text)

| attempt | failed turns | first to last (UTC) | started |
|---|---|---|---|
| EXP-U53/attempt-1 | 65 | 11:37 to 15:12 | 10:56 |
| EXP-U37/attempt-1 | 56 | 11:25 to 14:34 | 10:54 |
| EXP-U42/attempt-1 | 56 | 11:41 to 15:12 | 10:54 |
| EXP-U47/attempt-1 | 42 | 12:10 to 14:55 | 10:55 |
| EXP-U35 | 35 | 11:53 to 13:42 | 07:08 |
| EXP-U41 | 31 | 12:28 to 15:09 | 10:54 |
| EXP-U39/attempt-2 | 23 | 11:03 to 13:57 | 09:58 |
| EXP-U32 | 17 | 10:36 to 13:42 | 09:51 |
| UPSTREAM-DELTA-REVIEW-20261214-ver/attempt-2 | 14 | 10:01 to 10:36 | 07:10 |
| REBASE-1006/attempt-2 | 12 | 07:04 to 10:30 | 06:45 |
| EXP-U45, EXP-U34, EXP-U49, EXP-U40, EXP-U33/attempt-2, VCHAN-49-REV/attempt-2, EXP-U38-ver, EXP-U48/attempt-1, EXP-U52 | 8, 7, 7, 6, 4, 4, 1, 1, 1 | | 06:45 to 10:56 |

There are 390 failed turns in 19 attempts. The err.log counts are a little higher (for example 74 for EXP-U53/attempt-1), because err.log also logs timeouts on other events, such as one on `message_start`.

### 3. Driver era is the deciding factor

| attempts started (since 06:00) | attempts | attempts with timeouts |
|---|---|---|
| before the reader-thread driver (before 11:17) | 45 | 19 |
| after | 108 | 0 |

Every one of the 19 failing attempts started between 06:45 and 10:56. The last timeout anywhere was at 15:12:55. The old loop (`913dabe`), while idle, ran `select(30)` → `readline()` of one line → `lane_status()` (ssh) → `time.sleep(15)`.

### 4. Memory reflection is the trigger, not the cause

- The reflection spinner (`setStatus memory "mem:<id> ⠧ reflecting"`, every 90 ms) makes up about 95,000 of the 104,000 `extension_ui_request` lines in EXP-U53/attempt-1.
- Over all lane transcripts, 298 of the 390 timeouts happened while a reflection was running. Per agent_start, the failure rate was 21.6% inside reflection windows (298 of 1,380) against 6.9% outside them (92 of 1,341). The timeouts outside reflection follow other bursts of status output, such as monitor and tool-hook status lines.
- Reflection runs in a separate supervisor process whose stdout is `/dev/null` or a log file, so it doesn't share the lane's pipe. It doesn't hold anything that agent_start waits on.

### 5. Host load, swap and the gateway don't explain it

From `sar` on aws2: timeouts followed the busy lane hours (10:00 to 15:10). After 15:20, though, load stayed at 5 to 13 and swapping was heavier than at noon (100 to 600 pages/s out), and there were zero timeouts. Gateway latency plays no part, because the failing turns never sent a request (usage 0 in every error message).

### 6. Before/after with the two real drivers (scratch copies, only the lane dir and the omo path changed)

I ran each driver with a 90 ms status spinner and a single wake after 240 s idle. Neither had a timeout: old 0, current 0. The old loop read 3,765 spinner lines and the current one 5,964, so the old loop had fallen roughly 2,200 lines behind. In one 10-minute window that backlog wasn't enough to leave a large write pending at the wake. In real lanes the same backlog grew over hours of idle time and many wakes, and 19 of 45 such attempts failed. So the deterministic before/after evidence is the reader-pause pair in section 1, and the fleet before/after is the table in section 3.

## What was not changed

Nothing under /root/.omo, no running lane and no driver file was touched. The scratch sessions ran in /srv/lanes/scratch-ops-ast, which is removed. Starting those sessions made the runtime create memory identities for the scratch paths (lane-old, lane-new, nospin, spin and pause) under /root/.omo/memory/agents. I left them there because the brief rules out editing /root/.omo. They are inert and can be deleted by whoever owns that store.

## Model record

All steps (log counting, bundle reading, reproduction, analysis and this note) were done by Claude Opus 5.5 in this lane. No refusal fallback answered.
