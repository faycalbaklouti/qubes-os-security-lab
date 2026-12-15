BLOCKING:
- B3, partly resolved (S5, T7): “Act on any line with `admin.Events *`” | The corrected grep finds the intended rules, but also the hardened policy’s own wildcard denials at `community-forum-audio-qube-policy-audit.md:305–306`. [DOCS §4](inputs/prose/DOCS.md) requires usable instructions. | “Check for allow rules granting wildcard events, `+domain-spawn` or `GetAll`. Keep the deny rules.”
- B7, placement resolved, new counting error (W8, T7): “Two fixes that were first held went out after all.” | `uncovered-territories-coverage-2026-12-12.md:298–300` lists three Xen fixes and one Windows driver fix. The [manifest](../docs/audit-completion-and-submission-manifest-2026-12-11.md#late-12-december-to-14-december-2026) records four submissions. | Delete the introductory sentence. Keep the new headings, dates and proof links.
- N3, unresolved (W4, S4, T7): “blocks qubesd for about 24 s per call and stores every key” | The [proof](../proofs/QubesOS__qubes-core-admin__features-request-limit/README.md) records 7.36 seconds on bare metal and 24.31 seconds on KVM for 20,000 `supported-rpc.*=1` entries. The following paragraph cannot make the general claim true. Maintainers would favor the measured scope over preserving the original wording ([SECURITY-WRITING §4](inputs/prose/SECURITY-WRITING.md)). | “A large request for supported RPC features can stall qubesd and enlarge `qubes.xml`.” Keep the separate measurements below.

NON-BLOCKING:
- B1, resolved | Keep the dated inventory, temporary binaries and subsequent installations distinct. Traces 52 and 54 confirm the newer packages ([DOCS §7](inputs/prose/DOCS.md)).
- B2, resolved | Keep Trace 59’s explicit distinction between checking the domain ID and testing audio transport ([SECURITY-WRITING §4](inputs/prose/SECURITY-WRITING.md)).
- B4, resolved | Keep importer rejection first and the hand-packed archive as the separate gateway test prerequisite ([PR #2 proof](../proofs/James333666999__qubes-core-wg__2/README.md)).
- B5, resolved | Keep #715 under security findings with the corrected tag and permission requirement ([SECURITY-WRITING §2](inputs/prose/SECURITY-WRITING.md)).
- B6, resolved | Retain the exclusion of self-calls. `176 × (41 × 47 − 41) = 331,936` ([DOCS §7](inputs/prose/DOCS.md)).
- N1, resolved, minor wording (S1, T3) | Replace “on 12 December that earlier passes had missed” with “that earlier passes had missed on previous reviews,” or preferably “The audit covered 13 previously unchecked areas of Qubes OS 4.3.2 on 12 December.” Keep both navigation links ([DOCS §2](inputs/prose/DOCS.md)).
- N2, resolved | Keep the [direct evidence link](https://github.com/QubesOS/qubes-issues/issues/11202#issuecomment-7658203582).
- N4, resolved | Keep the source review and harness qualifications rather than general guarantees ([DOCS §7](inputs/prose/DOCS.md)).
- N5, partly resolved (T1, T6) | Terminology and terminal locations are fixed. The unchanged “The forum guide ‘Audio qube’ has a policy for a separate audio qube” repeats the title. Lead with what the policy denies and retain the stale-tag exception, as [unman recommends](https://github.com/QubesOS/qubes-posts/pull/146).
- N6, resolved, minor wording (W4, T5) | Keep the configuration supplier and direct DNS explanation. Replace “this bug can't reach you” with “The demonstrated attack requires a configuration supplied by someone else” ([SECURITY-WRITING §3](inputs/prose/SECURITY-WRITING.md)).
- N7, resolved | Keep the plain descriptions of the Qubes check, independent verification and proposed Xen changes, with their actual submission dates ([DOCS §7](inputs/prose/DOCS.md)).

CHOICE: Keep the revised structure, folded inventories, evidence links and final disclosure. Prefer explicit test conditions and actionable checks over preserving inaccurate historical wording. [DOCS §§2–4](inputs/prose/DOCS.md) and [SECURITY-WRITING §4](inputs/prose/SECURITY-WRITING.md) support that choice.

VERDICT: blocks submission
