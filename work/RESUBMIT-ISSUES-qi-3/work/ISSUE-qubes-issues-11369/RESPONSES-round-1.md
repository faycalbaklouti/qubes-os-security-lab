# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11369

Revision after this round: Claude Fable 5.2 (the rewrite of all sections, the fold, the new title), Claude Opus 5.5 (refusal fallback for Fable in this turn: the lock-hardening sentences with the XSA-453 link, the split of the frequency sentence, the model line, this file).

G = gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, N-B1, O-B1, the frame "Qubes OS keeps the Xen defaults" and HWP. Fixed. The problem section opens with the observation: "Even with SMT off, one qube can detect CPU activity of another on Qubes OS 4.3.2." The four items are "parts of the Xen setup", and the frequency item says "A [Qubes patch](...1016-cpufreq-enable-HWP-by-default.patch) makes Xen use hardware P-states (HWP) on Intel CPUs by default." The E-core item is described as missing topology support, not a setting.
- G-B2, "never its data". Fixed with the critic's wording: "One qube detected activity in the other, and two cooperating qubes exchanged a test message. I didn't read memory contents or keys."
- G-B3 and O-B2, the AMD claim. Fixed. Value section: "On CPUs outside Intel family 6, AMD CPUs among them, eager FPU switching may prevent the register-use signal. I showed that only on Intel hardware and on an emulated CPU." The emulated Intel family 15 run is in the fold (10,410 of 134,472 reads with the signal, none of 5,083,001 with `spec-ctrl=eager-fpu=1`). The AMD run shows only the boot-log flag, and the text says so.
- G-B4 and N-B3, HDC and the performance setting. Fixed: scoped to "the Xeon", past tense, "With Hardware Duty Cycling turned off (`cpufreq=hwp:hdc=no`), 64 of 64 bits still arrived. With `xenpm set-cpufreq-cppc performance`, 35 of 64 arrived, about what guessing gives. I didn't measure the power cost of that setting."
- G-B5, N-B4, the E-core mechanism. Fixed: "Xen 4.19.6 reads CPUID leaf 0xB and not leaf 0x1F, so it doesn't know which E-cores share an L2 cache. With SMT off it would still run two qubes at the same time on such cores. I had no such CPU. In a virtual machine with two dies of four cores, Xen put all eight cores into one pool and one run queue." The solution section asks separately whether Qubes OS should keep qubes apart on such cores, for example with CPU pools, or wait for Xen.
- G-B6, lock-hardening numbers. Fixed with the critic's wording: "the fastest of five runs of a scheduler hypercall test took 1.2% longer with one thread and 1.4% longer with four. The mean start time of a qube rose from 6.925 to 7.008 s over three starts, and the qrexec call times overlapped."
- G-B7, no fold. Fixed: one fold, "Log lines: eager FPU switching, CPU frequency, lock hardening, core topology", with the SUMMARY and GRAND_YMM lines, the frequency DELTA lines, the Xen settings lines, the hypercall, qrexec and start times, and the topology lines. Each block starts with a `#` line naming its log file; the text says "The lines that start with `#` are mine." Every number in the problem section is in the fold, except the derived percentages, the CPU model and the Xen release, which are on the linked test record.
- N-B2, the 674,916,958 count. Fixed: removed. "With it on, the default on this CPU, the same tests detected nothing." The fold shows the matching runs (GRAND_YMM=0/198928366, 10/20 and 38/64 with no detected ones).
- N-B5, numbering against the test record. Fixed: the items are bullets without numbers, and the solution names each setting.
- N-B6, "finding by unknown". Fixed: "finding by a model not recorded".

## Non-blocking

- G-NB1, "several" and the test context. Fixed: "several" is gone; the test context is one sentence ("on an Intel Xeon E-2386G with Xen 4.19.6-7, SMT off and KSM off"). The lock item says "I tested no attack."
- G-NB2, sample counts. Fixed: "in 20 of 20 windows"; the big count is gone (see N-B2).
- G-NB3, "It is compiled in but off." Fixed: "Qubes OS builds Xen with it and leaves it off."
- G-NB4, "The numbers, sources and logs are in the test record and in the comment below." Fixed: "The test record has every measurement, the test programs and the logs." The comment is not referenced.
- G-NB5, one request in evidence order. Fixed: "Please evaluate which of these Qubes OS should enable by default and which it should document as an option:", three settings in the order of the evidence, and the E-core question as its own paragraph.
- G-NB6, circular value line. Fixed: "Users who keep sensitive work in its own qube would get stronger isolation between qubes." The generation range is gone ("Intel CPUs with E-cores").
- G-NB7, title, template, `[feat:mid]` and the maintainers' `security` label. Template and checklist kept. Title: Claude Fable 5.2 wrote "Review Xen defaults that let one qube observe CPU activity of another [feat:mid]", because the old title was written by Gemini 4 Neon (AGENTS.md: Gemini-written submitted text gets a Fable or Opus rewrite); it is a separate key in the queue item. The tag stays `feat`; the queue item gives the reason next to the maintainers' `security` label: the issue asks to change defaults, and the runs show activity and a cooperative message, not reading the data of another qube.
- G-NB8, evidence selection. Kept: forced versus stock settings, cooperating versus passive, measured overhead versus untested protection. Extra rates, L3 results, CPUID constants and tables stay in the test record.
- G-NB9, model line. Fixed (see N-B6).
- G-NB10, other D0 checks. No change.
- N-NB1, opening. Fixed (see G-B1).
- N-NB2, item 1 sentences and extra detail. Partly: the item is now short sentences. OpenSSL, PKRU, context-switch costs and other CPU families stay in the test record; the visible text keeps what changes the decision.
- N-NB3, HDC and the fixed `desired` frequency. Partly: HDC is named in words; the `desired` option stays in the test record, since the request already proposes "a fixed CPU frequency, for example with `xenpm set-cpufreq-cppc performance`".
- N-NB4, overhead qualifier, package release, KSM, percent spacing. Fixed: "the fastest of five runs of a scheduler hypercall test"; "Xen 4.19.6-7"; "KSM off"; "1.2%".
- N-NB5, non-parallel list. Fixed (see G-NB5).
- N-NB6, value section. Fixed: one sentence each for eager FPU switching, lock hardening with a fixed frequency (an option for users who accept the cost), and E-core CPUs.
- N-NB7, Gemini-written title and the comment rewrite. Title replaced (see G-NB7). The rewrite of the comment (issuecomment-7690500383) belongs to another lane; this lane's SUMMARY.md passes on what O-NB12 says about it.
- O-NB1, fold. Fixed: one fold in the body (see G-B7). The body doesn't link the comment, so the traces are not posted twice by this text; the comment lane decides what the comment keeps.
- O-NB2, item numbers. Fixed (see N-B5).
- O-NB3, item 4 cause. Fixed (see G-B5).
- O-NB4, "measured nothing there". Fixed: "I had no such CPU. In a virtual machine with two dies of four cores, Xen put all eight cores into one pool and one run queue."
- O-NB5, FPU covert result. Fixed: "The two qubes also exchanged 64 of 64 bits at 20 bits per second."
- O-NB6, "several" and the 9-digit count. Fixed (see G-NB1, N-B2).
- O-NB7, "They". Fixed: the sentence is gone.
- O-NB8, four limitation sentences. Kept, one short sentence per item: each item is a separate decision, and its limit belongs next to its result. "and that is all I tested there" is gone.
- O-NB9, what lock hardening protects. Fixed: "Xen added it against speculative race conditions ([XSA-453](https://xenbits.xen.org/xsa/advisory-453.html))." The advisory page says LOCK_HARDEN is off by default.
- O-NB10, value line for lock hardening. Fixed (see N-NB6).
- O-NB11, the hybrid question. Fixed: its own paragraph with a direct question.
- O-NB12, "12th generation and later". Fixed: "Intel CPUs with E-cores".
- O-NB13, model line and the Gemini title. Model line fixed; title replaced (see G-NB7). The S6 WARN on the one-line disclosure stays and is recorded in the lane note.
- O-NB14, the comment's two sentences. Out of scope: passed to the lane that rewrites the comment, through SUMMARY.md.
- O-NB15, quoted text. No change needed.

## Choice

All three critics chose option A of PLAN.md. A is kept, now with one fold of the deciding log lines.
