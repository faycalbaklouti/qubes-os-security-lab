BLOCKING:
- “one sentence on the observed driver effect” (W4, S4, T7) | The harness demonstrated an exception in the library. The driver behaviour comes from reading source; no unikernel was tested. `SECURITY-WRITING.md` §4 and D3.6 require that distinction. | Write “In mirage-net-xen 2.1.9, `rx_poll` catches and logs callback exceptions.” Link the source and state that the driver was not tested.
- “the harness and the patch with the proof link” | The plan offers a patch despite stating that nothing ran in a unikernel. `clear-human-communication` §0 explicitly requires end-to-end proof for an issue offering a patch. | Keep this a bug report. Link the harness evidence without offering the patch until its end-to-end verification is complete.

NON-BLOCKING:
- Maintainer preferences lack direct links (C1.3). The supplied norms describe Qubes repositories, not Mirage, and I could not independently retrieve the cited issues. | Link [#513](https://github.com/mirage/mirage-tcpip/issues/513), [#530](https://github.com/mirage/mirage-tcpip/issues/530), [#537](https://github.com/mirage/mirage-tcpip/issues/537) and [#446](https://github.com/mirage/mirage-tcpip/issues/446) in the plan. Distinguish the reported examples from a confirmed maintainer requirement.
- “`Ndpv6.handle` raises `Invalid_argument` ... and `Ipv6.input` ... so the exception reaches ...” (W11, S6, T6) | Keep the searchable function name and `[bug:low]` in the title. Open with “The IPv6 stack raises an exception instead of dropping some malformed packets.” Put the caller and its source permalink in the next sentence.
- “a short list of the six packet shapes” (S7, T7) | Keep the parallel list if it distinguishes the cases more clearly than the trace. Otherwise use the trace alone. Avoid duplicating the exception text.
- “run A only” (D3.5, D3.7) | Include the exact harness command, decisive failure output and successful control in one plain fold. Link the full log and tested revision. Leave the build narrative and patch results on the proof page. D2.6's bold testing spoiler applies to PRs.
- “still pins” (W4, T7) | Delete the downstream claim outright. A minimum dependency version does not establish the installed version.
- “on request” (T4) | Omit the conditional offer and internal PR pause. Keep the issue focused on the exception.
- “the AI sentence” (D6.12) | Specify what AI did and what was checked manually, if anything. Put the sentence last and the per-step model record on the proof page.
- “Upstream main unchanged” and the issue snapshot (T5, T7) | Keep these as internal freshness checks. Edit the existing issue in place without publishing tracker metadata or an editing history.

CHOICE: A, revised as above. It gives readers the symptom, affected cases and supporting evidence without requiring a separate visit to the proof page. B sacrifices reproducibility for brevity. C preserves redundant results and investigation history. The cited Mirage examples support the proposed direction as described in the plan, but their contents remain independently unverified.

VERDICT: blocks submission
