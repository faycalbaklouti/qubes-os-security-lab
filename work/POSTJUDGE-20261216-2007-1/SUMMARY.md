# POSTJUDGE-20261216-2007-1 (summary)

Judge: anthropic/claude-opus-5-5 (all 18+ assistant turns of this session on that model). One item; no mail items.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| EXP-U45-01-FABLE-A2 (new-pr, QubesOS/qubes-ansible, `proxy: always create a new management disposable [sec:mid]`) | hold | Code written only by lane EXP-U45-01-FABLE on lanes4, with no readable transcript. This lane applied its patch with `git am` and changed no code. Also: the body differs from council round-3's cut text in three sentences (no orchestrator decision), the linked proof page has no per-step models section, and I'd set `[sec:low]` | pr-body 0 FAIL / 5 WARN; commit-msg fix 0/1, tests 0/0; shape 0/1 (72 non-test lines) |

## What would fix it

1. A Claude code lane (Opus 5.5 or Fable 5.1) on aws2 writes the fix and its tests again in its own session, then re-runs the shape review (`council.py --kind shape`, another family). The end-to-end proof is re-run if the tree changes from 556e3130.
2. The posted body must be byte for byte the last council round's text. Either revert the three post-round-3 rewordings or get a line in `R/EXP-U45-01-FABLE-A2/ORCHESTRATOR-DECISIONS.md` that names them.
3. The publisher republishes the proof page with its "Models used for each step" section (models_step.py), and the body links that commit.
4. A priority judge settles `sec:mid` against `sec:low`. The Salt twin qubes-issues#11412 is `sec:mid` and already needs a paranoid-mode restore of an untrusted backup. This one also needs the opt-in qubes-ansible package in dom0 and a play run from dom0. EXP-U45-ver noted the same.

## Checks (details in verdicts/EXP-U45-01-FABLE-A2.json)

Pass: kind, duplicates (none by us on qubes-ansible; fork branch absent; finder's item superseded), maintainers' latest word (#11412 open, no comments), timing, second family, security grounds, style checker (no FAIL), template (n/a), code (bundle head ada8572d, tree 556e3130 = shape-reviewed tree, base 81a852b5 = upstream main, author and committer correct, no trailers).
Fail: authorship (lanes4 code), council (body not byte-identical to round 3), claims visible (no models section on the proof page), text rules (unverifiable code-author claim), priority.

## Style-check WARN notes

- pr-body: the lead names `disp-mgmt-<target>`, the qube name the reader needs. The four S6 warnings are on the one-sentence disclosure. Neither blocks.
- commit-msg fix: S11 `--` is the option `--paranoid-mode`.
- shape: size 72 lines (+33/-39); round-5 shape review said ship.

Saved outputs: sc-pr-body.txt, sc-commit.txt, sc-shape.txt in this dir.

## Steps and models (from transcripts)

| Step | Model | Source |
|---|---|---|
| Finding | Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | writer's SUMMARY (EXP-U45 transcript, not re-counted here) |
| Verification | Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra | EXP-U45-ver (writer's count) |
| Fix and tests (code) | unverified (lanes4 lane EXP-U45-01-FABLE; council records say Claude Opus 5.5) | no transcript on aws2; lanes4 unreachable |
| Rebuild, end-to-end run, proof, texts | Claude Opus 5.5 (257 turns), Claude Fable 5.1 (64 turns), GPT 6.3 Astra (4 fallback turns in attempt 1, no item work) | aws2 /srv/lanes/EXP-U45-01-FABLE-A2/attempt-1..3 and out.jsonl, counted by me |
| Reviews | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | COUNCIL/EXP-U45-01-FABLE rounds 1-6, COUNCIL/EXP-U45-01-FABLE-A2 rounds 1-3 |
| This judgement | Claude Opus 5.5 | this session |
