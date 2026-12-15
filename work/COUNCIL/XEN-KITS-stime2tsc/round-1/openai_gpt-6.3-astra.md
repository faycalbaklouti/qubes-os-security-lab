BLOCKING:
- `mail.txt:5–13` — “Any guest can stop a host CPU” and “it doesn't schedule any vCPU again” (W4, T7) | The opening presents an unrestricted, permanent effect as an observation. The supplied evidence covers a particular nested test and a finite observation period. [Security-writing guide, §§2–4](../inputs/prose/SECURITY-WRITING.md) requires the limits to be as precise as the impact. | Restrict the opening to the observed result and distinguish the broader inference.
- `mail.txt:8–10` — “dom0 stopped answering” (S4, T7) | The separate first-run log records SSH connection timeouts. It doesn't establish that dom0 stopped responding through every interface. | “In a separate run, SSH connections to dom0 timed out.”
- `mail.txt:15–18` — “So there is nothing to embargo” (W4, T7) | The earlier publication and the new observations are distinct. Xen's policy assigns disclosure handling to its security team and distinguishes public information from information still requiring coordination. citeturn576205view0 | State what was published and when. Leave the disclosure decision to Xen.
- `mail.txt:35–37` — The earlier RFC link | The [mail brief](../inputs/ctx-mail.md) explicitly excludes links to patches. The draft identifies its linked message as an RFC. | Remove the patch link. Retain a short historical reference if necessary.

NON-BLOCKING:
- `mail.txt:3` — Keep the subsystem prefix and sentence case. The [Xen guide, §5](../inputs/xen.md) supports that convention. A report doesn't need a patch-series marker or a GitHub priority suffix.
- `mail.txt:5–13` — The opening introduces implementation details before completing the impact statement (T1, T2). | Put the observed effect and test scope together. Move the implementation explanation out of the opening.
- `mail.txt:10` — “This needs Xen to use” (W7, S3). | Replace the ambiguous pronoun with an explicit subject.
- `mail.txt:15–18` — “our tracker” and “Please handle it however you like” (W10, T4, T5). | Use “the public tracker” and omit the invitation. The recipient already determines how to handle a report.
- `mail.txt:20–39` — The explanation, source-location table and historical discussion compete for attention (T2, T3). | Keep the distinction between the tested revision and the reviewed revision. Remove redundant narration. The [Xen reporting guide](https://handbook.xenproject.org/contribution/reporting-bugs.html) favors relevant information over exhaustive troubleshooting records. citeturn805706view0
- `mail.txt:34` — “The Viridian synthetic timers and the vLAPIC TSC-deadline MSR” (S2). | Shorten the subject or omit this secondary discussion.
- `mail.txt:38–39` — “have the same code” (W4, T7). | Identify this as a source comparison, distinct from testing those releases.
- `mail.txt:41–56` — Keep the numbered structure and short plain-text evidence excerpt rather than HTML folds. Xen accepts plain-text diagnostic information. I haven't independently validated the reproduction procedure or the underlying vulnerability. citeturn805706view0
- `mail.txt:58–62` — Keep the proposed remedy in words and distinguish the experimental build from an accepted upstream fix. The [mail brief](../inputs/ctx-mail.md) calls for a report without a patch.
- `mail.txt:64–66` — “I ran the test. The code path above comes from reading the code. I ran it only nested under KVM” (S6, T6). | “I tested only under KVM, not on bare metal. The explanation comes from source review.”
- `mail.txt:68–71` — Keep the separate evidence references and their dates. Treat `TRACKER_SHA` according to the stipulated publication process. The distinction between earlier and current evidence matters more than saving a line.
- `mail.txt:73–74` — Keep the disclosure on one physical line as required. Check attribution against the completed review records. The S6 warning concerns the mandated metadata format, not ordinary prose.
- D6: `--kind mail --sec` returned zero failures and one disclosure-length warning. Supplying `--title` separately produced a generic priority-suffix failure. The checker applies that rule to every supplied title, although the written suffix requirement concerns issues and PRs. Record the discrepancy rather than changing the Xen subject to satisfy a GitHub convention.

CHOICE: Send a patchless report to the Xen security team alone, with a factual account of prior publication. Prefer bounded observations over categorical claims and concise evidence over repeated explanation. Xen explicitly directs potential security reports to its security address, including cases where classification remains uncertain. citeturn576205view0turn805706view0

VERDICT: blocks submission
