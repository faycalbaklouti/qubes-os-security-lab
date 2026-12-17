# Council FINDINGS-XEN-CPU-SIDECHAN-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 23 cuts applied, 1 not found | - | - | 71 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-XEN-CPU-SIDECHAN-20261217/round-1/cut-docs-prose.patch` (23 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The option was also checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with an AMD Zen 2 CPU identity:" WITH "In a Qubes R4.3 Xen 4.19.6-9 VM with an AMD Zen 2 CPU identity,"
- REPLACE "It was checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with an AMD Zen 2 CPU identity:" WITH "On booting Qubes R4.3 Xen 4.19.6-9 in a VM with an AMD Zen 2 CPU identity,"
- REPLACE "It was checked by booting the Qubes R4.3 Xen 4.19.6-9 in a virtual machine with the Intel CPU of its host, family 6 model 0xAD." WITH "The boot test used Qubes R4.3 Xen 4.19.6-9 in a VM with its host's Intel CPU, family 6 model 0xAD."
- REPLACE "It is hardening that Linux adopted in 2016 on every x86 CPU, AMD included, and that Xen 4.22 made the only mode." WITH "Linux adopted it on all x86 CPUs, including AMD, in 2016. Xen 4.22 made it the only mode."
- REPLACE "A verification on 17 December ran the lazy FPU test again on the current R4.3 build and boot-tested the hardening options. Its verdict on every claim is under [Verification of 17 December 2026](#verification-of-17-december-2026)." WITH "[Verification of 17 December 2026](#verification-of-17-december-2026) covers every claim, the lazy FPU retest on the current R4.3 build and the hardening boot tests."
- DELETE "Each row names the attacks a setting is about, what the Qubes OS defaults already stop, and what is left."
- REPLACE "It does nothing against what stays in a core across a switch or what all cores share, and most rows are about those." WITH "Most rows concern state that survives a switch or is shared across cores. Neither is protected by `smt=off`."
- REPLACE "The verification of 17 December added boot tests and test runs in a nested Qubes OS dom0, which [its section](#verification-of-17-december-2026) lists." WITH "The [17 December verification](#verification-of-17-december-2026) added boot tests and runs in a nested Qubes OS dom0."
- REPLACE "Eager switching closes the one window Xen itself creates, stale state left loaded across a switch, and nothing else." WITH "Eager switching closes only the window Xen creates by leaving stale state loaded across a switch."
- REPLACE "A second, wider analysis of the same defaults was checked on 17 December against the R4.3 code, by boot tests and by test runs in a nested Qubes OS dom0. Its claims are listed below with the verification's verdict, which replaces the analysis wherever the two differ." WITH "We checked a second, wider analysis against the R4.3 code, boot tests and runs in a nested Qubes OS dom0. The verdicts below supersede any conflicting claims."
- DELETE "(found during the verification) "
- REPLACE "The analysis also covered cache allocation and colouring, `tsc_mode`, Rowhammer, GPUs and firmware as background. It made no claim there, and nothing in them was checked further." WITH "The remaining background topics in row 13 made no claims and received no further checks."
- REPLACE "So this shows Xen's own choice of FPU mode and its effect, on the real Xen build, but not AMD hardware behaviour." WITH "This shows how the shipped Xen build selects FPU mode and what that does, not how AMD hardware behaves."
- REPLACE "About half the windows show the signal because the sending domain runs AVX half of the time." WITH "The sender runs AVX half the time, so about half the windows show the signal."
- REPLACE "For the Intel stock PVH run, the console kept 140 of the 200 per-window values. The total line of the receiver covers all 200." WITH "For Intel stock PVH, the console kept 140 of 200 window values, but the receiver's total covers all 200."
- REPLACE "KSM, which merges identical memory pages, was off (`ksm_run=0`), and QEMU ran with `mem-merge=off`" WITH "KSM was off (`ksm_run=0`), and QEMU ran with `mem-merge=off`"
- REPLACE "Some names were replaced in the logs and scripts, and nothing else in them was changed:" WITH "Only these names were replaced in the logs and scripts:"
- REPLACE "The per-window scores were computed during the verification with the method given at the top of `rx-pattern-scores.txt`. That script isn't included." WITH "The scoring script isn't included. `rx-pattern-scores.txt` describes its method at the top."
- DELETE "Three boot options in our workarounds do what the pages say, on the Xen of Qubes OS R4.3, version 4.19.6-9."
- REPLACE "These are Xen's own reports of its settings at boot, in a virtual machine under KVM. They don't show the flushes happening at run time, and nothing here ran on real AMD hardware." WITH "These KVM boots show Xen's reported settings, not runtime flushes. None ran on real AMD hardware."
- REPLACE "Xen parses the command line before its console starts, so the message about a rejected option doesn't reach the serial log. That is why c3 and c5 show no error, only the unchanged settings." WITH "Xen parses the command line before its console starts, so c3 and c5 log unchanged settings but no rejection message."
- REPLACE "With the AMD identity, the CPU underneath is still Intel, and it has no SVM, so Xen offers no HVM guests there. The settings Xen chooses for the identity come from its own code. The hardware behaviour underneath isn't AMD's." WITH "Xen chooses settings for the AMD identity, but the Intel host lacks SVM, so Xen offers no HVM guests. The hardware behaviour is Intel's."
- REPLACE "Host names, lab paths and the name of the lab were replaced in the logs and scripts. Nothing else in them was changed." WITH "Only host names, lab paths and the lab name were replaced in the logs and scripts."

### Reader

1. The audit reviews which Xen CPU protections Qubes OS 4.3 should enable by default. It recommends eager FPU switching because the tests showed that one qube could detect another qube's AVX activity. It found no comparable reason to change the other three defaults.

2. On systems where Xen switches FPU state lazily, a qube can tell whether the previous qube on the same core used AVX registers. The tests showed activity, not register contents. The default behavior on actual AMD hardware under Xen remains untested.

3. It updates the advisory, workarounds and audit notes with results from Xen 4.19.6-9. It adds two proof pages, documents which boot options Xen recognizes and corrects earlier claims about CPU mitigations. It doesn't change Xen or Qubes defaults.

4. Eager switching eliminated the observed signal and follows the direction Linux and Xen have already taken. The Xeon tests found no measurable cost, though the cost on AMD remains unknown. The other proposed changes lack evidence of a corresponding attack under the configuration reviewed.

5. I'd check four things before merging:

   - Does the evidence support the claim that Qubes blocks *every* cross-domain CPU attack covered by a Xen advisory? That conclusion is broader than the reported tests.
   - Why does the advisory say an empty invalid-option check means Xen accepted every option when the boot-test record says rejected options can produce no message?
   - Does the audit distinguish consistently between settings reported at boot and protections verified at runtime?
   - Can a reader reproduce the 19-of-19 pattern score from the published data without the omitted scoring script?

6. I would have skipped these sentences because they repeat information, describe the review process or add little to the merge decision:

   - “This review cites each attack's requirements and results and omits attack steps.”
   - “And two to four new hardware bugs arrive each year.”
   - “New hardware bugs keep coming, two to four a year since 2023.”
   - “Those checks are under "Live check".”
   - “We checked a second, wider analysis against the R4.3 code, boot tests and runs in a nested Qubes OS dom0.”
   - “The verdicts below supersede any conflicting claims.”
   - “Nothing from it was sent upstream: the one default change it supports is the one [our comment on the issue][c16] already recommends.”
   - “The remaining background topics in row 13 made no claims and received no further checks.”

7. Yes. I'd want to see which conclusions come from real hardware, which come from a simulated CPU identity and which come from source inspection alone. There isn't a collapsed “Testing and verification” section in the supplied text, so I'd use the verification table and linked proof pages.
