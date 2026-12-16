# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369/round-2/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes still share some other CPU resources. This request is about those resources, so that the reasoning behind `smt=off` covers them too." WITH "The same reasoning applies to other CPU resources that qubes still share."
- REPLACE "Unless I say otherwise, I measured everything on one bare-metal Intel Xeon E-2386G" WITH "Unless noted, all measurements used one bare-metal Intel Xeon E-2386G"
- REPLACE "a qube can see whether the qube that ran before it on the same core used AVX registers. It can't see what those registers held." WITH "a qube can detect AVX register use by the previous qube on the same core, but can't read the register contents."
- REPLACE "The L2 cache of an Intel E-core cluster: on 12th-gen and later hybrid CPUs, the E-cores in a cluster share an L2 cache." WITH "L2 cache: on 12th-gen and later Intel hybrid CPUs, E-cores in a cluster share an L2 cache."
- REPLACE "I didn't measure this, because I had no hybrid CPU." WITH "I had no hybrid CPU to test."
- REPLACE "My cost test couldn't tell a cost of about 1% apart from differences between boots." WITH "Boot-to-boot variation obscured any cost around 1%."
- REPLACE "The one clear result was a four-thread `sched_yield` loop under the HWP `performance` preset, which ran 2.7 to 2.9% slower." WITH "Only a four-thread `sched_yield` loop under the HWP `performance` preset showed a clear slowdown (2.7 to 2.9%)."
- REPLACE "This is a covert channel between cooperating qubes, and the documentation says Qubes OS can't prevent those." WITH "Qubes OS documents that it can't prevent such covert channels."
- REPLACE "It replaces the first record's figures for the HWP `performance` preset and for lock hardening." WITH "It supersedes the original figures for the HWP `performance` preset and lock hardening."
- REPLACE "Decisive lines from the re-check (selected lines)" WITH "Decisive lines from the re-check"
- REPLACE "This change isn't for `main`, because Xen 4.22 has no lazy mode and rejects the option." WITH "Exclude `main`: Xen 4.22 has no lazy mode and rejects the option."
- REPLACE "I based this on reading the source, not on a measurement." WITH "This is based on the source alone."
- REPLACE "Users of AMD systems on R4.3, which switch FPU state lazily by default, would get the per-core separation that `smt=off` is meant to give. Users of Intel 12th-gen and later hybrid laptops and desktops would get it too." WITH "Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid laptops and desktops would get the per-core separation intended by `smt=off`."

### Reader

1. This is a request to extend CPU isolation between qubes beyond disabling SMT. It proposes eager FPU switching on R4.3 and keeping different qubes off the same Intel E-core cluster. It also reports measurements of lock hardening and a clock channel without proposing changes to those defaults.

2. On systems where Xen switches FPU state lazily, including AMD systems on R4.3, a qube can tell whether the previous qube used AVX registers. It can't read their contents. On recent Intel hybrid CPUs, different qubes can share an L2 cache despite `smt=off`. The report didn't test either AMD or hybrid hardware.

3. The proposal enables eager FPU switching by default on R4.3 only. It also calls for scheduling qubes separately by E-core cluster, but leaves the implementation open.

4. Eager switching eliminated the observed AVX signal without measurable cost on the tested Xeon. Xen 4.22 already removed lazy switching. Cluster isolation would account for a shared cache that disabling SMT doesn't address.

5. I'd ask for measurements on an AMD CPU with the stock R4.3 defaults and confirmation of the scheduling behavior on a hybrid Intel CPU. How much usable CPU capacity would cluster isolation cost? I'd also ask to track the two proposals separately, since they need different fixes and have different levels of evidence.

6. I would have skimmed these sentences:

   > The same reasoning applies to other CPU resources that qubes still share.

   > Boot-to-boot variation obscured any cost around 1%.

   > Only a four-thread `sched_yield` loop under the HWP `performance` preset showed a clear slowdown (2.7 to 2.9%).

   > Qubes OS documents that it can't prevent such covert channels.

   > (This section is for developer use only. Please do not modify it.)

7. There is no “Testing and verification” section. I'd open “Decisive lines from the re-check” to see the eager versus lazy comparison, particularly because the tested CPU already uses eager switching by default.
