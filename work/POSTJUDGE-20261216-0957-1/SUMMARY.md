# POSTJUDGE-20261216-0957-1: verdicts

skills loaded: qubes-submission-council, qubes-description-quality (with the queue README step 3, CLARITY rules via the skills) 2026-12-16T10:05Z. Judge model: anthropic/claude-opus-5-5 (this session, every message). Final live read: 2026-12-16T10:11:35Z (anonymous API from the lab host, 7 calls, plus one for #18's comments); git-only checks with ls-remote and fresh clones. Verdicts: JUDGE-QUEUE/verdicts/<id>.json (copies in verdict-copies/), style-check outputs in style-check/, live reads in live-reads/.

| Item | Target | Decision | Reason | style-check |
|---|---|---|---|---|
| RESUBMIT-V3-ISSUES-other-1-onion-grater-15 | Whonix/onion-grater#15 (issue-edit, [sec:mid]) | post | Order condition met: #16 revision live (head b9de1e5e, tree 763c7a60, HS_DESC title). Live title and body hashes match the item, no comments, every claim on the proof page and trace, grounds pass. | issue: 0 FAIL, 0 WARN |
| RESUBMIT-V3-Kicksecure-tor-control-panel-PR-7 | Kicksecure/tor-control-panel#7 (close) | post | Our PR open and untouched. org-ai-assisted/tor-control-panel#18 (open, 28 Nov) fixes the same three bugs (commits e8c7318, 2d89a86). Comment = clean cut. | comment: 0 FAIL, 0 WARN |
| RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11 | Whonix/anon-gw-anonymizer-config#11 (close) | post | Our PR open and untouched. No effect in the default gateway (apparmor-profiles is loopback-only, listener on eth1). Proof shows the same answers. Comment = cut plus pipeline permalink repoint. | comment: 0 FAIL, 0 WARN |
| RESUBMIT-V3-app-linux-usb-proxy-PR-65 | QubesOS/qubes-app-linux-usb-proxy#65 (close) | post | Our PR open and untouched. main = revert 9d4e53d, which removed the changed loop (fresh clone). Comment = clean cut. | comment: 0 FAIL, 0 WARN |
| RESUBMIT-V3-core-admin-5-PR-1007 | QubesOS/qubes-core-admin#1007 (pr-withdraw) | post | Open, only codecov activity. Reason matches the linked measurements. Comment = clean cut. | comment: 0 FAIL, 1 WARN |
| RESUBMIT-V3-core-admin-5-PR-1010 | QubesOS/qubes-core-admin#1010 (pr-withdraw) | post | Open, only codecov activity. Test record shows four of four dom0-set protected tags dropped. Comment = cut plus pipeline permalink repoint. | comment: 0 FAIL, 1 WARN |

WARN answers: 1007 and 1010 each have S6 long_sentence on the parenthesised disclosure line. That is the required "Written with AI assistance (...)" form, and the model list is what makes it long, so it stays.

Notes for the orchestrator:
- 1007 and 1010 list push.md (the closing plan) in planned next to comment.md. post_apply.py posts only body_file, so this is harmless, but planned should hold only posted files.
- The #15 proof link goes to the qubes-whonix run page. The per-step model list sits on the README of the same proof folder (models_step.py placement). It records verification as unknown for the 12 Dec D4qw run, whose transcript is not on aws2.
- The PR-11 comment says #10 is being closed as not planned, and the PR-7 and PR-65 comments are followed by their issue closes. Those are the separate *-issue items (after these), which I did not judge.
- The live #1007 and #1010 bodies still name lab qubes in their folds. These items don't edit them (the lane recorded that).

## Steps and models (from the transcripts)

| Item | Finding | Verification | Code | Review / council | Text |
|---|---|---|---|---|---|
| onion-grater-15 | Gemini 4 Carbon | D4qw live run (model not recorded); kind and evidence check SEC-KIND-XFAM, Claude Opus 5.5 (344 msgs, all Opus); re-check by this judge, Claude Opus 5.5 | none | GPT 6.3 Astra (prose cut rounds 1-2, holdfix plan rounds 1-3) | Claude Opus 5.5 (prose_writer MODEL.txt); lane edits Claude Opus 5.5 (434 msgs, all Opus) |
| tor-control-panel PR-7 | Gemini 4 Carbon | duplicate check Claude Opus 5.5 (lane, 76 msgs, all Opus); #18 re-check by this judge | none ships | GPT 6.3 Astra (reply round 1) | Claude Opus 5.5 (prose_writer) |
| anon-gw PR-11 | unknown (attribution.json) | withdrawal evidence Claude Opus 5.5 (lane, 102 msgs, all Opus); code re-read by this judge | none ships | GPT 6.3 Astra (plan r1, shape r2, reply r1) | Claude Opus 5.5 (prose_writer) |
| usb-proxy PR-65 | unknown | withdrawal evidence Claude Opus 5.5 (lane, 72 msgs, all Opus); clone check by this judge | none ships | GPT 6.3 Astra (plan r1-2, reply r1) | Claude Fable 5.1 (prose_writer MODEL.txt) |
| core-admin 1007 | unknown | measurements Claude Opus 5.5 (L1-e2e-dom0) | none ships | w2a: Claude Fable 5.2 decision (w2a transcripts mostly Fable 5.2; 28 Gemini 4 Neon fallback msgs did internal checks only); councils GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; this lane GPT 6.3 Astra | Claude Opus 5.5 (prose_writer), cut GPT 6.3 Astra |
| core-admin 1010 | unknown | Claude Opus 5.5 and Gemini 4 Carbon (per RESUBMIT-ATTRIB) | none ships | as 1007 | Claude Opus 5.5 (prose_writer), cut GPT 6.3 Astra |

Judge steps (all items): Claude Opus 5.5, this session. No council round was re-run, nothing was posted, and nothing under claimed/, held/ or done/ was touched.

