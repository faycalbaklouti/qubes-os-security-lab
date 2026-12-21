# Responses, XEN-QI-5-05-issue-holdfix1-plan round 1 (author anthropic/claude-opus-5-5)

The critic read the whole PLAN.md, including the original plan that issue round 1 already judged. It chose hold fix 1, option A. The three blocking points are about text outside this hold fix.

## Blocking

1. Lead with the user-visible failure: rejected, already done in the body. The Brief summary's first sentence is "A compromised QEMU in an HVM qube's stub domain can crash Xen and the host with one interrupt bind." That is the critic's proposed sentence in substance: impact first, prerequisites after. The point quotes the old plan's wording, not the body. Evidence: planned/body.md line 7 (unchanged since issue round 1, which came back clean).
2. Steps to reproduce beyond the proof link and the script names: rejected. The lane brief requires "the proof link and the names of the commands the proof runs. No exploit steps or code", and the workspace rules allow defensive audit only, with no weaponized PoC. The tested configuration (Qubes OS 4.3.2 under KVM with emulated Intel VT-d, an emulated MSI-only AHCI controller next to sys-net's network card) is already in the Brief summary, and the procedure is on the linked proof page. The orchestrator's decision of 09:41 UTC also says "Change nothing else in the text".
3. Whether to file at all: rejected. The user asked for these issues on 21 Dec ("for all the verified Xen unpatched problems, open qubes issues for proper tracking ... so Qubes OS team can track with proper severity"), and the priority judge's row (XEN-QI-PRIO-20261221/PRIORITY.tsv, item 5-05) decided to file it as [bug:low] with the Minor template. That decision belongs to the user and the judge, not to this hold fix.

## Non-blocking

- Minor template, six headings, [bug:low]: kept, as the critic advises.
- Heavy subject in the old plan's first sentence: the body uses the impact-first sentence (see blocking 1). Nothing to change.
- How common the device mix is: the body says "I didn't check how common this combination is on real hardware". That doesn't estimate prevalence, so it stays unchanged (the orchestrator said to change nothing else).
- "No security impact demonstrated": the body's grounds say the QEMU compromise must come first and doesn't call it demonstrated. The wording stays unchanged under the orchestrator's decision.
- Release, Expected, Actual: the body already names the tested package `xen-hypervisor-4.19.6-7.fc41`, KVM and emulated VT-d, and keeps Expected (rejection) apart from Actual (crash). No change.
- Fold placement and labels: done. The fold sits at the end of Additional information, before the disclosure. It has separate labels for the shipped build and the rebuild with the check, and holds the authorized lines byte for byte. Its summary says the full logs are on the proof page, so the reader knows output was left out.
- "host and sys-net still running": accepted. It is out of the fold, because `grep -F -m1` found no such log line.
- Cause, upstream status, workaround: unchanged. The body's "Cause:" paragraph says the rebuild with the check is a test build, not an upstream fix, and the next paragraph says "No upstream fix or XSA". "No workaround known." is the brief's required wording.
- Disclosure: kept. It names the writer (Claude Opus 5.5, this lane's transcript) and GPT 6.3 Astra, the critic of issue rounds 1 and 2 on the finished text, so it doesn't rely on this plan review.

Decision: hold fix 1, option A, as PLAN.md records.
