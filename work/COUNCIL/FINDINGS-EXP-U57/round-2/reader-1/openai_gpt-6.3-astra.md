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
