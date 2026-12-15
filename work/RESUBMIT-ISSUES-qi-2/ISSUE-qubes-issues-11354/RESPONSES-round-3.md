# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11354 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 0, Gemini 4 Neon 2, Gemini 4 Carbon 0). Every point is answered below; "accepted" changes are in the round-4 body.

## Gemini 4 Neon

- B1 "Xen then keeps a lock ..." reverses cause and effect: accepted. "After Xen runs out of domain IDs, the next request to create a domain hangs instead of failing. Xen returns `-ENOMEM` to the request that finds no free ID, but it doesn't release the lock that creating and destroying domains need." The failing request now carries the lock leak (QubesOS/qubes-vmm-xen#226: "a failed `XEN_DOMCTL_createdomain` leaves Xen's `domctl_lock` held").
- B2 "Use a throwaway QEMU guest" is wrong, because `probe/nested-run.sh` starts the QEMU guest itself: accepted. "`probe/nested-run.sh` boots the hypervisor under test with a minimal dom0 in a QEMU guest on a KVM host, and the guest powers off when the test ends. Don't run the test program on a real Xen system, because it leaves the lock held." (nested-run.sh runs `qemu-system-x86_64 -enable-kvm`; `probe/init` ends with `poweroff -f`.)
- NB1 "The PR also tests this case" with the PR as actor and no result: accepted. "I also tested this case on Qubes OS 4.3.2 in a virtual machine, with packages built from `release4.3`. The next request didn't return within 90 s. With the fix, a test qube started and shut down afterwards (QubesOS/qubes-vmm-xen#226)." (#226 table rows 1 and 2.)
- NB2 the creation request as the actor that leaves the lock held: accepted. "With an explicit domain ID, Xen rejects the request with `-EINVAL` and also keeps the lock".
- NB3 five sentences, and "the 32,752nd domain created since boot is the one that fails": accepted in part. "R4.3 doesn't reuse domain IDs, so the 32,752nd attempt to create a domain since boot fails. Disposables and stub domains count too." The summary keeps four short sentences plus that note: it answers who hits this and when, which a maintainer needs to judge the priority.
- NB4 steps: where to run, the PV dom0 kernel, one action per step: accepted. The steps start from the proof folder, step 2 asks for "a Linux kernel that boots as a Xen PV dom0", and step 3 lists the four files the initramfs needs at the paths `probe/init` uses. A sentence after the steps says how to build the test program (`probe/xenpub` linked to `xen/include/public`).

## GPT 6.3 Astra

- NB1 the cause after the hang: accepted (Neon B1).
- NB2 the 32,752nd creation versus a created domain: accepted (Neon NB3). The threshold stays in the summary rather than moving to Steps, because it says when users hit the bug.
- NB3 "but I tested only the next creation request" repeats the limitation below: accepted. "I expect this to block qube starts and shutdowns until a reboot." The `libxl` and `qubesd` limitation stays in Additional information.
- NB4 name `/xen-privcmd.ko` and `/domctl-probe`: accepted, in step 3.
- NB5 "The PR also tests this case ...": accepted (Neon NB1).
- NB6 keep "From reading the code" for `main`: kept.
- NB7 keep Expected, Actual, the fold and the permalink: kept.
- NB8 headings, release, `[bug:mid]`, the title warning: kept. The title stays because the brief allows a title change only where the kind tag changed.
- NB9 the disclosure and `finding by unknown`: kept. The review list now adds Gemini 4 Carbon, which returned a valid review in round 3.

## Gemini 4 Carbon

- NB1 causal order in the summary: accepted (Neon B1).
- NB2 the 32,752nd request rather than a domain: accepted (Neon NB3).
- NB3 the untested-toolstack caveat twice: accepted (GPT NB3).
- NB4 framing of the QEMU guest and the missing paths: accepted (Neon B2, NB4). Step 1 says to decompress the hypervisor, step 3 names the in-initramfs paths, and the build note names the `xenpub` link that `domctl-probe.c` includes.
- NB5 "The PR also tests ..." and the README at dea665b, which says no Qubes system was booted: accepted. The sentence is now in the first person and past tense, and it points to QubesOS/qubes-vmm-xen#226, which holds that run and its own proof; the README at dea665b covers only the QEMU runs.
- NB6 keep the other decisions; update the review list after round 3: done, Gemini 4 Carbon added.

Visible words (style checker): 367 in round 3, 455 in round 4. The growth is the step detail that all three critics asked for (Neon NB4, GPT NB4, Carbon NB4) and the result of the explicit-ID run on Qubes OS (Neon NB1).
