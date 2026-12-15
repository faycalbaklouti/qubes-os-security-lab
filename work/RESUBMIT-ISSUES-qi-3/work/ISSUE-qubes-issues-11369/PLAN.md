# Plan: body of QubesOS/qubes-issues#11369

Author: anthropic/claude-fable-5-2. Title: unchanged (feat:mid): `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]`.
State of the thread: Feature request (type Feature, labels C: Xen, security, P: default). One comment, ours (14 Dec), with measurements; another lane rewrites that comment. No maintainer reply.

## Problem
The body says "no live exploit or real-hardware benchmark was run" and proposes cpufreq=hwp:hdc=no, but the measurements of 14 Dec exist and show that hdc=no does not help. Each bullet is a chain of code names.

## Facts and where they go (V visible, F fold, P proof page, X dropped)
- V scope sentence: measurements show activity of another qube, never data; two test qubes of our own.
- V item 1 eager FPU: off by default outside Intel family 6; forced off on a Xeon, SHA-512 bursts told from idle in 20 of 20 windows; on: 0 of 674,916,958 samples; no measurable cost; AMD only as an emulated CPU model (boot log).
- V item 2 frequency: +359 MHz, 64 of 64 bits at 5 bit/s; hdc=no no change; performance setting removes it.
- V item 3 lock hardening: compiled in, off; overhead 1.2 to 1.4 % on one hypercall microbenchmark; no attack tested.
- V item 4 hybrid CPUs: leaf 0x1F not read; nothing measured.
- V the ask as a decision request; value per user group.
- P all other numbers (bit rates, cycle counts, L3 channel, per-benchmark tables): proof README and the comment.
- X the shared-L3 lower bound (it does not decide anything about E-cores), CPUID constants, file:line references.

## Options
A. Rewrite the four template sections from the current evidence: one numbered item per setting with what was measured and what was not, the decision asked for, the value; numbers that decide something in the text, the rest behind two links.
B. Keep the original text and only correct the stale sentence and the hdc=no proposal.
C. Move every measurement into the body (table and folds), since the comment may be rewritten.

Trade-offs: B keeps bullets of code names and reads as source-only analysis. C repeats the comment and makes a feature request several screens long. A needs the reader to open a link for the tables.

## Maintainers' preference: A
- templates.md: the feature form asks "Who would benefit from this, and how would they benefit?"; issues-qubes.md s.4: short sections, one problem.
- security-writing.md s.4: limits as precise as the impact; "can" only for what was shown.
- AGENTS.md rule 4: the body carries the latest verified information, no stacked corrections.

## This issue
Feature template: its four headings stay, the last one and its line untouched; the model line and the disclosure follow it, as the disclosure does today. Kind stays feat although maintainers set the `security` label: the item asks for an evaluation of defaults and shows activity signals and a channel between cooperating qubes, not a break of confidentiality of data; that reason goes into the queue item. I checked each cited number against the raw logs in the proof folder.

## Choice
A. Model line: finding, verification and earlier review from RESUBMIT-ATTRIB/attribution.json; the review of this text by the council critics whose reviews returned; text by Claude Fable 5.2; the title's writer named because the title is not mine.

## Round 2 (15 Dec 2026)

Revision author: Claude Opus 5.5 (the writer gate replaced Claude Fable 5.2). Option A stays. The title is not part of the edit; CHANGES-since-round-1.md lists the changes after round 1.
