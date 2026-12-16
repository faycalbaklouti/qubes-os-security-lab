# PREJUDGE-20261216-1841-1

skills read: qubes-code-quality, qubes-description-quality, qubes-submission-council rules as quoted in the brief and the item records; style-check run from ~/.omo/agent/skills/qubes-description-quality/tools/style-check on aws2 (2026-12-16T18:51:56Z).

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-PR-1000-rules | post | The revision does what ben-grande asked with `.rules` and declines moving the check into `Firewall.save()` for a reason that holds in the code (`_expire_rules()` calls load() then save()); the dependent reply item answers him. The body is the clean cut-only round's text with the 18:13Z corrections, and every fold line matches the published r2 logs and script. | pr-body 0 FAIL / 2 WARN; commit-msg 0/0 on 99466c34 and 9c1a42fd; shape 0/0 (tree 4a031e18) |

## WARN answers

- W12 possessive (body line 1, "the named disposable's default rule ... the user's rules"): both sit on a qube and a person, which the skill allows; it is in the reviewed cut text.
- S6 long_sentence (the disclosure): the rule requires one sentence naming every model of the record.

## What I checked

- Live PR at 18:51Z (anonymous API): open, head 04f9be8b (= replaces_head), newest human activity ben-grande 2026-12-16T14:05:06Z.
- Bundle: head 9c1a42fd, tree 4a031e18 = tree_hash; fix commit before tests commit; author and committer faycalbaklouti noreply; no trailers; base is an ancestor of main fb2b66d8; merge clean.
- Shape round inputs equal the bundle's diff and patches, except for the length of the abbreviated blob hashes.
- body.md = COUNCIL/RESUBMIT-V3-core-admin-PR-1000-rules-body/round-1/cut-body-candidate.md, except the proof link (tracker f85ca0e2 -> fd9b51a7, the pipeline's models-table republish).
- Proof page at tracker fd9b51a7 (on origin/main): per-step models table matches the item's models record and the transcripts; ci.md carries every CI number in the body.
- Attrib council round 3 settled by ORCHESTRATOR-DECISIONS.md 18:13Z. The body-plan council's round-3 blockers are answered in RESPONSES-plan-r3.md, and I confirmed both fixes in the text.
- Title tag [sec:mid] = R/PRIORITY-11318/VERDICT.md.
- No duplicate: #1015 and qubes-issues#11372 are a different bug.

Outputs: style/ in this lane dir. Verdict: JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1000-rules.json.

## Models

| step | model |
|---|---|
| all judging, checks and this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5; this session's transcript has only that model) |
| re-run council rounds | none (no round re-run) |
