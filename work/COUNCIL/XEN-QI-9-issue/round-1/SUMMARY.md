# Council XEN-QI-9-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-9-issue/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In one test run dom0 had a vCPU on that CPU and stopped answering." WITH "In one run, dom0 had a vCPU on that CPU and stopped responding."
- REPLACE "The overflow was shown on a release build of upstream Xen running under KVM, which emulated the TSC-deadline timer, not on Qubes OS or real hardware." WITH "The overflow occurred on an upstream Xen release build under KVM with an emulated TSC-deadline timer, not on Qubes OS or real hardware."
- REPLACE "Disassembly of the Qubes R4.3 build (4.19.6) shows the same unchecked shift in the conversion." WITH "The Qubes R4.3 (4.19.6) disassembly shows the same unchecked shift."
- REPLACE "The other vCPUs on that host CPU, dom0's included, keep running." WITH "Other vCPUs on that CPU, including dom0's, keep running."
- REPLACE "in the 40 seconds the test waited" WITH "during the 40-second test"
- REPLACE "With a conversion that saturates instead of wrapping, the pinned guest finished in 2 seconds." WITH "With saturation instead of wrapping, the pinned guest finished in 2 seconds."
- REPLACE "Upstream Xen has no fix, and no XSA up to XSA-552 of 15 Dec." WITH "No XSA through XSA-552 (15 Dec) covers this."
- REPLACE "Three Qubes patches on release4.3 (0304, 0305 and 0603) touch `xen/arch/x86/time.c`, but none changes the conversion or the timer programming." WITH "Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming."
- REPLACE "Under Xen's own rules a guest that denies service to the host is a security issue, so an XSA is possible." WITH "Xen treats guest-induced host denial of service as a security issue, so an XSA is possible."

### Reader

1. A qube with a compromised kernel can set a timer so far ahead that Xen’s deadline calculation overflows. Other vCPUs on the same host CPU stop running, potentially leaving dom0 unresponsive. This was demonstrated under KVM, not on Qubes OS or physical hardware.

2. Users running Xen with the TSC-deadline timer enabled are potentially affected. A malicious guest can deny CPU time to other guests or dom0 sharing that CPU.

3. No change is proposed for merging. The report describes a successful test using saturation instead of wrapping.

4. Saturation prevents the conversion from turning a distant future deadline into one in the past.

5. Can this be reproduced on a stock Qubes installation with a PVH qube? Has Xen proposed a fix upstream? What action is being requested from Qubes maintainers while Xen investigates?

6. I would have skimmed or skipped these sentences:

   - “The XTF tests are `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`, and the unit test of the conversion is `verify_exp_u19_ver_unit`.”
   - “No XSA through XSA-552 (15 Dec) covers this.”
   - “In staging 4d908c5ec8 of 18 Dec and in stable-4.22 59e7e39179, `stime2tsc()` passes the time difference to `scale_delta()` with no upper bound.”
   - “`stime2tsc()` sits at staging lines 1179-1199 of `xen/arch/x86/time.c`.”
   - “stable-4.19 f671f965a5 clamps the difference only at 0.”
   - “The `VCPUOP_set_singleshot_timer` handler in `xen/common/domain.c` (staging lines 2263-2288) checks only for a time already in the past.”
   - “Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming.”
   - “Which Qubes hosts lack the TSC-deadline timer was not checked.”
   - “Written with AI assistance: AI agents found and tested the bug and checked these facts, Claude Opus 5.5 wrote the text and GPT 6.3 Astra reviewed it.”

7. There is no “Testing and verification” section to open. I would open the linked proof pages to see how closely the emulated environment represents a normal Qubes installation.
