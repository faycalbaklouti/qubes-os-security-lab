# PLAN: QubesOS/qubes-issues#11369 (in-place edit of our open feature request)

Problem: the body (11 Dec) lists four Xen defaults as "source-level observations", with code names first. Since then a bare-metal re-check (15 Dec, proof README at tracker 16daf53b) refuted or narrowed parts of it: the HWP `hdc=no` change makes no difference, Xen 4.22 on `main` has no lazy FPU mode and rejects `spec-ctrl=eager-fpu=1`, and the FPU signal is shown also with PKRU enabled (the body's `CR4.PKE=0` condition is wrong). A community user (ryrona2) found the text hard to understand and asked why this is needed; a reply to him is queued by another lane. The user's framing (15 Dec): the issue is about walling off CPU resources that qubes share, which completes the rationale for `smt=off`.

## Options
1. Rewrite in the feature template, plain words first: what qubes still share with `smt=off` (lazy FPU on R4.3 for some CPUs, Intel E-core clusters with a shared L2, lock hardening off, the HWP clock), one sentence of measured result per item where one exists, then a short solution list per release, value, and the checklist heading unchanged. Point to the measurement comment and the re-check record for numbers.
2. Same, but drop the HWP item (a cooperative covert channel, which Qubes OS documents it can't prevent) and the lock-hardening item (no clear result), keeping only FPU and E-cores.
3. Keep the body and correct the wrong claims in place.

## Trade-offs
- 1: complete and honest about each item, but longer.
- 2: shortest and easiest to act on, but silently drops two items the comment thread discusses, and the maintainers labelled the issue `security` with all four in view.
- 3: keeps the code-first prose ryrona2 found hard to read.

## Maintainers' preference (evidence)
- marmarek, 15 Dec: concise what-and-why for the maintainer; issues-qubes.md: human feature requests are short (examples #9421, #11335: one to three sentences per heading).
- Feature template headings exactly, last heading and line untouched (templates.md).
- The issue has a `security` label but a `feat` tag; a feat item carries no security-grounds paragraph; it states what is shared and what was measured, no severity words.

Choice (before round 1): option 1, each item one or two plain sentences, with HWP framed as a documented-out-of-scope covert channel where only a fixed frequency closed it (opt-in documentation at most). Title stays.

## Decision after round 1 (Claude Opus 5.5, 16 Dec)

Option 1 narrowed: all four findings, each in parallel terms. The solution has only the two supported requests (eager FPU by default on R4.3; no shared E-core cluster on hybrid Intel). One short fold with the decisive lines. The `feat` kind is kept, with the reason in the queue notes. Title stays.
Round 1 (GPT 6.3 Astra) and its answers: /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369/round-1/RESPONSES.md
