# Council FINDINGS-EXP-U57, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 46 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U57/round-3/cut-docs.patch` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes OS [Data leaks][leaks] page treats side channels between qubes as a known limit: it says the only full protection is probably to pause or shut down the other qubes during sensitive work." WITH "The Qubes OS [Data leaks][leaks] page says pausing or shutting down other qubes during sensitive work is probably the only full protection against side channels."
- REPLACE "The [re-check record][re] lists runs, probes and source lines. The [audit notes][notes] cover all results." WITH "See the [re-check record][re] for runs, probes and source lines, and the [audit notes][notes] for all results."
- DELETE "The signal is one bit of activity: whether AVX state was in use."
- REPLACE "The observer learns only about the vCPU that ran before it on that core. The tests pinned both qubes to one core, so they don't show how often a given qube runs just before the observer on a system with other load." WITH "Both qubes were pinned to one core, so the tests don't show how often a given qube runs just before the observer under other load."
- REPLACE "Run these in dom0, soon after a boot, because `xl dmesg` keeps only the newest part of Xen's log. First the Xen version:" WITH "Check the Xen version in dom0 soon after boot, before `xl dmesg` loses the start of Xen's log:"
- REPLACE "Then the protections that Xen listed at boot:" WITH "Check Xen's boot protections:"
- REPLACE "The other words in these lines depend on the CPU." WITH "Other flags vary by CPU."
- DELETE "Eager switching is the default on the tested Xeon."
- REPLACE "There, a boot with lazy switching saved no measurable time in hypercall loops, qrexec calls, 1 GiB transfers, qube starts or two qubes running AVX2 on one core." WITH "On the Xeon, lazy switching saved no measurable time in hypercall loops, qrexec calls, 1 GiB transfers, qube starts or two qubes running AVX2 on one core."
- DELETE "The cost on a CPU that switches lazily by default wasn't measured."
- REPLACE "An earlier source review in this tracker describes the same code as finding 04 of [its report](../../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md)." WITH "An [earlier source review](../../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md) covers the same code in finding 04."
- REPLACE "A re-check on the same machine found that the result depends on how the receiving qube samples its clock." WITH "On the same machine, the result depended on how the receiving qube sampled its clock."
- REPLACE "It confirmed the lazy FPU results, which now have [an advisory][adv], and found that R4.4 isn't affected by that item." WITH "The re-check confirmed the [lazy FPU results][adv]. R4.4 isn't affected."
- REPLACE "The lock-hardening costs we reported can't be told apart from differences between boots." WITH "Boot differences obscure the reported lock-hardening costs."
- REPLACE "The re-check ran on bare metal: an Intel Xeon E-2386G (Rocket Lake) with six cores and `smt=off`, the machine that was host B of the first record." WITH "The re-check ran on host B of the first record: a bare-metal six-core Intel Xeon E-2386G (Rocket Lake) with `smt=off`."
- REPLACE "There were six boots: a stock boot that had been up 21 hours, a fresh stock boot, and four one-shot boots with one extra Xen option each." WITH "The six boots included two stock boots (21 hours up and fresh) and four one-shot boots with one extra Xen option each."
- REPLACE "The new probes were written from the first record's description before its sources were read. Then the first record's frequency pair was rebuilt from its sources and run next to them as a control." WITH "We wrote the probes from the first record's description before reading its sources, then rebuilt and ran its frequency pair as a control."
- DELETE "The source explains the PKRU case and the defaults."
- REPLACE "Our first record named only the first two groups." WITH "The first record omitted the third group."
- REPLACE "The two stock boots differ by as much as the cost we reported, so these runs can't attribute it to lock hardening." WITH "The stock boots differ by the reported cost, so we can't attribute it to lock hardening."
- REPLACE "Without an Intel hybrid CPU, we made no topology measurements." WITH "We had no Intel hybrid CPU to test."
- DELETE "The source confirms the claim, but the nested tests don't."
- REPLACE "As of 15 December 2026 the body hadn't been corrected, and the corrected comment states both facts." WITH "On 15 December 2026 the comment covered both facts, but the issue body still didn't."
- REPLACE "It disagrees with this page in four places:" WITH "Four findings differ:"
- REPLACE "It also found that the lazy FPU item doesn't apply to R4.4, because Xen 4.22 has no lazy mode." WITH "R4.4 is unaffected: Xen 4.22 has no lazy FPU mode."
- REPLACE "The [re-check section](#re-check-of-15-december-2026) gives every verdict with its evidence." WITH "See the [verdicts and evidence](#re-check-of-15-december-2026)."
- REPLACE "A second audit repeated the bare-metal tests on machine B in six boots, with the same Qubes OS 4.3.2 packages and KSM off in dom0." WITH "The re-check used six bare-metal boots on machine B, the same Qubes OS 4.3.2 packages and KSM off in dom0."
- REPLACE "Where it disagrees with this page, its result stands." WITH "Its findings supersede conflicting results here."
- DELETE "The frequency result depends on how the receiver samples its clock."
- REPLACE "Like this page, the re-check had no AMD or Intel hybrid hardware, and every frequency run used a cooperating sender." WITH "Neither audit had AMD or Intel hybrid hardware. All frequency runs used a cooperating sender."

### Reader

1. This documents a low-severity side channel in Qubes OS R4.3 and rechecks four proposed Xen mitigation changes. The recheck confirms the FPU finding but overturns the earlier conclusion that the HWP performance preset closes the clock channel. It also withdraws unsupported conclusions about lock-hardening overhead and hybrid CPU topology.

2. On R4.3 systems using lazy FPU switching, an unprivileged program in one qube can detect AVX activity in the preceding qube on the same core. It cannot read register contents. The tests demonstrated this with forced lazy switching on Intel hardware, not on AMD hardware where the setting is enabled by default. Separately, two cooperating qubes can still communicate through clock changes despite the performance preset.

3. It adds an advisory with instructions for checking exposure, enabling eager FPU switching and verifying the workaround. It also adds audit notes and places corrections alongside the original measurements. It changes no Xen code or Qubes defaults.

4. Eager switching eliminated the observed FPU signal without measurable overhead on the tested Xeon. Xen 4.22 already uses eager switching exclusively, so the workaround applies only to R4.3. Keeping the original measurements alongside corrections lets readers distinguish what was observed from what those observations actually establish.

5. Before merging, I'd ask:

   - Does “R4.4 isn't affected” refer exclusively to lazy FPU switching? Its placement immediately after the discussion of the clock channel makes the scope ambiguous.
   - Why does finding 4 describe the channel as closed when the evidence establishes only that neither tested receiver decoded this particular payload? How was the 42/64 result assessed?
   - Does the boot-log check cover cases where only one of the two expected lines appears?
   - Is something missing from the empty bullet under “What limits it”?
   - Will the issue body be corrected to match finding 8?
   - Do the linked records support the reported counts, CPU defaults and distinction between physical hardware, nested tests and source inspection?

6. I would have skimmed these sentences because they repeat conclusions already established or give detail I would consult only when checking the evidence:

   > The boundary is the isolation between qubes.

   > Other flags vary by CPU.

   > Nothing was fuzzed.

   > The first record omitted the third group.

   > That is 30.8 ns (1.2%) more than the 2485.1 ns of a fresh stock boot.

   > But it is only 1.0 ns more than a stock boot that had been up 21 hours with an idle qube from another test.

   > With four threads and the default HWP request, it fell between the two stock boots: 627.5 ns against 618.6 and 627.7.

   > The [re-check](#re-check-of-15-december-2026) couldn't separate these figures from differences between two stock boots.

   > Written with AI assistance.

7. There is no “Testing and verification” fold in the supplied text. I would open the linked recheck record because the reversal of the clock-channel conclusion and the distinction between forced and default lazy switching are central to deciding whether the advisory is accurate.
