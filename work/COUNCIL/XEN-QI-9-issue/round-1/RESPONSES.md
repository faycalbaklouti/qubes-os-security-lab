# Responses, XEN-QI-9-issue round 1 (author anthropic/claude-opus-5-5)

Critic and reader: openai/gpt-6.3-astra. RESULT: clean, 9 cuts applied, 0 not found, lead restated.

## Cuts

1. "In one run, dom0 had a vCPU on that CPU and stopped responding.": accepted, same fact.
2. "The overflow occurred on an upstream Xen release build under KVM with an emulated TSC-deadline timer, not on Qubes OS or real hardware.": shorter wording accepted, but "occurred" is restored to "was shown". "Occurred on X, not on Qubes OS" says the overflow doesn't happen on Qubes OS. The fact sheet doesn't support that: Qubes OS was not tested (Evidence tier line), and the next sentence says the Qubes build has the same unchecked shift. The claim is about where it was shown, so the claim stays as it was.
3. "The Qubes R4.3 (4.19.6) disassembly shows the same unchecked shift.": accepted.
4. "Other vCPUs on that CPU, including dom0's, keep running.": accepted.
5. "during the 40-second test": accepted.
6. "With saturation instead of wrapping, the pinned guest finished in 2 seconds.": accepted.
7. "No XSA through XSA-552 (15 Dec) covers this.": accepted. The "no fix upstream" fact stays in the report paragraph ("No advisory or fix is public as of 21 Dec") and in the staging and stable refs.
8. "Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming.": accepted.
9. "Xen treats guest-induced host denial of service as a security issue, so an XSA is possible.": accepted, same fact as the fact sheet's line on Xen's own rules.

## Reader

- Answer 6, sentences the reader would skip:
  - Steps item 3 (XTF and unit test names): kept. The brief requires the names of the commands the proof runs in Steps to reproduce.
  - "No XSA through XSA-552 (15 Dec) covers this.", the staging and stable-4.22 sentence, the line pointer, the stable-4.19 clamp and the hypercall handler sentence: kept. They are the upstream status with its refs that the brief requires in Additional information, and they map the code to the two Qubes releases (4.19 for R4.3, 4.22 for R4.4).
  - The Qubes patches sentence: kept. It tells the maintainer that the Qubes patch queue leaves this code alone, which decides whether R4.3 is affected (D3.7, affected releases).
  - "Which Qubes hosts lack the TSC-deadline timer was not checked.": deleted. It holds no required fact, and the precondition sentence already says the timer depends on the CPU.
  - The disclosure sentence: stays, as always.
- Answer 5 questions. PVH on a stock Qubes install: stated as not tested (Additional information). An upstream fix: none public as of 21 Dec (stated). What is asked of Qubes maintainers: tracking only, and the fact sheet has no wording for a request, so no sentence was added (T6, the text is not its own subject).

## Result

No removed fact was restored; one claim's modality was restored (cut 2), and one sentence the reader skipped was deleted. The text changed after this round, so it goes to round 2 on the exact text that will be queued (qubes-submission-council 5b).
