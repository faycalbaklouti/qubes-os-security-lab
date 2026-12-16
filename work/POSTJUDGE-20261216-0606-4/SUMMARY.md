# POSTJUDGE-20261216-0606-4: verdicts on six issue rewrites

skills loaded: qubes-submission-council, qubes-description-quality (full SKILL.md read) 2026-12-16T06:29:20Z; clear-human-communication, qubes-maintainer-review and qubes-code-quality were not read in full, because these are prose edits of our own issues with no code.

Five of the six items are approved to post. #11406 is held because its new title was never reviewed by the council. All six are `issue-edit` items of our own open issues on QubesOS/qubes-issues. No item is a mail.

| item | decision | reason | style-check (`--kind issue --repo QubesOS/qubes-issues --title`) |
|---|---|---|---|
| QubesOS/qubes-issues#11372 | post | In-place rewrite of our own issue #11372: the body is round 2's cut text with the two restorations RESPONSES.md answers ("running", "I reproduced this on Qubes OS 4.3.2:") and the proof permalink moved to e6bda377, title unchanged. The issue is open with no comments; every claim is on the linked trace and proof page. | 0 failures, 0 warnings |
| QubesOS/qubes-issues#11392 | post | In-place rewrite and retitle of our own issue #11392: the title is round 3's cut-title.txt byte for byte, the body is round 3's cut text with the two rejected cuts kept as RESPONSES.md records and the permalink moved to e6bda377. It restores the maintainers.asc caveat from QubesOS/qvm-create-windows-qube#102 that the earlier hold asked for. | 0 failures, 0 warnings |
| QubesOS/qubes-issues#11404 | post | In-place rewrite and retitle of our own issue #11404: the title was judged in round 2 with no cut, and the body is round 2's cut text with the five rejected cuts kept as RESPONSES.md records, plus the permalink moved to e6bda377. It adds the merged QubesOS/qubes-core-admin-linux#254 state. The issue is open with no comments. | 0 failures, 1 warning (W11 line 14: the step names the package and URL a maintainer has to paste, as the lane answered; accepted) |
| QubesOS/qubes-issues#11406 | hold | The new title (title.txt, "Installer default boot entry runs /ks.cfg ...") was in no council round: rounds 1-3 judged only the body, round 4 was refused by the round cap, and no ORCHESTRATOR-DECISIONS.md line names this item. Fix: the orchestrator grants round 4 (or keeps the live title) in RESUBMIT-V3-ISSUES-qi-3/ORCHESTRATOR-DECISIONS.md, and the qi-3 lane runs that title round and requeues the item. | 0 failures, 1 warning (W11 line 41: names the two boot options that still work, the behaviour change itself; accepted) |
| QubesOS/qubes-issues#11407 | post | In-place rewrite of our own issue #11407: the body is round 1's cut text with the one recorded opener change ("Separately," to "In another run,", style W6) and the permalink moved to e6bda377, title unchanged. It replaces the already applied EXP-U32-11407-FABLE body (live body equals it), and the issue has no comments. | 0 failures, 1 warning (lead names the `qvm-block attach` command, which is the precondition of the security grounds, as the lane answered; accepted) |
| QubesOS/qubes-issues#11354 | post | In-place rewrite and retitle of our own issue #11354 to the priority judge's [bug:low]. The title is round 4's cut-title.txt and the body is round 4's cut-body.md byte for byte, except that PROOF_URL became the published e6bda377 permalink. Round 4 was granted in ORCHESTRATOR-DECISIONS.md, and the issue has no comments. | 0 failures, 0 warnings |

Style-check output for each item is in `style/<number>.txt` here. Each WARN is answered in its verdict's check 10, and all three match the lane's own answers.

## What was checked, and against what

- The final reads at 06:26Z went through the search API, because the anonymous core quota was used up (0 of 60 left). All six issues are open. Their titles and bodies match the 06:16Z snapshot byte for byte, and their comment counts are unchanged: 0 on five, 8 on #11406. `old_title_sha256` and `old_body_sha256` come from those live bytes.
- Every planned body was diffed against its last council round's inputs and its cut text. The only differences are the restorations and opener change recorded in RESPONSES.md, the article fix on #11406, and the proof permalinks the pipeline moved to tracker commit e6bda377. Each title file has the same sha256 as its last round's `cut-title.txt` (#11392, #11354) or `inputs/title.txt` (#11404).
- All eight tracker permalinks exist at their commits and return 200 from raw.githubusercontent.com. Every quoted trace line, version and number was found by `git grep` in the linked proof folders.
- Older items on the same issues (the SEC-KIND-XFAM retitles of #11372 and #11392, EXP-U32-11407-FABLE) are already live. Their inserts or bodies are in the live text, and the new verdicts' `old_body_sha256` keeps them from being applied again.

## Steps and models (from the transcripts)

| step | model |
|---|---|
| issue texts (prose_writer.py, clean context, all writer sessions) | Claude Opus 5.5 (anthropic/claude-opus-5-5 on every assistant message; Fable unavailable per family.note) |
| lane edits, restorations, RESPONSES.md (RESUBMIT-V3-ISSUES-qi-3 and -qi-5, every attempt) | Claude Opus 5.5 (qi-3 attempt 1 also has 18 messages over the ai-gateway-anthropic route of the same model); no Gemini or GPT spans |
| council cuts, reader tests and plan critiques | GPT 6.3 Astra. In #11406 round 1, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon failed and returned no text |
| earlier finding and verification | as in each item's `models` and RESUBMIT-ATTRIB/attribution.json: Claude Fable 5.2 found #11404, #11406 and #11407; Gemini 4 Carbon verified them; for #11372 and #11392, GPT 6.3 Astra (SEC-KIND-SWEEP) and Claude Opus 5.5 (SEC-KIND-XFAM) judged them security; for #11354, Claude Opus 5.5 verified it and Gemini 4 Carbon reviewed the fix |
| this judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5, this session's transcript) |

## Follow-ups (no verdict depends on them)

- #11406: the orchestrator decides the title (grant round 4, or keep the live title) in RESUBMIT-V3-ISSUES-qi-3/ORCHESTRATOR-DECISIONS.md, and the qi-3 lane requeues the item.
- Proof page proofs/QubesOS__qvm-create-windows-qube__102 calls the base branch `main`. Upstream HEAD is `master` at 3da35c5, as the #11392 body says.
- In proofs/QubesOS__qubes-issues__11354, the older "Models used:" paragraph names the GPT and Gemini test and fix reviews, but the per-step table under it lists only Claude Opus 5.5 under review.

Nothing was posted, pushed or mailed. No subagents or council rounds were started, and nothing under claimed/, held/ or done/ was touched.
