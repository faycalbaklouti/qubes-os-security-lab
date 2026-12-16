BLOCKING:
- “with a client qube sending” (T1, T7) leaves the ordering question unanswered. | Ryrona2 asks whether client qubes start and stop in the required order. The client kept running throughout these tests (`startup-shutdown-counts.md:5`). `ISSUES.md` §1.10 requires answering the actual question. | State the limit explicitly: “We kept the client qube running, so these tests don't establish when client qubes start or stop relative to the firewall service.”
- “fail at start (broken Python import, 6 runs), every forbidden packet got through” (S6, T7) obscures when forwarding began and whether the failure persisted. | Nothing was forwarded before `qvm-start` returned in any of the ten runs. The six runs had repeated failures, distinct from the single failure and disabled service (`startup-shutdown-counts.md:13,43,60`). `SECURITY-WRITING.md` §4 requires precise conditions. | “No packets arrived before `qvm-start` returned. Afterwards, forbidden packets arrived in all six runs where the firewall service failed on every attempt.”
- “no connected qube can cause that failure” (W9, T7) makes an absolute claim. | The proof describes a locally injected failure and the startup sequence (`startup-shutdown-counts.md:43,58`). `PRS.md` §6, core-qrexec#192, favors stating the known limit on triggering a failure. | “We induced the import failure inside the firewall qube.”

NON-BLOCKING:
- “nothing forbidden got through … (10 runs) … (2 runs)” (W1, S11) uses an imprecise subject and two parentheticals. `ISSUES.md` §§4,6 favor observable results with their context. | “On Qubes OS 4.3.2, no forbidden packets reached the upstream qube during 10 shutdowns or two normal starts.”
- “is ordered after it but doesn't require it” (W7, S6) compresses the distinction between service ordering and successful startup. `ISSUES.md` §8, #11320, favors explaining the exact mechanism. | Give the reason its own sentence: “Networking can start even if the firewall service fails.”
- “That's the fail-closed request #2248” (W7, T3) leaves the requested behavior implicit. | Leave #2248 in the linked proof rather than adding a second reference, per D5.1 and `PRS.md` §5.
- Evidence placement and format (`ISSUES.md` §6; `PRS.md` §§5,7; D5.3, D6.9a). | Keep the direct address, plain prose and final disclosure. Move the pinned per-run link to the first result. Leave the detailed tables, package build and additional cases behind that link.

CHOICE: n/a

VERDICT: blocks submission
