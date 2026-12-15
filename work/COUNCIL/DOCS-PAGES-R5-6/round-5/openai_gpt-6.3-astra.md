BLOCKING:
- B1. Devuan checks, partly resolved (S5, T7) | The separate commands work, but line 162 still says “The first command shows `P`.” That misses an unlocked `user` account when `root` is locked. [Documentation norms §4](inputs/prose/DOCS.md) | “Either account shows `P`.”
- B4. Live-chain setup, partly resolved (W1, W9) | “which the scripts call `h10-lab`” keeps the lab name in prose against the [agreed rule](inputs/context.md). The preserved command immediately below already supplies the required name. | “The runner expects a dedicated app qube and the dom0 console helper.”

NON-BLOCKING:
- B2. Devuan clean stop, resolved (T7) | Keep the measured counts and the distinction between forwarding and a documentation mismatch. [Security-writing norms §4](inputs/prose/SECURITY-WRITING.md)
- B3. Both kernel updates, resolved (S5) | Keep the explicit dom0 restart. Both linked advisories require it. [Security-writing norms §6](inputs/prose/SECURITY-WRITING.md)
- N1. Devuan lead, partly resolved (T1) | “No unexplained additions” fits the evidence. Move the repository names from the title to the audited releases paragraph so phone readers reach the result sooner. [qubes-posts#146](https://github.com/QubesOS/qubes-posts/pull/146)
- N2. Trace 42, partly resolved (T6) | Keep the American spelling, task heading and old anchor. Drop “The question is whether…” and the repeated version sentence; retain the desktop measurements. [Documentation norms §§2, 7](inputs/prose/DOCS.md)
- N3. Trace 43, partly resolved (W8, S6) | Replace “with the eight kinds of lab help listed below” with “The signed 4.3.20 binary ran without installing its package.” Keep the eight conditions. Line 101 already explains both builds, so remove the duplicate comparison from line 94. [Documentation norms §7](inputs/prose/DOCS.md)
- N4. Trace 44, resolved (T7) | Keep the unmodified 4.3.4 comparison and the six-package limit. [Security-writing norms §4](inputs/prose/SECURITY-WRITING.md)
- N5. Netback retraction, partly resolved (T2) | Replace “10,000 clean rounds, is retracted” with “**The 2 December claim of 10,000 clean rounds is retracted.**” Keep the separate 3 December result, warning and updated terminology. [Documentation norms §§6–7](inputs/prose/DOCS.md)

CHOICE: Keep the revised plan’s 1B, 2B, 3B, 4A, 6B and 8B. Prefer usable checks over preserving broken instructions, and preserve historical commands without repeating lab names in prose. Keep the narrow tables, folded records, working anchors and updated writer credits. [qubes-doc#1589](https://github.com/QubesOS/qubes-doc/pull/1589), [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).

VERDICT: blocks submission
