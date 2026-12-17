# EXP-U70-F01-ISSUE-WRITER-20261217: [sec:low] issue for the privcmd PV ioreq alias

Result: done. The issue is queued for the judge as `JUDGE-QUEUE/items/EXP-U70-F01-ISSUE-WRITER-20261217.json` (sha256 4bc1d1c0720cb66f60cc9a1fba9092c1b82a3f22d68c4ce871ee0265c834c3e5). Nothing was posted. One decision is open for the orchestrator: the template conflict below.

## Texts

| File (lab host, under runs/completion-20261212/EXP-U70-F01-ISSUE-WRITER-20261217/) | sha256 |
|---|---|
| `planned/issue-title.txt`: "PV dom0 can map a qube's ioreq page over its own RAM on the qubes-dev kernel [sec:low]" | 5fac0f14e42ab5f8dda16019afaf5225bf0fc57cad6fb5ad86d2975a7689152f |
| `planned/issue-body.md`: six Minor-template headings, two `<PROOF_URL>` placeholders | 6ee86ab71d61de85c79fcce2112bc93f15b33657e9a870275339594e2780054b |
| `proof-for-publish/QubesOS__linux-next__privcmd-pv-ioreq-alias-combined/README.md` | 342cc715412f4c0a4ec11e6a23eaae880539cae135f5b1c0ba9206d3acaac051 |

The body opens Brief summary with the security grounds (a compromised qube's MMIO requests land in a dom0 RAM page on a PV dom0 running the unreleased qubes-dev kernel), then the scope (no released kernel, frontend not used yet), the frame condition the qube doesn't control, and the limits (no control of dom0, no read of dom0 data). Additional information has the cause permalinks (lines 836, 1286-1301, 1227-1240), the interval tree as a limitation of the prototype, the fix direction, the lock concern marked as found by reading, the upstream status and `Related to #8552`. The Testing and verification spoiler and two plain folds follow ("Unmodified development kernel", "With the prototype"). Every fenced line was checked byte for byte against the logs. Neither overclaim from EXP-U70-VER-README is in the text, and the non-security items (EXP-U70-F02, EXP-U70-ver-NEW-01) stay in the tracker.

## Council

| Round | Kind | Critic | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking: 3 blocking, 8 non-blocking points | `COUNCIL/EXP-U70-F01-ISSUE-WRITER-20261217/round-1/RESPONSES.md`; choice recorded in `PLAN.md` |
| 2 | issue, cut-only and reader test | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points; title 0 cuts, body 12 cuts | `round-2/RESPONSES.md` |

The final title and body are the round-2 cut texts, byte for byte. The reader quoted four sentences as skimmable. All four stay, because each holds a required fact: the two interval-tree sentences (the brief's required finding and its scope), the July upstream sentence (affected code, needed by the next sentence) and the disclosure.

## Checks

- `style-check --kind issue --repo QubesOS/qubes-issues --title ...` on the final text (`checks/style-issue.txt`): 0 failures, 1 warning. The warning is S6 on the closing disclosure, which has to stay one sentence naming every model.
- `style-check --kind issue` on the proof README (`checks/style-proof-readme.txt`): 0 failures, 2 warnings, both on the page's own model line (models-line and S6), as expected on a proof page.
- proof_step.py EVIDENCE_CHECK on the lab-host folder: 0 missing files. Authorship check (gemini_text_check.py, this lane): OK for the README and for the issue body.
- Duplicate check: `logs/dup-check.log` (16:04Z), rechecked at queue time. `qubes-dev` is still at the tested head 3d13cb0c61f3, and no new qubes-issues issue mentions privcmd, ioreq or ioeventfd.
- Proof README fix: its note under the first run's decisive lines said "the first two lines come from the remap log". It's three lines (the `78.588378` line is in `remap-arm2-fixed.log`), which is now corrected. All other fenced README lines match the logs.

## Open: template conflict

`post_apply.py` `qubes_issues_template()` gives the Minor template only to `[bug:low]` and the Bug report template to `[sec:low]`. So it will refuse this item, which names "Minor bug report (Markdown template)" as the brief asks. Minor is backed by the priority verdict (P: minor, as on #11413), AGENTS.md rule 7b (":low" is P: minor), `templates.md` and the #11413 precedent (posted on Minor, label P: minor). The orchestrator decides one of two things: let `post_apply.py` map (sec, low) to Minor, or switch the item and its verdict to "Bug report (Markdown template)". The body fits both, since they share the six headings. The item's `template_conflict` field says the same.

## Models

| Step | Model |
|---|---|
| duplicate check, plan, proof README, issue title and text, responses, this summary | Claude Opus 5.5 (all 112+ assistant messages of this lane; no refusal fallback answered; Fable was unavailable at the start, `family.note`) |
| council: plan critique (round 1), cut passes and reader tests (round 2) | GPT 6.3 Astra |

Earlier steps, from the records: finding and first run by Claude Opus 5.5 (EXP-U70); independent verification by Gemini 4 Neon with Gemini 4 Carbon as fallback (EXP-U70-ver); the second run's README by Claude Opus 5.5 (EXP-U70-VER-README); kind, priority and routing by Gemini 4 Neon (PRIORITY-EXP-U70-F01-20261217).

## Hosts

- aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): lane, council, style checks.
- aws (`ip-10-77-1-179`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88): proof folder, planned texts, checks, the queue item. `JUDGE-QUEUE/held/EXP-U70-ver-privcmd-pv-ioreq-alias.md` was left untouched; the new item supersedes the old one.
- No labs or VMs were started.
