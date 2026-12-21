# POSTJUDGE-20261221-0822-1

Judge of two queue items, run on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Nothing was posted, edited or claimed. R = /srv/qubes-lab/runs/completion-20261212.

| Item | Decision | Reason |
|---|---|---|
| XEN-QI-1-edit (issue-edit of QubesOS/qubes-issues#11325) | hold | The new body drops the live body's verified evidence: the before and after trace folds and the after-run result with its regression check. It still claims a live cross-qube read and write, so it fails D3.7 and AGENTS.md 6a. Lane XEN-QI-W-1 should keep one short decisive fold from each live fold, add the after-run result in one sentence, and run a new council round with the live body as context. Every other check passes. |
| XEN-QI-15-issue (new-issue on QubesOS/qubes-issues, [sec:low], Minor bug report template) | post | Grounds come first, every count is on the proof page at 583df300, staging 4d908c5ec815 has the line, the last council round is clean (one recorded revert of a cut to the input wording), and a Gemini verifier confirmed the Claude finding. |

Verdicts: R/JUDGE-QUEUE/verdicts/XEN-QI-1-edit.json and R/JUDGE-QUEUE/verdicts/XEN-QI-15-issue.json, with each check and its note.

Final read (anonymous API from the lab host): #11325 is open with 0 comments and the old title (sha256 9724749941401e0b...). The search for FRED on qubes-issues returned 0 results. git ls-remote shows that the Xen heads equal those in both bodies, and XSA-552 is still the newest XSA on xenbits.

Note for the orchestrator: the mail item XEN-11325-followup-mail was claimed by a mail judge at 08:17Z. Re-read the report-status sentence of #11325 when lane XEN-QI-W-1 rewrites it. Item XEN-QI-2-issue is still in items/, so the edit needs no "Related" line yet.

## Style check (exact approved bytes)

XEN-QI-1-edit, `style-check --kind issue --repo QubesOS/qubes-issues --title "<new title>" --sec`: 0 failures, 2 warnings.
- W12 possessive on the qube name: harmless, since a qube name reads naturally that way, and it came from the critic's cut.
- S6 on the disclosure: the disclosure has to be one sentence.

XEN-QI-15-issue, same command with its title: 0 failures, 2 warnings.
- W11 twice, on the script and test name lists: Steps to reproduce needs those names, and they give "the four tests" its referent.

```text
INFO title: 82 characters before the tag
INFO words: 503 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 7: "The required QEMU compromise in the stub domain" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 7: "wasn't demonstrated" -> name the actor as subject: `qubesd removes the rule`
WARN W12 possessive: [high] line 9: "`sys-net`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
INFO S3 agentless_passive: [low] line 9: "was shown" -> name the actor as subject: `qubesd removes the rule`
INFO W3 light_verb: [low] line 30: "has no fix" -> use the verb the noun names (fix)
INFO S3 agentless_passive: [low] line 30: "'s still allocated" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 36: "was reported" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 40: "Written with AI assistance: AI analysed the bug, ran the live tests..." -> split after the main clause; one proposition per sentence
result: 0 failures, 2 warnings
EXIT=0
```

```text
INFO title: 75 characters before the tag
INFO words: 532 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S3 agentless_passive: [low] line 3: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 7: "An attacker who controls the kernel of an unprivileged 64-bit PV do..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 7: "This" -> repeat the noun: `this check`, `the timer`
WARN W11 identifier_density: [high] line 18: "It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) wi..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 18: "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-retu..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 18: "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-retu..." -> name the behaviour in words; keep one identifier
INFO W3 light_verb: [low] line 32: "has no fix" -> use the verb the noun names (fix)
INFO S2 heavy_subject: [low] line 34: "only the one-vCPU and two-vCPU tests" -> start with a short subject; move the detail after the verb or into its own sentence
result: 0 failures, 2 warnings
EXIT=0
```

## Models per step (from the transcripts)

| Step | Model |
|---|---|
| This judge, all checks and both verdicts | anthropic/claude-opus-5-5 (187 of 187 assistant messages in this lane's out.jsonl; one earlier attempt was declined and ran again on the same model) |
| Item 1: finding / verification of facts / text / council | Gemini 4 Neon (advisory record) / XEN-QI-PRIO-20261221, 380 of 380 claude-opus-5-5 / XEN-QI-W-1, 180 of 180 claude-opus-5-5 / openai/gpt-6.3-astra |
| Item 15: finding / cross-family verification / text / council | EXP-U56, claude-opus-5-5 (52 gemini-4-neon fallback turns in attempt-1) / EXP-U56-ver, gemini-4-neon 220 and gemini-4-carbon 124 / XEN-QI-W-15, 208 of 208 claude-opus-5-5 / openai/gpt-6.3-astra, rounds 1 and 2 |

council.py was not run. No mail item was in this batch.
