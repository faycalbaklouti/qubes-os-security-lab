# RESPONSES, council RESUBMIT-PROSE-core-admin-1029, round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5; short spans answered by ai-gateway-anthropic/claude-opus-5-5, the same model on another route). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, ai-gateway/gemini/gemini-4-carbon. anthropic/claude-fable-5-2 failed or refused (empty answer) and counts as not done.

All three choose option B and reject the trimmed excerpts. The folds now carry the complete published `dom0.log` of each of the seven arms (signed package, with the change, regression qubes, signed package again), the unit-test file and the CI summary lines, byte for byte from tracker commit cafd1413. The tcpdump output of each capture, the setup log and the chain log with the package swaps are linked, not pasted: together they are about 150 KB, more than twice GitHub's 65,536-character body limit, and each count in the dom0 logs already gives that capture's result. The assembled body is 36,762 characters.

## openai/gpt-6.3-astra

B1. F2 omits output. Accepted (see above). The #1029 logs have no counter errors; the four `TC_80_QubesInitialPools` failures in the unit-test file are explained in its fold (no loop devices in the container, same in all three arms).

B2. "A default_netvm change asks every qube first" overstates and leaves out the reset. Accepted: "A change or reset of `default_netvm` fails before any qube is detached if an affected HVM uses the default."

NB1. Assumed reading order. Accepted: PLAN.md no longer says which text maintainers read first; the body stands alone.

NB2. Size target and the 90/180 source. Accepted: no target; PLAN.md quotes the guide's section 6 (about 60 typical, long past 120) and the checker's repo_style.json (90 and 180) with their sources.

NB3. Boundary as a concept. Accepted: the affected software is the subject, and the grounds say what it keeps doing: "It keeps network access through the old net qube after the user moves the qube behind a VPN qube or cuts it off, while `qvm-prefs` shows the new value."

NB4. "19 ... per 20 s" reads like a rate and implies a new destination for none. Accepted: "after each one the old net qube still received 19 of the guest's UDP packets in 20 seconds"; no count for a new destination in the none case.

NB5. "PV-driver HVMs still switch". Accepted: "The Linux stubdomain removes the interface when the guest's PV driver unplugs the emulated card, so such an HVM can still switch." Ben's comment is linked on "the virtualization mode alone isn't enough".

NB6. Recap of three people's comments. Accepted: the stopgap and the libxl cause are links on the phrases, no names and no thread history.

NB7. Refusal message alone. Accepted: the one example is the command with its error, copied from the run with the change.

NB8. Paused HVM wording. Accepted in part, together with Carbon B4 and Neon NB6, which disagree on where the qualifier goes. Visible, as behaviour of the code: "A paused affected HVM is refused at once, where the change used to wait until it resumed." The fold with the change's logs says "A paused HVM wasn't run; the new check comes before the part of the handler that defers a change for a paused qube." That keeps one untested item visible (D6 row 5) and the claim within its evidence (the diff shows the order). The live scope is stated as "the Linux reproducer marmarek described" in the grounds, and the visible untested item is the Windows guest and the MiniOS stubdomain.

NB9. Visible before/after decision. Accepted: Qubes OS 4.3.2, the signed 4.3.55-1, the `release4.3` build with this change, refused with the change, succeeded again with the signed package, unaffected qubes still switch; one proof link.

NB10. "The three extra arms" as a fold label. Accepted: fold summaries say what was tested and the result. The three extra unit arms are left in the proof folder (see Carbon B2).

NB11. Issue line placement. Accepted: the bare `QubesOS/qubes-issues#6829` comes after the folds, without `Fixes`. Title: the commit subject plus `[sec:mid]`, checked with `--title`.

NB12. Duplicated model names. Accepted: "Models used: verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5." The finding came from users and is left out (attribution.json rule); only critics who completed a review are named; `Written with AI assistance.` last.

## ai-gateway/gemini/gemini-4-neon

B1. Grounds: attacker, boundary, semicolons, count. Accepted in part. "software in a compromised HVM without a Xen PV network driver controls what the qube sends" names the attacker; the effect is the kept network access through the old net qube; short sentences without semicolons; `style-check` passes the security-grounds check. The UDP count stays, because it is the measurement in the linked logs and GPT NB4 asks for it in this form. The HTTP observation was dropped after the first draft: the counts after netvm none already show the traffic leaving, and the text was long.

B2. F2 excerpts and internal vocabulary in folds. Accepted. Complete logs; no "nested lab", KSM or "three-arm" anywhere; fold titles in plain words. The logs already use role names (`test-*`, mapped in the proof README); `sys-firewall` is the lab's own firewall qube under its standard name. The package release suffix in the logs stays as published (the fold matches the linked log byte for byte, D6 row 9); `style-check` finds nothing internal.

B3. Bare `#10459`. Accepted: the visible text writes "QubesOS/qubes-issues#10459" and links the three comments by full URL.

B4. Trailer and duplicated model name. Accepted (see GPT NB11 and NB12).

B5. 4.3 status not visible. Accepted: "Qubes OS 4.3 is affected, and the commit cherry-picks onto `release4.3` without conflict."

B6. Repetition, the diff literal and the size target. Accepted in part. The symptom is stated once in sentence 1; the grounds give the attacker, the kept access and the precondition without restating it; `default_netvm` appears once. No size target. The code block stays, as a command paired with its error (GPT NB7), because it shows the user what replaces the silent failure; it is not counted as prose.

NB1. "asks" against "checks"; change and reset. Accepted (see GPT B2).

NB2. Omit the failed first run. Accepted: it is not in the body or the folds; the proof README keeps it.

NB3. "blobs". Accepted: "The two files outside the tests are identical in both ([comparison])".

NB4. Three-maintainer attribution and quote. Accepted (see GPT NB6).

NB5. netvm against net qube; code in sentence 1. Accepted: "net qube" for the user concept; `netvm` and `default_netvm` only as property names; sentence 1 has no code.

NB6. Two untested caveats. Accepted in part (see GPT NB8): one untested item visible.

NB7. Title check. Accepted: `style-check` ran with `--title "Refuse netvm change while the stubdomain has a vif [sec:mid]"`; every proof link points at commit cafd1413, which holds the cited files (checked with `git ls-tree` and `git archive` on the lab host's tracker checkout).

## ai-gateway/gemini/gemini-4-carbon

B1. Attacker role and D6 gate. Accepted (see Neon B1). The grounds also say what the change does about it: "qubesd refuses the change while the stubdomain has a network interface" (third paragraph, the cause and the stopgap).

B2. F2 on a false premise; extra unit arms. Accepted: complete logs, and the three extra unit arms stay in the proof folder.

B3. Bare `#10459`. Accepted (see Neon B3).

B4. Two visible untested remarks. Accepted (see GPT NB8).

B5. 4.3 and cherry-pick not visible. Accepted (see Neon B5). The text says "a package built from `release4.3` plus this change", not "plus this commit".

NB1. Three repetitions. Accepted (see Neon B6).

NB2. Sentence 1 without code. Accepted.

NB3. "asks". Accepted.

NB4. Possessives. Accepted in part: "the interface of the guest"; "the guest's UDP packets" and "the guest's PV driver" keep one possessive on a person-like noun per sentence, which W12 allows.

NB5. Rate phrasing. Accepted (see GPT NB4).

NB6. Cohesion and first person. Accepted: "I showed it", "I didn't test", "So"-style links where the relation is causal.

NB7. Failed first run and the bare issue line. Accepted (see Neon NB2, GPT NB11).

NB8. Model line and `--title`. Accepted in part: deduplicated and `--title` passed. Claude Fable 5.2 is not added to "review by", because its critique in this round failed and counts as not done (council skill: nothing claims a review that didn't happen).

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Refuse netvm change while the stubdomain has a vif [sec:mid]"`: 0 failures, 1 warning, the S6 warning on the model line, which has a fixed form (D2.1 item 5). INFO S2 and S3 items were read again and kept: the heavy subjects name the qube a result is about, and each passive has the topic as its subject. 418 words counted by the checker (it counts the code block and the trailer too); every visible sentence carries one of the facts the user's rules and D2.3 require.
