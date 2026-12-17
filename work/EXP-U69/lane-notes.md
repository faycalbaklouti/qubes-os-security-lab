skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T02:00Z
guide read: qubes-linux-kernel 2026-12-17T02:01Z
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T02:27:03Z (reloaded after compaction)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T14:33:43Z (resume on Claude Opus 5.5)
guide read: qubes-linux-kernel 2026-12-17T14:33:43Z

## Resume 17 Dec 2026 (Claude Opus 5.5, PI_MODEL claude-opus-5-5)

- 14:27 resume; perf2bm on xen-hypervisor-4.19.6-9 (updated by LAB-HOST-UPDATE-20261217), perf3bm still 4.19.6-7; aws3, aws4, e2e1 ssh timeout; aws (01ef7bf1-...) has /dev/kvm, 32 vCPU, KSM off.
- 14:33 skills reloaded (line above); guide read: qubes-linux-kernel.
- 14:38 sources: linux-6.18.68, 7.3.9 (later 6.18.66) from cdn.kernel.org, sha256 in SUMMARY.md; Qubes stable-6.18 patches (19) applied cleanly to 6.18.68.
- 14:44 finding-01 context question: 6.18 orphans zerocopy frags in ip_local_deliver_finish(), not in __netif_receive_skb_core(); forwarded packets keep them. Forwarding to another vif completes in its RX kthread.
- 14:56-15:02 perf2bm trace (throwaway qubes, kprobe only): local 20,000/20,000 softirq, default-firewall forward 20,000/20,000 softirq, inter-qube rule 20,000/20,000 task context in vif4.0-q0-guest. First run aborted on an empty gateway variable; second run reused and removed the qubes.
- 15:09-15:38 Xen test system on aws (EXP-U70 pattern): lab problems fixed on the way, each recorded: /dev/fd missing in dom0 init; PVH guests slow (nested timer stalls) -> PV guests; PV boot crashed in lockdep's dma_resv_lockdep initcall -> guest kernel without any lock debugging; guest kernel ip= option clashed with my ip= parameter (kernel IP autoconfig set a /8) -> u69ip=/u69gw=; launch line redirected the runner's log to /dev/null -> fixed.
- 15:29 10 ms delay run: 8 cycles, 2,597 delayed completions, no detection (kept as a negative: the window must outlast the teardown's grace periods).
- 15:48-15:57 lab arms with a 300 ms delay: stock clean; delay faults at the first disconnect; delay+fix 30 clean; delay again faults at the third cycle.
- 15:50-16:01 perf2bm arms with test builds for 6.18.66-2 (built against the package's kernel-devel): delay -> Oops 0002 + panic in cycle 1; delay+fix 30 clean; delay again -> panic in cycle 1. Qubes removed, START/END in SWAP.log.
- 15:57-16:04 finding-05 arms: without traffic toward the guest no spin on stock (queue 0's xenvif_down() disables the other queues' IRQs before the notification); with traffic stock 1,006 ticks/10 s, fix05 0, stock 1,006.
- 16:20 fix alone, no delay: 30 cycles clean with lockdep on.
- Council EXP-U69-netback-zc-mail: round 1 (plan) blocking, 3 points answered; round 2 clean with cuts plus a fix-only regression run added; round 3 clean, final text = round-3 cut text.
- Decisions: finding-02 downgraded to bug:low (no UAF on the default path); finding-01 kept sec:low for the Xen route, not a QSB; planned mail not queued (same-family verifier, needs a cross-family check).
- Dup counts (C3.7) for the prototype fix: rcu_read_lock in interface.c 0 on base, 1 on head (new lifetime guard, no duplicate logic); no helper added.
