# PLAN, RETITLE-11369-20261217 (author Claude Opus 5.5)

## Problem
QubesOS/qubes-issues#11369 is our Feature request "Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]". The `[feat:mid]` suffix dates from 12 Dec, before the 15-17 Dec re-check and measurements; the priority judge (PRIORITY-qubes-issues-11369-tag-20261217/VERDICT.md, Gemini 4 Neon, 17 Dec) now rates it `[feat:low]`.

Maintainer andrewdavidwong added `C: Xen` and `security` on 11 Dec. The Feature request template supplied `P: default`, so that label isn't a maintainer's view of urgency. Maintainers (ben, marmarek) label our items in bulk from the title suffix, so a stale suffix can mislead them.

## Facts from the verdict
- Only a coarse activity bit crosses qubes (whether the previous qube on the core had x87/SSE/AVX state active, via XGETBV(1) under lazy FPU switching). No register contents, memory, keys or policy bypass were shown.
- XSA-267 deliberately kept lazy FPU on AMD and Atom. Upstream Xen 4.22 and Linux dropped lazy FPU for performance and complexity, without an XSA or CVE.
- The `security` label predates the measurements. Our own 16 Dec comment says no demonstrated cross-qube attack matches any of the four defaults.
- The observer in the test was passive: an unprivileged qube on the same core told AVX2 and SHA-512 bursts in another qube apart from idle (20 of 20 windows on bare metal with eager FPU forced off; 0 reads with eager FPU). So this is a non-cooperative side channel, not a covert channel.
- Three of the four items (E-core L2, lock hardening, HWP clock) need no default change (comment 7783532668). Only the R4.3 eager-FPU default (`spec-ctrl=eager-fpu=1`) remains under consideration. It matters on AMD, on Intel outside family 6, and on the listed Atom and Knights models; Intel Core family 6 already defaults to eager FPU, and R4.4 (Xen 4.22) has no lazy FPU at all.
- No user reported a problem, a one-option Xen cmdline workaround exists, and AMD performance cost is unmeasured.

## Options
1. `[feat:low]`, suffix only; title words, body and labels stay. Trade-off: tagging below the maintainers' `security` label requires a reason. Keep the rationale above in the queue notes without posting a comment.
2. Keep `[feat:mid]` without an edit or comment. Trade-off: the suffix overstates a request whose remaining part is one R4.3-only hardening default, and it was set before the evidence.
3. `[sec:low]`, matching the `security` label. Trade-off: `sec` needs a demonstrated confidentiality, integrity or isolation break under the Qubes threat model (claim bar). The passive observer learned only that another qube on the core used vector registers. No register contents, keys, other secrets or further details of the computation were recovered or claimed. Upstream treated the same signal as a performance and complexity question: XSA-267 kept lazy FPU on AMD and Atom on purpose, and Xen 4.22 and Linux v4.10 removed lazy FPU without an XSA or CVE. `sec` would require rewriting the body to make a security claim the evidence doesn't support.

## Maintainers' preference
Ben and marmarek use the suffix to label our items (tracker docs/title-suffix.md). Marmarek asked AI agents to submit fewer items. I infer `low` from the single R4.3 default, one-option workaround and lack of user reports. No maintainer requested `mid`. A title edit with no comment is the lowest-noise way to correct the suffix. Maintainers decide the labels.

## Choice
Option 1: change the title suffix from `[feat:mid]` to `[feat:low]`. Check the live title and body hashes first, then PATCH only `title`. No comment or label change. (The executor `post_apply.py` sends the body with the title; the item carries `title_only: true`, and the body file is the live body byte for byte under a hash guard, so a concurrent edit makes the item hold instead of being overwritten.)

Old: `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]`
New: `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low]`
