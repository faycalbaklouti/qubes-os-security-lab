Yes, on my test machine the race reproduces reliably, in about a minute without kernel changes, but not with network load, so network.py seems a poor fit.

I ran a load like test_111 and test_113 (kill and restart the net qube, detach and re-attach the client, six times each, with a flood ping before each step) on 6.18.66-2 and 7.3.9-1. The client never called `gnttab_add_deferred()`. netfront defers grants only if the backend still maps them at teardown. None were still mapped in these runs.

The reclaim timer runs at most once a second, and the warning needs it to fire in the few instructions between adding the entry to the list and incrementing the counter, after the peer has unmapped that page. What hits it is one qube freeing 16384 grants that a second qube still maps through gntalloc and gntdev, started just before the next timer run. dom0 caps the first qube at 5% CPU with `xl sched-credit2 -c 5`, so Xen usually parks its vCPU in the middle of that loop and holds the window open while the timer fires.

In one-minute runs, 7.3.9-1 warned in 5 of 5 and 6.18.66-2 in 10 of 10. A build from this branch warned in 0 of 5. The 7.3.9-1 warnings match the reported crash's stack. The reproducer and logs are at PROOF_URL.

I tested only on this machine, not on other hardware or openQA's workers. As an integration test it would need two qubes, the reproducer, a CPU cap set from dom0, kernel tracing in one qube, and about a minute. It would likely fail on every unfixed kernel, including current 6.18 builds.

Do you want it as an integration test under qubes/tests/integ/, or is the standalone reproducer on the proof page enough?

Written with AI assistance (analysis and reproducer by Claude Opus 5.5, reply by Claude Fable 5.1, reviewed by GPT 6.3 Astra).
