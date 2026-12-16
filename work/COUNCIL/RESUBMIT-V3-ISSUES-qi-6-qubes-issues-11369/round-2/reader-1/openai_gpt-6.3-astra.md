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
