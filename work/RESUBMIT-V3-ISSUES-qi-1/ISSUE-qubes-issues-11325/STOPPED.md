# QubesOS/qubes-issues#11325: no text, stopped

The body must come from /srv/lanes/prose_writer.py in a clean context. Four runs on Claude Opus 5.5 (the writer gate's model; Fable 5.2 is constrained) gave no text:

1. 01:40 UTC: exit 3, `WRITER-FAILED ... no text` (the assistant turn ended with no text).
2. 02:15 UTC (retry): no output until the eval cell's 30-minute limit killed it.
3. 02:47 UTC (task reframed as a defensive bug report for the maintainers): no output in 20 minutes, killed.
4. 02:48 UTC (prose_writer.py with the route retry): the first attempt on `anthropic/claude-opus-5-5` gave no output within its 1800 s limit; `subprocess.TimeoutExpired` is not caught in `run_writer`, so the script exited 1 at 03:18 without trying `ai-gateway-anthropic/claude-opus-5-5`.

No transcript is kept by prose_writer.py, so the cause (provider decline of a Xen page-lifetime text, or a hung session) is not visible; #11351 (GUI) failed once the same way and then wrote normally. I did not write the text myself, because the standard requires the clean-context writer.

FACTS.md is ready. What unblocks it: one prose_writer.py run that returns text (Fable 5.1 when the gate offers it, or Opus 5.5 later), then one cut-only round. The current body stays as it is; it already carries the security grounds, the closed Qubes PR is not linked as a fix, and nothing in it is disputed. Note for the next writer: marmarek said on QubesOS/qubes-vmm-xen#227 that Qubes will apply the official Xen patch, so the issue should point to the xen-devel post and not to our patch file.
