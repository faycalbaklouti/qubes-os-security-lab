# Council XEN-QI-9-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-9-issue/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube with a compromised kernel can make a host CPU stop running other vCPUs by setting a single-shot timer far in the future." WITH "A compromised qube kernel can stop a host CPU from running other vCPUs by setting a far-future single-shot timer."
- REPLACE "In one run, dom0 had a vCPU on that CPU and stopped responding." WITH "In one run, dom0 had a vCPU there and stopped responding."
- REPLACE "This needs Xen to use the TSC-deadline timer, which it does by default on CPUs that have one" WITH "This requires Xen to use the TSC-deadline timer, the default on supported CPUs"
- REPLACE "The overflow was shown on an upstream Xen release build under KVM with an emulated TSC-deadline timer, not on Qubes OS or real hardware." WITH "The overflow occurred on an upstream Xen release build under KVM with an emulated TSC-deadline timer, not on Qubes OS or real hardware."
- REPLACE "Run the scripts" WITH "Run"
- REPLACE "The XTF tests are `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`, and the unit test of the conversion is `verify_exp_u19_ver_unit`." WITH "XTF tests: `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`. Conversion unit test: `verify_exp_u19_ver_unit`."
- REPLACE "`stime2tsc()` sits at staging lines 1179-1199 of `xen/arch/x86/time.c`." WITH "See `xen/arch/x86/time.c:1179-1199` on staging."
- REPLACE "Separate runs showed that 64-bit HVM and PV guests can set such timers and reach the overflow." WITH "In separate runs, 64-bit HVM and PV guests set such timers and reached the overflow."
- REPLACE "PVH guests were not tested, though they use the same hypercall." WITH "PVH guests use the same hypercall but were not tested."

### Reader

1. A guest kernel can set a timer so far ahead that Xen converts it to a deadline in the past. Other vCPUs on the same physical CPU can then stop running. The report demonstrates this under KVM, not on Qubes OS or physical hardware.

2. Users on hosts with TSC-deadline timers enabled could see other qubes stall or dom0 become unresponsive if a compromised qube shares a physical CPU with them.

3. No patch is proposed here. The tested change saturates the conversion instead of letting it wrap, allowing the other guest to finish.

4. Saturation prevents a future deadline from wrapping into the past. Why this approach was chosen over other ways to bound the deadline is not stated.

5. Has this been reproduced on a stock Qubes host with a PVH qube and a hardware TSC-deadline timer? What action is requested from Qubes maintainers while Xen considers the report? I'd also clarify why the summary says no security impact was demonstrated when Xen classifies this kind of denial of service as a security issue.

6. I would have skimmed these sentences:
   - “XTF tests: `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`.”
   - “Conversion unit test: `verify_exp_u19_ver_unit`.”
   - “See `xen/arch/x86/time.c:1179-1199` on staging.”
   - “Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming.”
   - “Written with AI assistance: AI agents found and tested the bug and checked these facts, Claude Opus 5.5 wrote the text and GPT 6.3 Astra reviewed it.”

7. There is no “Testing and verification” section to open. I'd follow the proof links to understand how much of the observed CPU starvation depends on KVM's timer emulation.
