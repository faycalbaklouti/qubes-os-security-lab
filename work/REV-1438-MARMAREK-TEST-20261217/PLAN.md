# PLAN: REV-1438-MARMAREK-TEST-20261217 (writer: Claude Opus 5.5)

## Problem

marmarek asked on QubesOS/qubes-linux-kernel#1438: "Can you create a test for this? Is it reproducible easily enough to have reliable test? If so, qubes/tests/integ/network.py sounds like a good place for such a test." The race needs the 1 s reclaim timer (`deferred_timer`, `jiffies + HZ`, HZ=1000) to run between `list_add_tail()` and `atomic64_inc_return()` in `gnttab_add_deferred()`, and the peer must unmap the new entry's page in that same moment. On the unmodified 7.3.9-1, 85 minutes of qrexec load (about 2.5 million deferred grants) never warned.

## Evidence from this lane (bare-metal perf3bm, Qubes OS 4.3.2, Xen 4.19.6, KSM off)

- Network: netfront's TX completion and RX paths end grants with `gnttab_end_foreign_access_ref()`, which never defers; only teardown (`xennet_release_*_bufs()`, `xenbus_teardown_ring()`) uses the deferring call, and the RX release runs under `spin_lock_bh()`, so the timer softirq can't run on that CPU there. Measured on stock 6.18.66-2, a load like network.py test_111 and test_113 (6 rounds of killing and restarting the net qube and of detaching and re-attaching the client, each during a flood ping, client capped at 20%): 0 calls of `gnttab_add_deferred()` in the client (kprobe count), 0 grant-table warnings; the only warning was the separate netfront one (qubes-issues#10969). Positive control in the same client boot: the synthetic load below made 15,361 calls in 15 s.
- Synthetic load, no kernel change: the victim qube frees 8192 grants that a peer qube still maps (gntalloc/gntdev from Python), starting just before the predicted timer run (from the `timer_start` trace event), while dom0 caps the victim at 5% (`xl sched-credit2 -c 5`), so Xen parks the vCPU inside the loop. Each WARN shows the field signature: `<IRQ>` on the same CPU, interrupting `_raw_spin_unlock_irqrestore()` called from `gnttab_add_deferred+0xfc`, RAX -1.
  - stock 6.18.66-2, 8192 grants per loop: 9 warnings in 280 timer runs, and each of the five 60 s trials warned at least once (1, 2, 2, 3, 1). With 16384 grants per loop, one 60 s trial: 4 warnings in 54 timer runs; a five-trial batch is running.
  - official 7.3.9-1: SYNTH_739.
  - fix build 7.3.9-104 (PR head tree 0e92e566): SYNTH_FIX.

## Options

- A. Add the test now: a qubes-core-admin PR with the synthetic load as an integration test (two qubes plus about 150 lines of in-qube Python), and a reply pointing to it. Trade-offs: answers "can you create a test" in one step; but the trigger has nothing to do with networking, so network.py is the wrong module and the location is a guess; the test fails on every kernel without the fix (openQA red for core-admin PRs until both kernel series ship the fix); it runs 1-2 minutes, needs `xl sched-credit2 -c` from dom0, tracefs in the qube and the gntalloc limit raised; its end-to-end proof needs qubesd stopped on a shared bare-metal host for several runs.
- B. Reply first: answer both questions with the numbers, describe the synthetic test in two sentences, say where it would go and what it needs, and ask whether he wants it. Trade-offs: one round trip more if he says yes; no code that he may not want; the design question (location, openQA impact) goes to the person who decides it.
- C. Reply that it is not reproducible reliably. Not true any more: the synthetic load reproduces it in about a minute.

Maintainers' preference: B. Evidence: the qubes-code-quality rule C6.3 (do what was asked; a proposal whose premise doesn't hold is a question to the maintainer), the steer in AGENTS.md 7e ("raise design questions with the maintainer instead of guessing"), ben ("Less PRs, but more quality") and marmarek's own condition ("If so, network.py ..."): his suggestion assumes a network trigger, which the measurements rule out. The core-admin guide shows marmarek likes a test that shows the failure first (#859), which B offers with the numbers he needs to decide.

## Text (reply on #1438)

Reader needs first: the direct answer (yes, reproducible without kernel changes, but not through networking). Then the two facts that decide: why not network.py (netfront never defers on its data path; measured counts), and what reproduces it (the synthetic load and its hit rate on stock vs fix). Then one question: does he want that test, and in a new integ module rather than network.py. Proof link to the published proof folder. No headings, no lists; one fold at most with the decisive trace lines. Disclosure in the parenthesised comment form naming who wrote and who reviewed.

## Decision

Round 1 (GPT 6.3 Astra) chose B, with the standalone reproducer linked, and blocked on three points, all accepted (round-1/RESPONSES.md): run the matched 7.3.9-1 and 7.3.9-104 arms before claiming a difference; state the network result as what was observed, with the code path as the reason; don't claim the test would fail on every unfixed kernel or in openQA. The reply asks one question: an integration test in qubes/tests/integ/, or the standalone reproducer only. Plain paragraphs, proof link once, no fold, parenthesized disclosure.
