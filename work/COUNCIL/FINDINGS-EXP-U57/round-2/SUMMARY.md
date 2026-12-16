# Council FINDINGS-EXP-U57, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 51 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U57/round-2/cut-docs.patch` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "So this page is in folder `02`, outside the Qubes OS threat model." WITH "This falls outside the Qubes OS threat model."
- DELETE "The observer learns only about the vCPU that ran before it on that core."
- REPLACE "Run these in dom0, soon after a boot, because `xl dmesg` keeps only the newest part of Xen's log. First the Xen version:" WITH "In dom0, check the Xen version soon after boot, before `xl dmesg` loses the start of the log:"
- REPLACE "Then the protections that Xen listed at boot:" WITH "Check the boot protections:"
- REPLACE "On the tested Xeon, which gets eager switching by default, a [stock boot](../../proofs/QubesOS__qubes-issues__11369-recheck/logs/b5-xen-dmesg-fpu.txt) printed:" WITH "A [stock boot](../../proofs/QubesOS__qubes-issues__11369-recheck/logs/b5-xen-dmesg-fpu.txt) on the tested Xeon printed:"
- DELETE "The cost on a CPU that switches lazily by default wasn't measured."
- REPLACE "The lock-hardening costs we reported can't be told apart from differences between boots." WITH "Differences between boots could explain the reported lock-hardening costs."
- REPLACE "The re-check ran on bare metal: an Intel Xeon E-2386G (Rocket Lake) with six cores and `smt=off`, the machine that was host B of the first record." WITH "The re-check ran on the first record's host B, a bare-metal six-core Intel Xeon E-2386G (Rocket Lake) with `smt=off`."
- REPLACE "The new probes were written from the first record's description before its sources were read. Then the first record's frequency pair was rebuilt from its sources and run next to them as a control." WITH "We wrote new probes from the first record's description before reading its sources, then rebuilt its frequency pair as a control."
- DELETE "The source explains the PKRU case and the defaults."
- DELETE "Its power cost and other fixed levels weren't measured. Whether a qube can tell from its own clock when a non-cooperating qube is busy wasn't tested either."
- REPLACE "The two stock boots differ by as much as the cost we reported, so these runs can't attribute it to lock hardening." WITH "The stock boots differ by as much as the reported cost, so we can't attribute it to lock hardening."
- DELETE "The source confirms the claim, but the nested tests don't."
- REPLACE "Xen printed no warning for the option, as it does for an option it doesn't know." WITH "Xen printed no unknown-option warning."
- DELETE "With eager switching, the default on this CPU, none of 7,954,615,477 reads in 18 runs showed AVX state in use."
- REPLACE "It also found that the lazy FPU item doesn't apply to R4.4, because Xen 4.22 has no lazy mode." WITH "R4.4 is unaffected because Xen 4.22 has no lazy FPU mode."
- REPLACE "Where it disagrees with this page, its result stands." WITH "The re-check supersedes conflicting results."
- REPLACE "The [re-check](#re-check-of-15-december-2026) found that only the Xen source, not the listing or the single runqueue, shows how Xen handles leaf `0x1F`." WITH "The [re-check](#re-check-of-15-december-2026) confirms how Xen handles leaf `0x1F` from source alone."

### Reader

1. What is this about?

The audit rechecks four proposed Xen configuration changes for Qubes OS. It confirms that lazy FPU switching can reveal activity in another qube, overturns the earlier conclusion that the HWP performance preset closes a clock channel, and corrects claims about lock hardening and CPU topology.

2. What goes wrong today, and for whom?

On affected R4.3 systems, an unprivileged process can tell whether the previous qube on the same core used AVX registers. It cannot read their contents. The tests demonstrated this with lazy switching forced on an Intel Xeon; AMD hardware, where the setting defaults to lazy, wasn't tested.

Separately, two cooperating qubes can still communicate through clock changes under the HWP performance preset. Anyone relying on the original measurements to choose Xen defaults could draw the wrong conclusions about that preset, lock-hardening costs or hybrid CPU topology.

3. What does the change do?

It adds an advisory with an exposure check, an R4.3 workaround and verification instructions. It publishes the audit findings and adds corrections to the original measurement record. It doesn't change Xen or the Qubes defaults.

4. Why this approach?

Eager switching removed the observed FPU signal without a measurable performance penalty on the tested Xeon. Xen 4.22 already uses eager switching exclusively, so the workaround belongs to R4.3 only. Keeping the original measurements alongside the corrections lets readers see which conclusions changed and why.

5. What would you check or ask before merging?

- Can the original record's opening paragraphs state the corrected conclusions directly? They still say that `EPP=0` showed no clock channel immediately after the correction explaining why that conclusion doesn't hold.
- Does the linked evidence distinguish the forced Intel configuration, the nested runs and the AMD defaults inferred from source throughout?
- Is “brings the receiver to chance” justified statistically, or should the finding say only that neither receiver decoded the payload at the one fixed setting tested?
- Has the issue body been corrected to match the advisory's affected guests and Xen versions?
- Can “Eager switching cost nothing measurable” consistently name the tested Xeon? The cost on hardware that defaults to lazy switching remains unknown.

6. Which sentences did you skim or would you have skipped?

I would have skipped these because they repeat information available elsewhere or add little to the decision:

> The boundary is the isolation between qubes.

> The other words in these lines depend on the CPU.

> Nothing was fuzzed.

> The re-check supersedes conflicting results.

> With lock hardening, the fastest of seven one-thread `sched_yield` runs took 2515.9 ns.

> That is 30.8 ns (1.2%) more than the 2485.1 ns of a fresh stock boot.

> But it is only 1.0 ns more than a stock boot that had been up 21 hours with an idle qube from another test.

> The re-check couldn't separate these figures from differences between two stock boots.

The last four repeat the comparison already explained in the audit notes and summarized in the verdict table.

7. Would you open “Testing and verification”? Why or why not?

There is no collapsed section with that title in the supplied text. I would open the linked re-check record to examine the evidence behind the reversed HWP conclusion and the limits of the FPU measurements. Those are the two results most likely to influence a decision about defaults.
