# PREJUDGE-20261219-0435-1

skills loaded: qubes-code-quality (SKILL.md, references/repos/qubes-core-admin.md), qubes-description-quality (SKILL.md, tools/style-check) 2026-12-19T04:38Z

| Item | Decision | Reason | style-check |
|---|---|---|---|
| REV-1047-BEN-R2-pr1047-revision | post | It answers ben-grande's "Cache the result." (r4985994086): AdminVM keeps the first successful read of /sys/hypervisor/guest_type, as start_time does, and the ten later commits are unchanged. The 04:19 attribution hold is fixed (Fable 5.1 is credited for the two drafted sentences in the body, the README and the models record). | commit-msg (12 commits): 0 FAIL, 4 WARN; shape: 0 FAIL, 3 WARN, tree 2cd66334; pr-body: 0 FAIL, 11 WARN |

## WARN answers (one sentence each)
- commit-msg prefix WARN on 72ba2893 (vm/adminvm:), b3105bfe and d60067ed (ext/pci:), and a219a5ec (ext/block:): main uses these component prefixes, and ben reviewed the commits under these subjects.
- shape size: 152 non-test lines across the whole series, unchanged from the posted PR except +5 -1 in adminvm.py, and reasoned in the 17-18 Dec judged rounds.
- shape old-tests: the PV/PVH subTest loop in test_002 becomes test_002 plus test_003, because a cached value can't serve both modes on one dom0; the other removed lines are from the unchanged block fixtures commit.
- shape private: the _libvirt_domain mocks come from the unchanged PCI and block test commits and follow main's tests; the new adminvm tests add no private name.
- pr-body lead and T1 ("On main, ..."): the first sentence was kept by the earlier judged rounds and is unchanged here.
- pr-body W12 possessive x3 (lines 1, 3, 117): two are in unchanged sentences of the posted body; the third is in the required disclosure form.
- pr-body S6 long_sentence and dash_semicolon x5 (line 117): these come from the fixed one-sentence disclosure form, which names each step and its model.

## Evidence
- Verdict: JUDGE-QUEUE/verdicts/REV-1047-BEN-R2-pr1047-revision.json (post, tree 2cd66334, body a1182b6e, PR head 93d29d8e, last other activity 2026-12-19T03:41:00Z).
- style-check outputs: style-commit-msgs.txt, style-shape.txt, style-body.txt in this folder.
- The lane's transcripts on aws2 are all anthropic/claude-opus-5-5 (93 + 267 assistant messages). The prose-writer logs show claude-fable-5-1 for the two drafted sentences. RESUBMIT-ATTRIB/attribution.json doesn't exist, so the models were checked against the transcripts and logs.
- No council round was re-run; the records were complete.

## Models, per step
| Step | Model |
|---|---|
| Every check, style-check runs, verdict and this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5); no refusal fallback |
