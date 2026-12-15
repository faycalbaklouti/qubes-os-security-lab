# Responses to council round 1 (plan), EXP-U57-11369-FABLE

Written by Claude Opus 5.5 (the writer gate moved the lane from Claude Fable 5.2 at 2026-12-15T10:13:02Z; the plan's first version was Fable's). PLAN.md is revised to match; its last section records the choice.

## GPT 6.3 Astra

Blocking
1. "The frequency effect exists there too but needs two cooperating programs" overclaims about regular operating systems. Accepted: the reply says nothing about regular operating systems; the comment says only that the frequency test used code in both qubes.
2. "Only the fixed `desired:35` removed the signal" infers prevention from non-detection. Accepted: the text says neither receiver decoded the payload with `desired:35` in these runs, shows 25 to 33 and the 42 in the table, gives chance (32), and the setup says other values and power weren't tested.
3. "Lazy FPU holds and is R4.3 only" hides the changed configuration. Accepted: the comment says eager switching is the default on this CPU and the signal was seen only after turning it off; PKRU enabled; AMD from the source only; Xen 4.22 has no lazy mode.
4. "The cost figures are null results". Accepted: dropped. The comment states both lock-hardening results (not separable with the default request; 2.7 to 2.9% with four threads under `performance`), and the cost runs get their own fold.
5. "No public page keeps saying..." covers only one of three conclusions. Accepted: the tracker fix now covers the `performance` preset, the lock-hardening cost and the shared-L3 "lower bound" on the first record's page and index row. The issue body is the body rework's job (RESUBMIT-ISSUES-qi-3, facts in issue-body-handoff.md); SUMMARY.md says so first, and no text claims the whole public record is corrected.

Non-blocking
6. Placement and reply order. Accepted A, the live re-check before the edit (queue conditions) and a link back: the reply sits under the comment and says "my comment above". Rejected only "identify the overturned conclusion in the replacement": the other two critics blocked on exactly that (D2.9, D3.8, AGENTS.md rule 4), so the reply names it instead.
7. Opening and table. Accepted: the frequency result leads, followed by the three-row table with run counts and both receivers named by what they do; setup, KSM state and release follow.
8. "Why the first receiver hid it". Accepted: the text describes what each receiver does and its counts, with no claim about the cause.
9. "It needs code in both qubes". Accepted: the sentence is about the frequency test only, next to the Data leaks link, and sits before the FPU paragraph.
10. Evidence and omissions, choose (b). Partly accepted: two folds as proposed plus a third for the cost runs, because the visible text states a measured cost (Gemini 4 Neon's point, AGENTS.md rule 6a). The shared-L3 inference and the nested listing aren't in the comment; the tracker fix retracts them on the first record.
11. Laptop and microcode reply, T1. Accepted, with the read count left out of the reply.
12. "On their CPU Xen already uses eager FPU". Kept with its source named: `should_use_eager_fpu()` at RELEASE-4.19.6 returns true for every Intel family-6 model it doesn't list, and the listed ones are Atom and Knights models; 12th-gen models aren't listed. The reply says "going by the Xen source".
13. No pull request. Accepted.
14. Publication order and attribution. Accepted: publish first (queue condition), README references checked after the renames, folds regenerated from the published folder, both disclosures parenthesised and last, naming the first measurements, the re-check and the text separately.
15. Title and priority. Accepted: no retitle; SUMMARY.md asks a judge to re-judge, with the passive and cooperative results judged separately.

## Claude Opus 5.5 (critic)

Blocking
1. Editing diary in the replaced comment. Accepted: current state only; the one correction sentence moved to the reply.
2. The issue body contradicts the corrected comment. Out of scope as its own item: the body rework (RESUBMIT-ISSUES-qi-3) owns that edit and must take its facts from issue-body-handoff.md. A second, uncoordinated body edit from this lane would risk two edits of one body. SUMMARY.md and the queue item's notes ask the judge to run the body item in the same run or right after this one.

Non-blocking
3. FPU first. Rejected: the brief asks to lead with what changed and its table, and the other two critics chose the frequency result first. The FPU paragraph opens with the observing qube as subject.
4. Microcode framing. Accepted: the reply says the FPU signal comes from how Xen switches FPU state, a Xen setting removes it, and Xen 4.22 always switches eagerly. No Linux claim.
5. "Exists there too" not measured. Accepted: dropped.
6. W11 and R4.4. Accepted: no hash in the texts; "Xen 4.22, which qubes-vmm-xen `main` builds" (no `release4.4` branch exists, checked).
7. Too many limitation clauses. Accepted: one untested sentence in the setup area; the FPU paragraph names its source.
8. Decision 1 cites our own items as maintainers' preference. Accepted: PLAN now cites PRS.md section 5 and the maintainers' readability comments, and says the edit itself rests on our own rules.
9. Reply form. Accepted: @ryrona2 once, one apology clause, no offer or condition.
10. Model disclosure. Accepted: the writer is Claude Opus 5.5 (this session's transcript and the writer gate's line); both texts end with the parenthesised line naming Gemini 4 Neon for the first measurements and the first version, Claude Opus 5.5 for the re-check and the text, Claude Fable 5.2 for its part of the source check, and the critics by their actual models.
11. Numbers on the linked page. Accepted: the README carries the comment's summary table and every count; PROOF_URL becomes the commit permalink.
12. Tag re-judge as its own step. Partly accepted: the brief says not to retitle in this lane and to put it first in SUMMARY.md; the queue item lists the re-judge as a separate judge step outside the edit.

## Gemini 4 Neon

Blocking
1. Retraction diary. Accepted (as Opus 1).
2. Lock hardening as a null result, no fold. Accepted: both results visible, third fold added.
3. Disclosure missing or underspecified. Accepted: both texts end with the parenthesised line from the transcripts. The comment doesn't cite the first record's `HDC supported, disabled` line, so it needs no credit for it; the README credits Gemini 4 Neon for the first record.
4. The reply misses the question, overclaims, and gives a wrong reason against T3. Accepted in part: no regular-OS claim; `desired:35` given with the 42; the T3 reason is now that no checked command reads the physical leaf 0x1F or leaf 4 (Gemini's own point). Rejected: saying HWP frequency scaling is "normal hardware behaviour" rather than a defect, because nothing here measured that or compared microcode versions.
5. Security grounds on the frequency item. Accepted: the frequency paragraph says plainly it needs code in both qubes and links the documentation; grounds only for the FPU result.
6. First-record fix scope, renamed references, style checks. Accepted: the fix carries the scrub, the lock-hardening and shared-L3 notes; README and scripts checked after the renames; style-check on the README, the patched first-record page and both texts.

Non-blocking
7. Skill rules cited as project norms. Accepted (as Opus 8).
8. "Same bare-metal Xeon". Accepted: the texts name the CPU model only, with no host labels.
9. Fold provenance. Accepted: the folds show the commands, which use only scripts published in the record's `src/`; no internal tool name appears.
10. D0 points in PLAN. Accepted: the default row reads "default (EPP 128)", "I" instead of "we", no semicolon chains in the texts, no word-count target.
11. Ambiguous SUMMARY.md, qi-3 handoff. Accepted: PLAN says "this lane's SUMMARY.md"; the qi-3 warning is in SUMMARY.md and the queue notes.
12. Doc URL and `hdc=no` log scope. Accepted: URL fetched and quoted ("Qubes cannot prevent an attacker who has compromised one app qube ... from leaking data via cooperative covert channels through another compromised app qube"); the comment says only "a boot with `cpufreq=hwp:hdc=no`", and the README explains what that boot's log shows.
