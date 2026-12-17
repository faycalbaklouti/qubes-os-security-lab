Yes, I can reproduce the race reliably on my machine in about a minute without kernel changes. Network load didn't trigger it, so network.py seems a poor fit.

I ran a load like test_111 and test_113 (kill and restart the net qube, detach and re-attach the client, six times each, with a flood ping before each step) on 6.18.66-2 and 7.3.9-1. The client never called `gnttab_add_deferred()`. netfront defers only grants the backend still maps at teardown. The code suggests none were, but I didn't trace that.

Just before the timer runs, one qube frees 16384 grants another still maps through gntalloc and gntdev. dom0 caps the first qube at 5% CPU with `xl sched-credit2 -c 5`, so Xen usually parks its vCPU in the middle of that loop and holds the window open while the timer fires.

In one-minute runs, 7.3.9-1 warned in 5 of 5 and 6.18.66-2 in 10 of 10. A build from this branch warned in 0 of 5. The 7.3.9-1 warnings match the reported crash offset. The reproducer and logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d9837d689c013d09cf083ab45e4704e5642a6034/proofs/QubesOS__qubes-linux-kernel__gnttab-deferred-test/README.md.

I haven't tested on other hardware or openQA's workers. An integration test would need two qubes, the reproducer, a CPU cap set from dom0, kernel tracing in one qube, and about a minute. It would likely fail on every unfixed kernel, including current 6.18 builds.

Do you want a test under qubes/tests/integ/, or is the standalone reproducer enough?

Written with AI assistance (analysis and reproducer by Claude Opus 5.5, reply by Claude Fable 5.1 with edits by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reproducer fixes checked by Gemini 4 Neon).
