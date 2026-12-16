# qrexec-daemon logs the wrong identifier for an unmatched connect message (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331). The fix is [QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256).

The commands in [run.txt](run.txt) ran once on 14 Dec 2026, as the normal dom0 user of Qubes OS 4.3.2 in a virtual machine, with the stock package `qubes-core-qrexec-dom0-4.3.15-1.fc41` from the R4.3 current repository. `connect.py` sends the qrexec daemon of sys-firewall a connect message for the identifier `UNMATCHED`, which no call is waiting for.

The daemon's log line names `SOCKET15` instead, an identifier left over in its table of pending calls:

```
qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET15 not requested or already handled
```

KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing here depends on it. [run.txt](run.txt) is the complete output.

<!-- models: QubesOS/qubes-issues#11331 -->
## Models used for each step of QubesOS/qubes-issues#11331

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec; attribution.json) |
| verification | Gemini 4 Neon (fourth-pass hostile verifiers, 2 Dec; attribution.json); stock 4.3.15 dom0 re-run in the proof folder by Claude Opus 5.5 (lane RESUBMIT-ISSUES-qi-1, 14 Dec) |
| review | earlier review: Claude Opus 5.5 (CJ-256; attribution.json); this rework: GPT 6.3 Astra (this lane's council: round 1 plan critic, rounds 2-4 cuts and readers) |
| text | earlier text: Claude Opus 5.5 and Gemini 4 Argon (attribution.json); this rework: Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), cuts by GPT 6.3 Astra, restorations by Claude Opus 5.5 (no restoration in round 4) |
| kind judgement | [bug:low] kept from the filed issue (earlier judge model unknown, attribution.json); unchanged by this lane (Claude Opus 5.5) |
<!-- /models: QubesOS/qubes-issues#11331 -->
