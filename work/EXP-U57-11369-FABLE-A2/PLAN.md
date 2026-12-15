# PLAN: correct our comment 7690500383 on QubesOS/qubes-issues#11369, and answer @ryrona2

Item EXP-U57-11369-FABLE. The first version was Claude Fable 5.2's (attempt 3). Claude Opus 5.5 revised it and writes every text: the writer gate moved the lane to Opus 5.5 (15 Dec 10:13Z) while Fable 5.2 access is constrained (AGENTS.md, 15 Dec). This revision follows the user's direct steer for the reply (15 Dec, about 12:05 UTC, verbatim in `user-steer.md`). Facts: lane EXP-U57 (Claude Opus 5.5) and its published logs; Xen at tags RELEASE-4.19.6 and RELEASE-4.22.0; the Qubes OS page "Data leaks" (fetched 15 Dec 13:3xZ); Wikipedia's Arrow Lake and Lunar Lake pages ("Simultaneous multithreading (SMT) has been removed").

## Problem

Our comment of 14 Dec says the HWP `performance` preset closes the cross-core frequency channel and gives lock hardening a 1.2 to 1.4% cost. The re-check on the same CPU model refutes the first (a receiver that sleeps between short reads got 59 to 64 of 64 bits in nine runs) and can't separate the second from differences between boots. The comment has 1,100 visible words. @ryrona2 (not a member) answered on 15 Dec, quoting nothing: they offer a test on a 12th-gen hybrid laptop, ask whether microcode updates shouldn't fix this, and say "these walls of AI written text is very hard to understand". The user then told us how to answer them (the steer).

## Decision 1: where the correction goes (unchanged)

A: replace the body in place with a short current-state text, and post one short comment that answers @ryrona2 and names the main changes. B: edit only. C: keep the old text and append. A leaves no wrong statement on the page, and the reply tells the readers of the old text, since an edit sends no notification. All round-1 and round-5 critics chose A. Evidence: PRS.md section 5 (maintainers amend in place), qubes-core-vchan-xen#48 ("really hard to read"). Choice: A.

## Decision 2: the comment, current state only, cut where nothing is decided

The brief asks for "as short as the correction allows ... lead with what changed and the corrected numbers in one small table, then the measurement setup", and @ryrona2's complaint confirms it. Judged by the D0 checks, not a word target: every precondition that changes a decision stays. Order:
1. Frequency, the result that changed: neither `cpufreq=hwp:hdc=no` nor `performance` stops two cooperating qubes on separate cores; the three-row table (header keeps `xenpm set-cpufreq-cppc`); each row pools stock boots and the `hdc=no` boot; only a fixed `desired:35` kept both receivers from decoding (chance 32 of 64; one value, power not measured); a cooperative covert channel, which the Data leaks page says Qubes OS can't prevent; a non-cooperating sender wasn't tested.
2. Setup in two sentences, at most two code names each (bare-metal Xeon E-2386G, `smt=off`, R4.3.2, Xen 4.19.6-7, KSM off, two throwaway PVH qubes, no memory contents or keys read).
3. Lazy FPU between qubes on one physical core, activity only, not contents, only with eager switching off (the default on this CPU is on): passive 20 of 20 windows for AVX2 and SHA-512, also with PKRU enabled; covert 64 of 64 bits at 20 bit/s in four runs, and at 200 bit/s 60 and 62 with a sender that stays busy for a 0 bit, 38 and 18 with one that sleeps; eager on: nothing in 7.95 billion reads, no measurable cost. From the source, R4.3's Xen 4.19.6 defaults to lazy on AMD, Intel outside family 6 and some Atom and Knights models (no AMD machine); Xen 4.22 on `main` has no lazy mode and rejects `spec-ctrl=eager-fpu=1`.
4. Lock hardening, measured for cost only with a dom0 `sched_yield` hypercall loop, fastest of seven runs: one thread 1.2% slower than a fresh stock boot, but a stock boot up 21 hours with another test's idle qube as slow; four threads between the stock boots with the default request, 2.7 to 2.9% slower than both under `performance`; no consistent change in qrexec calls or qube starts.
5. No hybrid CPU for the E-core item; the record link.

Folds: the same three verbatim command outputs; fold L lists every covert run on both eager-off boots, all rates and both sender types.

## Decision 3: the reply to @ryrona2, built on the user's steer

Options: R1, the user's framing with the re-check's exact figures; R2, the round-4 text (no test wanted, microcode answered from the FPU mechanism); R3, R1 plus a paragraph on regular operating systems. Choice R1, as both round-5 critics chose: the account owner decided the message. R2's checked facts that fit stay; R3's claim about other systems goes, since the record tested only Xen. Order (D5.1, answer first):
1. The test offer in one sentence (T1), the apology, the link to the comment above and its two main changes (`performance` doesn't close the clock channel; the lock-hardening cost can't be separated from differences between boots).
2. The basis: the issue proposes walling off CPU features that are risky for side channels, which completes the reasoning behind `smt=off` by default. Microcode updates are the better fix for actual CPU bugs, but the two measured channels need no bug (one core's load changes another core's clock; lazy FPU switching in Xen shows whether the previous qube used AVX). The Data leaks page says Qubes OS can't prevent all leaks (link to `/en/latest/`).
3. Lazy FPU: eager is the default on the tested Xeon, so lazy was turned on for the test; two cooperating qubes on one core passed 64 of 64 bits at 20 bit/s in four runs and 60 and 62 of 64 at 200 bit/s with a busy sender (the user's "95%" is the first measurement's 61 of 64); a qube also saw another qube's AVX use without its help; eager switching stopped both at no measurable cost; it's the default on 12th-gen Intel and the only mode in Xen 4.22, so the item is about R4.3 on AMD and other CPUs with a lazy default.
4. E-cores: probably another risk; the E-cores in one cluster share an L2 cache (the issue's premise), and `smt=off` doesn't separate them; Arrow Lake and Lunar Lake have E-cores but no Hyper-Threading, so `smt=off` has nothing to turn off there; not measured.

Test offer: T1, nothing to run now. T2 (our scripts as root in their dom0) breaks maintainer-review 0b.9, since nobody has run the published scrubbed form. T3 (`xl info -n`, `xen-cpuid -p`) can't show leaf 0x1F handling, per the README's topology section; a raw CPUID dump outside Xen could show leaf 0x1F, but not whether qubes on E-cores can sense each other.

## Decision 4: no pull request (unchanged)

No `spec-ctrl=eager-fpu=1` default for `release4.3`: the AMD case it changes is neither shown nor costed on AMD, the issue asks maintainers to decide, and marmarek asked for no minor PRs (QubesOS/qubes-vmm-xen#230).

## Decision 5: record and first record (unchanged)

Publish the re-check record first (README by Claude Opus 5.5 that shows every number of both texts), then the tracker fix on the first record's page and its index row. style-check `--kind issue` on both pages.

## Queue and disclosure

Two items. EXP-U57-11369-FABLE: `comment-edit` of 7690500383, with the live body's sha256 (02f83b18..., checked 15 Dec 13:2xZ), so the executor refuses if it changed. EXP-U57-11369-FABLE-reply: `comment` on #11369, posted only after the edit, because it links "my comment above". The comment ends `Written with AI assistance (first measurements, number check and first version of this comment by Gemini 4 Neon; re-check, source reading and this text by Claude Opus 5.5; ...)`; the reply's line says "reply by Claude Opus 5.5 from my notes" for the owner's part. Both name every critic of the final rounds.

## Tag, supersedes

Tag unchanged here: the re-check narrows the FPU item to R4.3 and refutes `performance` as a fix, but leaves the kind (`feat`) and the maintainers' `security` label; a judge re-judges. This item supersedes EXP-U57-comment-7690500383-edit and TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383 (both held).

## Council

Rounds 1 (plan) to 4 (texts) are recorded. The steer and the cut changed both texts, so round 5 judged this plan, and round 6 on judge the texts until clean.

## Choice after round 5

A, R1 and T1, no PR, as both valid critics chose (Gemini 4 Carbon timed out). Every point is answered in round-5/RESPONSES.md: the 200 bit/s figures carry their sender condition and fold L shows all runs; the reply drops the claim about programs on other systems and puts the test answer and the change note first; the lock-hardening paragraph keeps its round-4 preconditions, so the comment is near 500 visible words instead of the 300 first planned.

## Lane A2 (moved from lanes4, 15 Dec 21:3xZ; writer Claude Opus 5.5, the writer gate's choice while Fable 5.2 is constrained)

Rounds 6 to 12 judged the texts; round 12 was clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all "ready") but its points were never answered. The decisions above stand: in-place edit plus one reply, R1 built on the owner's steer, T1, no PR. This lane changes only what round 12 found and what the record needs:
1. Reply, paragraph 2: "I measured two such leaks." becomes "My comment above describes two such leaks." The sentence can't simply go (GPT's suggestion), because "In one" and "In the other" need it, and the owner asked the reply to say what the long comment shows.
2. Reply, paragraph 4: the 13-word subject "Lunar Lake chips and most Arrow Lake chips (all but the U series)" (Gemini 4 Neon, S2) becomes a short subject with the chips after the verb.
3. Both disclosure lines name Claude Opus 5.5 among the reviewers too, since it was a valid critic in the plan round (round 1), and they name the critics of the final round.
4. No other wording changes, so the final round judges only these changes against the same inputs.
Council: round 12's RESPONSES.md goes into the round-12 folder of EXP-U57-11369-FABLE. The final round runs as item EXP-U57-11369-FABLE-A2, round 13, so the record reads as one sequence. Queue: EXP-U57-11369-FABLE-A2 (comment-edit of 7690500383, with the live body's sha256) and EXP-U57-11369-FABLE-A2-reply (comment, posted only after the edit).
