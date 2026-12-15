# RESPONSES to the stopped arbiter attempt (GPT 6.3 Astra, "BLOCKING: none", "ready after the non-blocking changes")

Applied in the text that goes to the arbiter round (sha256 83a5b0625c738180816229fd9b8df6cfd3851ec2762f4d0c05f3a5d42ca3c5f5):

| Point | Outcome |
|---|---|
| "but I tested only an emulated Intel CPU" repeats | Fixed: removed; "I expect" and "I haven't tested AMD" stay. |
| "The first set failed the same two tests" is ambiguous | Fixed: "The first set also failed the one-vCPU and two-domU tests on stock, with 272 of 50,000 in the two-domU test. It passed them with the swapped build and fred=0." |
| "What a fix has to do:" | Fixed: "Proposed fix:". |
| Keep the rest | Kept. |

Also changed after the README council (EXP-U56-F01-WRITER-README round 4, Gemini 4 Neon B2 and Gemini 4 Carbon N1), because the old Qubes sentence overstated the precondition:

- "A compromised PV guest or stub domain could receive ..." became: "With control of the kernel of a PV guest or of a stub domain, an attacker could receive page-fault addresses of dom0 there on a FRED machine. From an HVM guest, that first needs an escape from the device model into its stub domain and control of the stub domain kernel." The Qubes paragraph also says that its other domains run in PVH or HVM mode unless a user switches one to PV, and that the R4.4 dom0 kernel was the victim, not a carrier of the bug.
- The mechanism sentences now say "Each faulting return that Xen reflects to the guest hands it stale event data. The data comes from the last ring-3 entry into Xen by a PV vCPU on that physical CPU, and 64-bit PV kernels run in ring 3 too."
- `regs` and `gregs` are named once ("Here regs is the fault frame, ... and gregs is the guest frame ...").
- "So I expect that one change to cover every reader of the slot" is replaced by the code fact "entry_from_pv() is reached only through entry_FRED_R3: after a hardware event from ring 3, which writes the slot itself, or after this redirect."
