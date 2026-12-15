# RESPONSES, council EXP-U56-F01-WRITER round 3 (mail)

Valid critiques: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (3 blocking). Gemini 4 Carbon timed out at 900 s (not counted). An earlier attempt of this round hit a gateway outage and is kept as `round-3-attempt-1`.

## GPT 6.3 Astra

| # | Point | Outcome |
|---|---|---|
| B1 | Table mixes the two sets; "the second set reproduced these failures" | Fixed: the table is the second set only and says so (409 and 12); the first set (272), the published-steps rerun (9), the R4.4 hypervisor and staging are described separately below it; the excerpt is named as the stock dom0 run of the second set. |
| B2 | "nothing else", "only when", "covers every reader" are exhaustive | Fixed: "in these tests, each faulting return disclosed one event-data value"; the fixup and VM-exit limits are marked "From reading the code"; "only when" is replaced by the general condition with the scheduling case as an example; "So I expect that one change to cover every reader of the slot." |
| N1 | "gives" in the subject | Fixed: `x86/fred: #PF on ERETU can leak other domains' fault addresses to PV guests` (75 characters, under Xen's 80). |
| N2 | "By the code" | Fixed: "From reading the code, I expect ..."; the support claim names its source (docs/misc/xen-command-line.pandoc, the fred option). |
| N3 | R4.4 sentence | Fixed: "I reproduced the leak in the emulator with the hypervisor and dom0 kernel of the R4.4 development packages, but not on an installed Qubes OS system"; the R4.4 counts moved next to the other results. |
| N4 | Move the call chain, build configuration and test descriptions to the proof page | Rejected: Xen's AGENTS.md 5.4 asks the report itself for "the path from the entry point to the fault" and "how far it was verified: what was read, what was run"; Stefano asked for "a short description and a reproducer" (msg01088). The chain is five short steps and the setup block four lines. |
| N5 | Branch hashes only on the proof page | Rejected: AGENTS.md 5.4 asks for "the affected versions and architectures, and the commit that introduced it" in the report; they stay in one paragraph. |
| N6 | Hardware limit once; drop the untested xl prediction | Fixed: the prediction is gone. Three different limits stay, each once: emulator only (opening), AMD untested (support paragraph), no installed Qubes OS system (Qubes paragraph). |
| N7 | Excerpt markers, interpretation outside | Fixed: `[...]` in the block; "nine leaked[] lines with dom0 kernel addresses left out" before it. |
| N8 | Drop the no-patch sentence | Fixed: removed. |
| N9 | Model line, subject check | No change: one physical line (checker rule); subject checked without --title. |

## Gemini 4 Neon

| # | Point | Outcome |
|---|---|---|
| B1 | Mixed sets, false reproduction claim for the dom0 test | Fixed as in Astra B1: the dom0 test ran in the second set and in the published-steps rerun with first-set images, and the mail now says exactly that. |
| B2 | Staging named without its results | Fixed: "failed the one-vCPU test and gave 3 of 20,000 in a two-vCPU test. The two-domU and dom0 tests didn't run on it, because the Xen 4.22 tools in the test image don't work on 4.23-unstable." |
| B3 | "only when descheduled" is too narrow (a fresh vCPU can reach ERETU before its first ring-3 event on that CPU) | Fixed: "It is the event of another PV vCPU when that vCPU took a ring-3 event on the CPU more recently, for example while the guest was descheduled between its iret hypercall and the ERETU." |
| N1 | Qubes note too early with numbers; 32-value cap; S2; "therefore" | Fixed: the Qubes paragraph has no counts; the R4.4 counts sit with the results; the test list says the guest "records up to 32 distinct ones"; "therefore" removed. |
| N2 | Five repetitions of the emulator limit | Fixed as in Astra N6. |
| N3 | Narration; R4.4 hypervisor in both sets | Fixed: "I read the code ..." and the per-build sentences condensed into one; "Both sets also booted the hypervisor of the Qubes OS R4.4 development package". |
| N4 | Fail line dropped silently | Fixed: kept in the excerpt. |
| N5 | W11, S11, W12, S2 | Fixed: the location is two sentences; each path step has one parenthetical; "under the Xen security policy", "page-fault addresses of dom0", "the XTF example, selftest, ..."; the privilege condition is its own sentence. |
| N6 | VM-exit wording; one-vCPU test description | Fixed: "exit to Xen through VM exits"; "a PV guest loads its LDT with MMUEXT_SET_LDT and returns to a code segment in it before Xen has mapped the LDT page" (tests/pv-ldt-return/main.c: MMUEXT_SET_LDT once per phase, lazy mapping). |

## Gemini 4 Carbon

Timed out at 900 s. Not counted.
