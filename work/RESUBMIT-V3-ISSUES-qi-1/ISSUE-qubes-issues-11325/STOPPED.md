# QubesOS/qubes-issues#11325: no text, stopped

The body must come from /srv/lanes/prose_writer.py in a clean context. Five runs on Claude Opus 5.5 (the writer gate's model; Fable 5.2 is constrained) gave no text:

1. 01:40 UTC: exit 3, `WRITER-FAILED ... no text` (the assistant turn ended with no text).
2. 02:15 UTC (retry): no output until the eval cell's 30-minute limit killed it.
3. 02:47 UTC (task reframed as a defensive bug report for the maintainers): no output in 20 minutes, killed.
4. 02:48 UTC (prose_writer.py with the route retry): the first attempt on `anthropic/claude-opus-5-5` gave no output within its 1800 s limit; `subprocess.TimeoutExpired` is not caught in `run_writer`, so the script exited 1 at 03:18 without trying `ai-gateway-anthropic/claude-opus-5-5`.
5. 06:20 UTC (prose_writer.py, four route attempts): every attempt got `404 Publisher model .../claude-opus-5-5 was not found` from a different cloud project, then exit 3 (`writer5.out`) with this line:

```
WRITER-FAILED RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11325: no text (404 [{"error":{"code":404,"message":"Publisher model `projects/minifren/locations/europe-west4/publishers/anthropic/models/claude-opus-5-5` was not found or you); models claude-opus-5-5
```

The heads-2280 writer in RESUBMIT-V3-ISSUES-other-1 failed the same way at the same time, so this run was a provider outage of Opus 5.5, not a decline. A probe at 06:30 UTC (`omo -p --model anthropic/claude-fable-5-1`) got answers from `claude-fable-5-1` between many 404s, but `/srv/lanes/.fable.state` still names Opus 5.5 and `writer_model()` falls back to Opus 5.5 when the state is older than 30 minutes; `ledger/fable_gate.sh` is not present under /srv/lanes. Switching the writer to Fable 5.1 is a change to shared state, so it is left to the orchestrator.

No transcript is kept by prose_writer.py, so the cause (provider decline of a Xen page-lifetime text, or a hung session) is not visible; #11351 (GUI) failed once the same way and then wrote normally. I did not write the text myself, because the standard requires the clean-context writer.

FACTS.md is ready. What unblocks it: one prose_writer.py run that returns text (Fable 5.1 when the gate offers it, or Opus 5.5 later), then one cut-only round. The current body stays as it is; it already carries the security grounds, the closed Qubes PR is not linked as a fix, and nothing in it is disputed. Note for the next writer: marmarek said on QubesOS/qubes-vmm-xen#227 that Qubes will apply the official Xen patch, so the issue should point to the xen-devel post and not to our patch file.

## Run 6, 16 Dec 2026 08:38 UTC

The orchestrator reported that Opus 5.5 calls were working again from about 06:40 UTC, so I ran prose_writer.py again with the same arguments (FACTS.md unchanged, pointing to the xen-devel post). All four route attempts (`anthropic/claude-opus-5-5` and `ai-gateway-anthropic/claude-opus-5-5`, each twice) got the same 404 from project `minifren` (europe-west4). The script finished at 08:41 UTC with exit 3 (`writer6.out`):

```
WRITER-FAILED RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11325: no text (404 [{"error":{"code":404,"message":"Publisher model `projects/minifren/locations/europe-west4/publishers/anthropic/models/claude-opus-5-5` was not found or you); models claude-opus-5-5
```

This is a provider routing error, not a decline. No body.md was written, and nothing else was changed for this issue.

## Run 7, 16 Dec 2026 09:38 UTC

The orchestrator reported that the writer gate named Claude Fable 5.1 from 09:21 UTC, so I ran prose_writer.py again with the same arguments and FACTS.md. It ran from 09:38:14 to 09:42:10 UTC and ended with exit 3 and no body.md (`writer7.out`). Attempts 1 and 3 ran on `anthropic/claude-fable-5-1`, attempts 2 and 4 on `ai-gateway-anthropic/claude-opus-5-5`. All four got a 404 "Publisher model ... was not found" from cloud project `minifren` (europe-west4). prose_writer.py cuts each attempt's error at 120 characters, so the model name in the 404 of the Fable 5.1 attempts isn't visible; the last error names `claude-opus-5-5`:

```
WRITER-RETRY RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11325: attempt 1 on anthropic/claude-fable-5-1 gave no text (404 [{"error":{"code":404,"message":"Publisher model `projects/minifren/locations/europe-west4/publishers/anthropic/mode)
WRITER-FAILED RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11325: no text (404 [{"error":{"code":404,"message":"Publisher model `projects/minifren/locations/europe-west4/publishers/anthropic/models/claude-opus-5-5` was not found or you); models claude-opus-5-5
```

So the writer reached Fable 5.1 this time, and Fable 5.1 got the same provider routing error as Opus 5.5. It is not a decline. The gate file `/srv/lanes/.fable.state` was rewritten at 09:39:06 UTC and names Opus 5.5 again. No body.md was written, and nothing else was changed for this issue, so it stays as first posted.
