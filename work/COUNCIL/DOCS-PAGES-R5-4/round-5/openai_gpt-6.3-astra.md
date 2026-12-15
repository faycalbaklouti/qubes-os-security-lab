BLOCKING:
- B5, #9717:417, partly resolved. “The new `libvchan` on a kernel without the ioctl misses a destroyed peer” (W4, T7). | The [bare-metal proof](../proofs/QubesOS__qubes-core-vchan-xen__49/README.md#result) shows that failure only with restricted `privcmd`. With unrestricted access, the caller exited after 10 seconds. Section 4.3, Run 4 also confirms the fallback works. [DOCS §7](https://github.com/QubesOS/qubes-doc/pull/1609) favors stating the exact condition. | “With restricted `privcmd` and no ioctl, the new `libvchan` missed the destroyed peer.” Keep the rollout order and boot failure.

NON-BLOCKING:
- B1, Mirage isolation: resolved. | Keep the 13 simulated packet cases, exceptions and distinction between model tests and later live runs ([SECURITY-WRITING §4](https://github.com/QubesOS/qubes-secpack/tree/main/QSBs)).
- B2, Mirage device backends: resolved. | Trace 65, lines 33, 110 and 122, confirms the disk belongs to dom0 and the network interface to Mirage.
- B3, Mirage reproducibility: resolved. | Keep the distinction between two matching firewall builds and one combined build ([DOCS §7](https://github.com/QubesOS/qubes-doc/pull/1609)).
- B4, Mirage forwarding: resolved. | The persistent setting now agrees with line 179, and the link leads to the runtime command ([DOCS §4](https://github.com/QubesOS/qubes-doc/pull/1631)).
- N1, Mirage problem list: resolved. | Keep the distinction between the two problems caused by the flip and existing forwarding behavior.
- N2, Mirage possessives and terminology: resolved. | Keep “internet-facing qube” and the revised ownership phrases ([glossary](https://doc.qubes-os.org/en/latest/user/reference/glossary.html)).
- N3, Mirage:19,233: partly resolved. | The links and unpublished-script notice suffice. Replace “for its points 1 and 2” (W7, T2) with “#244 fixes hostname rules in the flip. #243 limits DNS exceptions to Qubes DNS servers on port 53.” The [proof](../proofs/mirage__qubes-mirage-firewall__243-244/README.md) supports both; [DOCS §2](https://github.com/QubesOS/qubes-doc/pull/1712) favors naming the fixes on the page.
- N4, #9717:3,7: partly resolved. | The opening now leads with the effect. Prefer the reviewer’s wording over “Adding … and updating … removes the only need” (S2, S6): “The revised `libvchan` checks peer status through the event-channel driver.” [Unman’s guidance](https://github.com/QubesOS/qubes-posts/pull/146) favors the result before implementation details.
- N5, #9717:139,421: resolved. | Keep the before/after distinction, explicit source attribution and five folded records ([SECURITY-WRITING §4](https://github.com/QubesOS/qubes-secpack/tree/main/QSBs)).
- N6, #9717: partly resolved. | Keep the explicit KVM environment and historical anchors. Change the remaining “in a GUI or audio qube” at line 187 (W1, W9) to “in an interface qube or audio qube” for consistency with the [glossary](https://doc.qubes-os.org/en/latest/user/reference/glossary.html).

CHOICE: Retain the round-4 choices 1B, 2B, 3B, 4A, 6B and 8B. Keep visible results and limitations, folded logs, stable anchors and the compact Trace 65 table. [Mobile documentation guidance](https://github.com/QubesOS/qubes-doc/pull/1677) supports that layout.

VERDICT: blocks submission
