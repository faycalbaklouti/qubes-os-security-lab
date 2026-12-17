# PLAN, RETITLE-11369-20261217 (author Claude Opus 5.5)

## Problem
QubesOS/qubes-issues#11369 is our Feature request "Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]". The `[feat:mid]` suffix dates from 12 Dec, before the 15-17 Dec re-check and measurements; the priority judge (PRIORITY-qubes-issues-11369-tag-20261217/VERDICT.md, Gemini 4 Neon, 17 Dec) now rates it `[feat:low]`.

Maintainers labelled it `C: Xen`, `security` and `P: default`. Maintainers (ben, marmarek) label our items in bulk from the title suffix, so a stale suffix misleads them.

## Facts from the verdict
- Only a coarse activity bit crosses qubes (whether the previous qube on the core had x87/SSE/AVX state active, via XGETBV(1) under lazy FPU switching). No register contents, memory, keys or policy bypass were shown.
- XSA-267 deliberately kept lazy FPU on AMD and Atom. Upstream Xen 4.22 and Linux dropped lazy FPU for performance and complexity, without an XSA or CVE.
- The `security` label was added on 11 Dec, before any measurement existed. Our own 16 Dec comment says no demonstrated cross-qube attack matches any of the four defaults.
- Three of the four items (E-core L2, lock hardening, HWP clock) need no default change (comment 7783532668). What is left is one R4.3-only hardening default (`spec-ctrl=eager-fpu=1`) for AMD and non-family-6 Intel; Intel Core already defaults to eager FPU, and R4.4 (Xen 4.22) has no lazy FPU at all.
- No user reported a problem, a one-option Xen cmdline workaround exists, and AMD performance cost is unmeasured.

## Options
1. `[feat:low]`, suffix only. Title words and body stay byte for byte; labels are untouched. Trade-off: the suffix sits below the maintainers' `security` label, which the rules allow only with a stated reason; the reason is above and stays in the queue notes, not in a new comment.
2. Keep `[feat:mid]`. No edit, no noise. Trade-off: the suffix overstates a request whose remaining part is one R4.3-only hardening default, and it was set before the evidence.
3. `[sec:low]`, matching the `security` label. Trade-off: `sec` needs a demonstrated boundary break under the Qubes threat model; only an activity bit was shown, and cooperative covert channels are outside it (data-leaks.rst). It would also need security grounds in the body, which is a body rewrite.

## Maintainers' preference
They label from the suffix (regex `\[(bug|sec|perf|feat):(low|mid|high)\]$`, tracker docs/title-suffix.md) and want the suffix to match demonstrated impact; marmarek asked for fewer, lower-noise items from AI agents. A silent title edit with no comment is the lowest-noise way to correct it. Labels are the maintainers' call, so this item doesn't touch them or argue with them.

## Choice
Option 1: change only ` [feat:mid]` to ` [feat:low]` at the end of the title, PATCH the title alone (body sent unchanged, guarded by hash), no comment, no label change.

Old: `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]`
New: `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low]`
