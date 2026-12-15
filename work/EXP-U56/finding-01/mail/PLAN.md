# PLAN: report of finding-01 to the Xen Project

## Problem

With FRED in use, Xen 4.22 hands a PV guest stale per-CPU event data instead of the real fault address when the return to that guest faults (a #PF on ERETU), because `handle_eretu_event()` copies the event data from the guest frame into the fault frame instead of the reverse. The slot is per physical CPU and isn't saved on a context switch, so a PV guest can receive page-fault addresses that belong to other vCPUs (shown, two vCPUs of one guest, emulated FRED CPU) and, by the same code, to other PV domains (not run).

## Evidence the text can rely on

| Fact | Source |
|---|---|
| Line and mechanism | `xen/arch/x86/traps.c` 2578 in 4.22.0 (same in stable-4.22 0de4c39a86 and staging e1b61f9f54); `entry_from_pv()` 2358; `domain.c` 2111/2127 copy only `struct cpu_user_regs` |
| Introduced | 99edc6c2a0 "x86/pv: ERETU error handling" (2025-08-13), first in RELEASE-4.22.0; FRED on by default on AMD since 286059a3bb, also first in 4.22.0 |
| Support status | `docs/misc/xen-command-line.pandoc` (4.22.0): default true on AMD; "fully supported on AMD hardware"; Intel tech preview, not security supported |
| Three arms, one vCPU | Bochs 1a795b1c, wildcat_lake model, Xen 4.22.0 with `fred=1`: stock FAILURE (cr2 0 instead of 0x110000), copy reversed SUCCESS, reverted FAILURE; `fred=0` SUCCESS |
| Two vCPUs, one CPU | stock: 375 of 20,000 returns faulted with vCPU1's marker 0x5ec7e7000000 as cr2; copy reversed: 0 faults; reverted: same as stock; `fred=0`: 0 faults |
| Not done | real FRED hardware; two domains; Qubes R4.4 itself (R4.4 lab CPUs have no FRED: probe SUCCESS under IDT) |

## Options

1. Private report to security@xenproject.org: grounds first, mechanism, reproducer, results, affected versions, the fix in words, link to the public proof. Trade-offs: matches Xen's security policy for possible vulnerabilities and lets the team that has Zen 6 and Panther Lake hardware decide; the proof is already public under our standing rule, so the mail has to say so and the team can't offer an embargo.
2. Public bug report on xen-devel. Trade-offs: matches Stefano Stabellini's 15 Dec answer (bug reports, short description and reproducer), but bypasses the security team for a possible cross-domain leak in a security-supported default (AMD).
3. Keep it in our tracker until a two-domain run on FRED hardware exists. Trade-offs: meets our own claim bar strictly, but leaves a one-line bug in a security-supported default path unreported, and we have no such hardware.

## Preference of the maintainers, with evidence

- Xen security policy (https://xenproject.org/developers/security-policy/): reports of possible vulnerabilities go to security@xenproject; the team negotiates an embargo only "if the vulnerability is not already public".
- Stefano Stabellini on xen-devel, 15 Dec 01:30 +0100 (recorded in the lane rules): no patches without a real-person Signed-off-by; "bug reports without a patch, ideally a short description and a reproducer".
- `docs/process/sending-patches.pandoc` 212: "AI agents MUST NOT add `Signed-off-by:` tags", so no patch, not even a test-only diff.
- Our claim bar (user, 30 Nov) allows contacting a security team when "the team will be able to take reasonable steps to verify your claims"; the Xen team can run the reproducer on its own FRED hardware.

Choice after round 1 (all three valid critics agree): option 1, sent only after an independent verifier confirms the Bochs runs and the reading. Changed by Xen's own `AGENTS.md` (staging root, 5a6de28c70da): the report is private, nothing is published and no further model services see the details until the user decides how that fits our zero-embargo rule. Answers to every critic point: `/srv/lanes/council/EXP-U56-F01-xen-report/round-1/RESPONSES.md`.

## Text plan (plain-text mail)

- Subject: what breaks, no tag: `x86/fred: #PF on ERETU to a PV guest carries stale event data`.
- Paragraph 1, security grounds: attacker (a PV guest kernel, e.g. a compromised Qubes stub domain), what it controls (its own LDT and return frames), what it gets (event data Xen recorded for other PV vCPUs on that CPU, including page-fault addresses), precondition (Xen 4.22 with FRED, default on AMD Zen 6), what was shown and on what (two vCPUs of one guest on an emulated FRED CPU; two domains not run).
- Paragraph 2, cause: the one reversed copy, the reader of the slot, the per-CPU slot outside the context-switch copy. At most two identifiers per sentence.
- Reproducer: Bochs build flags, Xen command line, the two XTF tests (linked, not inline), how to read the result. Commands in an indented block.
- Results: one small table, stock / copy reversed / reverted / IDT, for both tests.
- Affected: 4.22.0, 4.22.1, stable-4.22, staging; not 4.21 and older.
- What a fix has to do, in words; no diff.
- Limits: no real FRED hardware, no two-domain run, Intel path is tech preview (tested on an emulated Intel model only because Bochs emulates that).
- The proof is public (PROOF_URL); models line; written with AI assistance; no Signed-off-by needed since there is no patch.
- Visible length aim: 300-450 words plus the command block and table; full logs only behind the link.
