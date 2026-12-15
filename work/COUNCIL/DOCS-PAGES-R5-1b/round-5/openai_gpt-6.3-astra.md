BLOCKING:
- Line 307, T7: “no PR was opened there” | The [15 December submissions list](../work/submissions-1215.md) records [qubes-linux-kernel#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427), “Apply XSA-546 and XSA-547 patches,” closed without merging. | “The audit opened #1427 for XSA-546 and XSA-547. It closed without merging. No further PR was needed for XSA-546.”
- Lines 282–307, W1, T5: “kit-06-xenstored-02-ta-mem”, “bundle `03`”, “`11328a`” and “from the performance session” | These internal labels leave readers guessing which submission they identify. [DOCS.md §7](../inputs/prose/DOCS.md) calls for user-facing terminology. | Use the mail subjects or descriptive component names, retain the Message-IDs, and drop the internal finding number and session reference.

NON-BLOCKING:
- Line 247, T7: “Fragmented replies are dropped” | Narrow this to “The client received 0 of 6 fragmented IPv4 UDP replies on `main` and 6 of 6 with #25.” The [proof](../../../DOCS-PAGES/tracker/proofs/robur-coop__qubes-miragevpn__25/README.md) excludes IPv6.
- Line 231, T7: “The three `qubes-vmm-xen` pull requests were closed after marmarek explained that Qubes takes Xen fixes through upstream point releases” | Distinguish the point-release policy from the objection to changing console logging in [#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230). Keep the individual closure states.
- Lines 302–304, S6, T3: “reply, not a new thread, in the same thread” | Use “Reply to” and the subject. The introduction already explains how replies count. Keep the dated status exceptions, direct links and separate mail records rather than repeating them in a table or folding them away ([DOCS.md §3](../inputs/prose/DOCS.md)).

CHOICE: n/a

VERDICT: blocks submission
