BLOCKING: none

NON-BLOCKING:
- Changes since round 5. | The diff shows seven edits, and each is in RESPONSES-round-5.md: the new opening, the paragraph split before "In the cross-qube tests", "frequency test" without L3, "(30 each)", "names only", the reworded frequency sentence, and the two fold captions. The fold's code blocks are byte-identical to round 5. Two side effects are not itemised there. "I measured three of the four items … Both ran …" became one sentence with "these three items", which loses no fact. "12 MiB" left the comment entirely (next point). No change needed for the first.
- "12 MiB" was visible in round 5 and is now only in the record. RULES.md keeps numbers a reader may rely on, and also drops what repeats the linked page, so this is the author's call. | Optional: "Shared L3 on the first Xeon, with the two qubes pinned to separate P-cores that share its 12 MiB L3: cooperating processes passed 64 of 64 bits at 10 and 20 bits/s."
- Numbers in the opening paragraph: all match the record and the fold. | No change. The evidence for each:
  - **On by default:** the fold's `cleanstock-overhead.log` line carries `EAGER_FPU`. I also fetched that log at 99b92ef5, and the PV line has it too.
  - **Five runs, no signal:** five `GRAND_YMM=0/…` lines (three `covert`, two `passive`), and the README says "across all 5 covert + passive runs".
  - **`hdc=no` didn't close it:** `HDC) supported, disabled`, then `64/64 … bps=5.00 delta_mhz=388.72`.
  - **1.2 to 1.4%:** 2535.9/2505.2 = 1.0123 and 623.7/615.3 = 1.0137, which the README gives as "+1.2% min" and "+1.4% min".
  - **Machines:** two E-2386G, Rocket Lake, 6 P-cores, `smt=off`, KSM off and `xen-hypervisor-4.19.6-7.fc41` are in the README's environment rows A and B. The raw `bare-metal-a/meta.log` and `bare-metal-b/cleanstock-overhead.log` show `KSM=0` and `smt=off`.
  - **No hybrid CPU:** README, Item 1.
  - **Outside the opening:** "(30 each)" matches `QREXEC_30_MS` and the README's "30 sequential calls". The L3 caption matches `bps=10.00` and `20.00` at 64/64 and the README's "pCPU 2 vs pCPU 6".
- GPT and Gemini replacement lines: none is kept. I compared every visible sentence and fold caption with all GPT and Gemini critiques of rounds 1 to 5, by five-word sequences and then by hand. | No change required. The nearest overlaps:
  - **"alone didn't close the frequency channel":** this matches GPT's round-3 line "Disabling HDC alone didn't close the frequency channel". But the author's round-1 text already had "`cpufreq=hwp:hdc=no` alone doesn't close the frequency channel on this Xeon", so GPT reused the author's clause. It is also close to the posted Gemini sentence ("… alone did not close the cross-core frequency channel on Rocket Lake …"). If the judge wants more distance: "The frequency signal was still there with `cpufreq=hwp:hdc=no` set, and `spec-ctrl=lock-harden` made …".
  - **"32 to 35 of 64 bits right":** these are the author's round-1 words ("32 to 35 of 64 bits were right"). GPT's "the receiver got" and "consistent with guessing in these runs" are gone.
  - **"I didn't measure the signal or its cost on AMD":** this is the author's round-4 clause with "there" replaced. It is unchanged since round 5.
  - **Sentence 1:** it follows my round-5 line and the author's own row 1, not GPT's "on these Xeons".
  - **"names only":** my round-5 line.
- "… each left the receiver with 32 to 35 of 64 bits right, about the half that guessing would get." (W8, S2) "each" puts a range on every setting, but the runs gave 35 and 33 for `performance` and 32 for `desired:35`. The subject has eight words, and "the half that guessing would get" is hard to read. The sentence is true as it stands. | Optional: "In the three runs of the frequency test on the second Xeon with `xenpm set-cpufreq-cppc performance` or a fixed `desired` value, the receiver decoded 32 to 35 of the 64 bits correctly. Guessing gives about as many."
- First paragraph, W9 and T2: "no signal" and "the E-core item" appear before the text says what they are. The issue above the comment supplies both, so this is small. | Optional: "and five runs showed no cross-qube signal"; "so I didn't measure the issue's E-core item".
- Trade-off, the lead gives only the stock eager FPU result. The forced-off result (20 of 20, 64 of 64) is what shows the option matters where Xen leaves it off. Row 1 follows directly, and Ben objects to repetition ("reading descriptions feels like a burden, due to repetitiveness", https://github.com/QubesOS/qubes-core-admin/pull/905). Maintainers would take the shorter lead. | No change.
- Trade-off, "a dom0 hypercall loop" in the lead doesn't name `sched_yield`. The README's other loops moved less (`xen_version` 2238.6 against 2235.7 ns). "a … loop" stays within the evidence (T7), row 3 names the call, and a third identifier would break W11. | No change.
- Decisions the maintainers would agree with. | No change. Each with its evidence:
  - **Findings first** (T1, S1): PRS.md s. 8 example 3, "Nautilus adds `(2)`, and Thunar adds `(copy 1)`." (https://github.com/QubesOS/qubes-core-admin-client/pull/410); ISSUES.md s. 8, effect in sentence 1 (https://github.com/QubesOS/qubes-issues/issues/11250).
  - **Lead in table order:** this keeps T2.
  - **One unmeasured item per sentence, scoped to these tests:** SECURITY-WRITING.md s. 4.
  - **Shared L3 only in the fold:** it no longer stands in for E-core L2. Marek separates what holds on Xen from what matters for Qubes (https://github.com/QubesOS/qubes-secpack/pull/87).
  - **Commands with output in one fold:** ISSUES.md s. 2, fixed 42% with a code block against 28% without.
  - **HDC log lines folded:** the arbiter ruled this.
  - **One disclosure sentence:** https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338.
- Style check: I ran `style-check --kind comment --repo QubesOS/qubes-issues` on this text. It gives the same output as style-check.txt: exit 0, no FAIL, one WARN S6 on the closing line. | The form of that line is required, so the lane note needs its one sentence for the WARN.
- Thread: the GitHub API answered 403 (rate limit), so I couldn't re-read the thread for quotes or replies. | The judge's re-read right before the edit stands.

CHOICE: n/a. The artifact offers no options; the arbiter's three rulings are applied as ruled.

VERDICT: ready
