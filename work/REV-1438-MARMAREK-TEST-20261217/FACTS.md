# Facts for a reply on QubesOS/qubes-linux-kernel#1438 (round 2)

## Context

- PR: QubesOS/qubes-linux-kernel#1438, "Fix race in Xen deferred grant accounting [bug:mid]" (ours). It moves the `deferred_count` increment in `gnttab_add_deferred()` (drivers/xen/grant-table.c) inside the locked section, so the reclaim timer can't free and uncount an entry before it is counted. The false warning panics Whonix qubes, which set kernel.warn_limit=1.
- The PR body already explains the window: "gnttab_add_deferred() counts a deferred grant only after it releases the list lock. The reclaim timer can free the entry before it's counted, see -1 and trigger a warning. Counting the grant under the lock closes that window." Its testing section says the official 7.3.9-1 never warned in 45 minutes of qrexec load, and that test-only builds added a 20 ms delay to reproduce the race.
- marmarek (maintainer, merges qubes-linux-kernel and qubes-core-admin) asked in a top-level PR comment on 2026-12-17: "Can you create a test for this? Is it reproducible easily enough to have reliable test? If so, https://github.com/QubesOS/qubes-core-admin/blob/main/qubes/tests/integ/network.py sounds like a good place for such a test."
- The reply is one top-level comment answering him. He knows grant tables, netfront, openQA and the integration tests; don't explain basics.

## Verified facts (all on the proof page, PROOF_URL)

Answer: on my test machine the race reproduces in about a minute without kernel changes, but not with network load, so network.py isn't a good fit.

Network load: I ran a load like network.py test_111 and test_113 (kill and restart the net qube, detach and re-attach the client, six times each, with a flood ping before each step) on stock 6.18.66-2 and on the official 7.3.9-1. The client never called `gnttab_add_deferred()` at all (kprobe count 0), so the code with the race never ran. netfront defers a grant only when it tears a device down while the backend still maps it, and in these runs nothing was still mapped. A synthetic load in the same client boot afterwards made the same probes count 15,361 calls, so the probe works.

What reproduces it: one qube frees 16384 grants that a second qube still maps (through gntalloc and gntdev), starting 20 ms before the next run of the reclaim timer, while dom0 caps the first qube at 5% CPU with `xl sched-credit2 -c 5`. Xen then usually parks its vCPU in the middle of that loop, which holds the window open while the timer fires.

Results (one-minute runs, bare-metal Qubes OS 4.3.2):
- official 7.3.9-1: 5 of 5 runs warned, 36 warnings in total;
- 7.3.9-104, built from this PR's head: 0 of 5 runs warned;
- stock 6.18.66-2: 10 of 10 runs warned (5 runs with 8192 grants per loop, 5 with 16384).
The 7.3.9-1 warnings are at the same offset as in the 17 December 7.3.9 report (`gnttab_handle_deferred+0x2db/0x310`), and in them the timer interrupts the unlock in `gnttab_add_deferred()`, as in the forum traces. The reproducer frees the grants with the gntalloc dealloc ioctl, while the field traces free them in munmap (`gntalloc_vma_close()`), so the two stacks differ below `__del_gref()`.

Limits: everything ran on one machine. I haven't tried other hardware or openQA's workers. As a test it would likely fail on every kernel that doesn't have the fix yet, including the current 6.18 builds.

What a test would need: two qubes, the reproducer (about 300 lines of Python that run inside the two qubes), a CPU cap set from dom0, kernel tracing in one qube, and about a minute.

## Changes in this round (from the round-1 cut text)

- Deleted the sentence the round-1 reader skimmed ("The reclaim timer runs at most once a second, and the warning needs it to fire in the few instructions ..."): the PR body already explains the window and the timer.
- "The 7.3.9-1 warnings match the reported crash's stack." became "The 7.3.9-1 warnings are at the same offset as in the reported crash.": the stacks differ below `__del_gref()` (ioctl in the reproducer, munmap in the field traces), so only the offset and the interrupted spot match.
- The disclosure names these edits (Claude Opus 5.5) next to the writer (Claude Fable 5.1).

## Style constraints

- Plain paragraphs, no headings, no lists, no bold, no folds, no tables.
- Short sentences, one idea each, contractions, first person "I" for what I ran. No helpdesk phrases, no thanks-opener, no recap, no "This PR".
- At most two code identifiers per sentence; use words for the rest.
- Don't claim more than the facts: say "on this machine" for the reproduction, "likely" for the openQA effect, and keep the network result as what was observed.
- Last line, exactly: Written with AI assistance (analysis and reproducer by Claude Opus 5.5, reply by Claude Fable 5.1 with edits by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
