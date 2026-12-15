# Responses to round 1, RESUBMIT-ISSUES-qi-4-11373 (QubesOS/qubes-issues#11373)

Round 1 judged the first draft of 14 Dec, by Claude Opus 5.5. These answers and the round-2 text are by Claude Opus 5.5 (15 Dec; Fable 5.2 access is constrained, so Opus 5.5 writes). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. Claude Fable 5.2 returned an empty answer and isn't counted.

What changed most: I ran new steps as written on 15 Dec 2026 (13:59 to 14:03 UTC) in a private Qubes OS 4.3.2 test system with two new qubes, `clock` and `caller`. Steps, Actual and the one fold come from that run. The old 30-call harness numbers, the `main` variant label and the `qvm-sync-clock` result are gone. The run is in `proof-for-publish/QubesOS__qubes-issues__11373-steps/` (PROOF_URL in the body).

## Blocking points

GPT 6.3 Astra:
1. "(sys-net by default)" isn't supported, and the condition came first. Fixed. The clock qube's default is no longer mentioned, and the summary opens with the main clause: dom0 keeps a connection open for every request the clock qube accepts but doesn't answer.
2. The exhaustion estimate read as an observation. Fixed. It is in Additional information, in "would" form, with the figures and their source (QubesOS/qubes-core-admin-linux#253 states 33 pages per call, the 1024-page default, about 31 calls and fewer with many qubes running), and it is followed by "I didn't test running out of grant pages."
3. The steps didn't produce the displayed output. Fixed: the steps are the commands of the new run, and Actual shows the two `pgrep` counts exactly as printed. The cleanup line says to set `clockvm` back.
4. "24 connections stayed open for the whole 75 s" claimed more than process counts at samples. Fixed with the new run: Actual reports the two counts (5 and 5), and the fold's extra `ps` check shows the same five processes, 119 or 120 s old.
5. Bare `#1016` and the proof of the lock version. Fixed. No bare references remain. The body no longer links the #1016 proof (it tested `d70e16bf`, the version with the lock, which the open revision drops). It only says that QubesOS/qubes-core-admin#1016 adds a timeout, which holds for the PR head and for its pending revision (both bound the wait).
6. The review list wasn't reconciled. Fixed. It names the round-1 critics with state `ok` and `unknown` for the earlier review (attribution.json). Critics of later rounds are added from their SUMMARY.md.

Gemini 4 Neon:
1. Bare `#1016`. Fixed, see above.
2. Step 2 fails without the directory. Fixed: step 2 runs from dom0 as root and creates `/usr/local/etc/qubes-rpc` first.
3. Steps didn't produce Actual (`qvm-sync-clock`, the summary line, the 6 of 30 calls). Fixed: new steps and Actual from one run; those numbers are gone.
4. "#253 explains the 33 pages" overstated. Fixed: the body gives the figures and names #253 as their source; the PR body states them.
5. Review list. Fixed, see above.

Gemini 4 Carbon:
1. Step 1 left `clock` halted, step 2 lacked the directory, `sudo` in minimal templates. Fixed: step 1 starts both qubes, step 2 runs as root through `qvm-run -u root`.
2. Step 3 didn't match the harness or produce the counts. Fixed: one caller qube, five requests, and Actual from that run.
3. Bare `#1016`. Fixed.
4. Review list without Gemini 4 Carbon. Fixed: Gemini 4 Carbon is named.

## Non-blocking points

GPT 6.3 Astra:
- Release format "Qubes OS 4.3 (...)". Kept `R4.3 (qubes-core-dom0 4.3.53)`: templates.md gives `R4.3` plus the package as the typical content. The fold header names the tested 4.3.2.
- Repetition in the summary. Accepted: two sentences, the condition once.
- Expected without prescribing a design. Accepted in substance: Expected says dom0 doesn't keep a connection for a request whose caller gave up a minute ago, so the second count is 0. That is an observable of step 4, not a lock or a timeout value.
- `qvm-sync-clock` from a separate scenario. Accepted: removed.
- Qualify the forwarding path and extend the permalink. Accepted: "passes each request to a running clock qube", permalink L42-L50, which shows the dom0 and not-running branch.
- Describe #253 by what it does. Accepted: "which raises the limit".
- "Running out of grant pages wasn't tested". Accepted: "I didn't test running out of grant pages."
- Keep title and tag; don't state exhaustion as an observation. Kept, and the body doesn't. The title still says "can exhaust", and the brief allows a title change only with a kind change; SUMMARY.md reports that to the judge.
- Template, evidence, disclosure. Kept the six headings and the disclosure; the old log line went with the old run.
- CHOICE B, one short fold. Accepted with the new run: one fold with the log of my own run, which has no lab qube names.

Gemini 4 Neon:
- S1/T1 on the first sentence. Accepted.
- W7/T2/T3 repetition; 31 as an upper bound. Accepted: "about 31 waiting requests would fill the pool, or fewer when many qubes are running".
- W12 possessives on dom0. Accepted: none left.
- Backticks, qube type, starting `clock`, non-Whonix callers. Accepted: names in backticks; the steps create both qubes with `qvm-create` from the default template, so the caller isn't a Whonix qube, and start them.
- Expected precision and "they were counted". Fixed; the sentence is gone.
- CHOICE A (no folds). Not taken: D3.7 asks for one fold when an issue claims a live result, and the reasons against it (lab qube names, superseded variants) don't apply to this log.

Gemini 4 Carbon:
- Main clause first, and the trigger narrowed to a clock qube that accepts the call and doesn't finish it. Accepted.
- W12. Accepted.
- Repetition. Accepted.
- Backticks for qube names. Accepted (`sys-net` is no longer named in the body).
- Agentless passives and a narrower untested scope. Accepted: "I didn't test running out of grant pages."
- CHOICE A. Not taken, as for Gemini 4 Neon.

## Choice

Pointer shape with the six headings, the decisive output visible in Actual, and one fold with my own clean run. The PR carries the fix; the body only says that #1016 adds a timeout, so the open revision doesn't make it stale.
