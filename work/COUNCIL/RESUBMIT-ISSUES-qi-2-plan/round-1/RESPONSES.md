# Responses to council round 1 on the plan, RESUBMIT-ISSUES-qi-2-plan

Result of the round: incomplete (Gemini 4 Neon returned a critique with 5 blocking points; GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon stopped within 13 s without one). One valid critique is not enough under the council skill, so round 2 runs the plan again (version 4). Gemini 4 Neon's points were taken into version 2 of PLAN.md on 14 Dec 20:55 UTC, before most prose rounds; each is answered below with the decision that carries it.

## Gemini 4 Neon, blocking

- B1 the rename note printed the lab strings above the fold: accepted. Decision 6: the note sits inside the fold and says in general words what was renamed (test qubes, folders, texts); no lab name appears anywhere in a body. The style checker runs on every body (0 failures on all eight).
- B2 no fold on four issues, and reliance on the fold order of a PR: accepted. Decision 6: every issue ends with one fold holding its unpatched run and a commit permalink to the raw log; no body relies on a PR's folds. Decision 15 (version 4) adds that a fold holds the whole of each part of the run the issue reports where it fits.
- B3 the hold on #11358 until the tracker README of QubesOS/qubes-core-admin-client#543 is corrected: accepted. Decision 8: the queue item of #11358 asks the judge to publish the corrected proof folder, which this lane supplies, and to apply the issue edit, its retitle and the held retitle of #543 together.
- B4 steps that a reader can't run as printed: accepted. Decision 4: numbered steps that start from something the reader can create, with the account, policy and other preconditions, and warnings to use a throwaway system on #11354 and #11356; reproducer links are commit permalinks. #11362 follows the 12 Dec Windows 11 run.
- B5 one package only on the release line, and no affected releases: accepted. Decision 1 names two packages for #11358; decision 5 lets Additional information give the affected or unaffected releases (#11354: `main` with Xen 4.22 not affected, from reading the code) and the one limitation (#11350: only the R4.3 build tested on Qubes OS).

## Gemini 4 Neon, non-blocking

- NB1 a plain non-security sentence for #11362: accepted (decision 2).
- NB2 security grounds first on #11351: accepted; its Brief summary opens with the malicious qube, what it controls, the default Xfce precondition and what was and wasn't shown.
- NB3 #11354 names its log and drops the stale "no Qubes system was booted" sentence: accepted (per-issue table and dropped-material list).
- NB4 which #11351 screenshots: decided otherwise, with the reason in decision 10. The 4.3.20 captures show a pop-up with the name of another test qube, so the pair is from the unpatched 4.3.18 run, which the fold and the release line also name.
- NB5 which titles the checker flags: accepted (decision 7).
- NB6 the 14 Dec kind reviews and the place of the model line: accepted (decisions 11 and 12; the line comes after the fold).
- NB7 Option A limits, full `QubesOS/<repo>#N` references, roles of companion PRs: accepted (Option A text and decision 5).
- NB8 per-issue checks for #11362, #11350 and #11359: accepted; #712 carries `[sec:high]`, and "nested KVM lab" and `rd.qubes.dom0_usb` are out of #11359.
- NB9 D0 faults in the plan itself: accepted in version 2 (shorter sentences, fewer possessives and parentheticals).
