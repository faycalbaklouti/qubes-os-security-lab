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
