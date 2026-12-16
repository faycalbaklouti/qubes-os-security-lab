# PLAN: mirage/mirage-net-xen#128 (issue-edit, [bug:mid])

## Problem
A misbehaving netfront (a client qube when Netif is the backend, as in qubes-mirage-firewall) can make the backend queue more RX requests than the ring has slots, and some ring values a peer writes end `Netif.listen` or reach `Lwt.async_exception_hook` instead of being logged and dropped. The body we posted on 12 Dec is accurate, but at 900 visible words it is three times the size of anything else in this repository, and it reads like a lab report.

## Thread state
No comments, no linked PR, no maintainer word yet; nothing quoted. palainp maintains this and the firewall, and asked us (forum post 44428/101) to file issues first and wait before sending PRs, so the issue stays a report with no PR and keeps saying the patches are notes.

## Evidence (all on the proof page)
Harness tier only: the real mirage-net-xen 2.1.9 (`03d7ac1`) and shared-memory-ring 3.2.1 code compiled with a mocked Xen layer. Never run in a unikernel or on Xen. Proof: tracker `proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md` (table T1-T6, `netif-harness.log`, scripts, patches).

## Options for the text
A. Keep the current body and cut only the code-diary parts (which function sits on which line) and the long fold. Small diff on a thread nobody answered yet, but it keeps a five-row table plus four paragraphs of line-by-line cause.
B. Short report in the repository's style: one lead paragraph with the symptom and who hits it, the five-row table as the one example (each row is a separate observed failure, so the table is the shortest correct form), one sentence of cause with one permalink for the first row (the one that matters most), one line each for the other cause pointers, the scope limit (harness only), and the issue-first sentence with the proof link. One fold with only the decisive harness lines (stock vs patched result lines).
C. Split into one issue per row. One problem per issue is the rule, but new issues are stopped for non-security bugs (user, 14 Dec), so this is out.

## Maintainers' preference (evidence)
Human issues here are short prose plus the log that shows the failure: hannesm's #39 ("regression: exception End_of_file", two log blocks and one sentence), #122 (prose only), palainp's PR #119 (prose with iperf output in code blocks, no headings, no folds). No issue in the repository uses headings or tables of code pointers. So B, with the table kept because it replaces five paragraphs.

## Decision (to confirm after round 1)
B. Title unchanged: it already states the symptom and keeps `[bug:mid]`. Proof link to the tracker README; the full log stays there. Ends with the one-sentence AI disclosure.

## Decision after round 1
B, revised as in round-1/RESPONSES.md (/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-mirage-net-xen-128/round-1/RESPONSES.md).
Precedent, not a stated rule: https://github.com/mirage/mirage-net-xen/issues/39 (symptom with versioned logs), https://github.com/mirage/mirage-net-xen/issues/122 (prose).
