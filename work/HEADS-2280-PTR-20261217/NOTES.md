# HEADS-2280-PTR-20261217 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (sections 0-5; the patch-only sections don't apply to an issue edit) 2026-12-17T03:31Z
guide read: none exists for linuxboot/heads (no qubes-code-quality/references/repos/heads.md, no STYLE-*/repos/heads.md on aws)
host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, lane.conf anthropic/claude-opus-5-5 max; family.note: Fable unavailable at start)

- 2026-12-17T03:32:07Z: live #2280 and #2295 read with the anonymous REST API (live/*.json). #2280: open, 0 comments, body sha256 5465d2c6b5100e5fe36f66eaca253c0fd5fc5e8951eb68fcde9fc02b7e429c88 (= JQ14-B2D/posted-2280.md, our 12 Dec PATCH), title sha256 c5c0f01b502b65901cd3987c0603b43978cd99dc8b0e6d31837c42826bd7209f.
- #2295: open, draft, not merged, by tlaurion (COLLABORATOR), created 2026-12-15T14:55:54Z, "Fixes #2280"; 2 comments, both coderabbitai[bot]; nothing addressed to us.
- Duplicate check: JUDGE-QUEUE has one earlier item for #2280 (B2D-heads-2280-update, done 12 Dec, the body now live); nothing about #2295 in items, claimed, held or done; submissions.md lists #2280 only.
- Edit: one paragraph inserted under "### Patches (anonymous RFC)"; difflib shows a single insert opcode (blank line + the sentence); new body sha256 c689cf5c9e0ea3d16fe42be736cf8b725e1aff6426c226085e25eef8e30d39cf.
- style-check (issue, linuxboot/heads, live title): old and new give the same 2 FAIL and 11 WARN (17 with --all-linguistics); only the line numbers after the insert and the word count (608 -> 619) differ. The new line has no finding.
- Applier check: post_apply.py (tracker ops/tools, synced 03:32Z) holds a body whose style-check has any FAIL (resubmit_apply.style_check) and one whose last line isn't 'Written with AI assistance: <one sentence>.' without a 'Models used:' line (disclosure_problems). Both apply to the untouched trailer and lead of this body, so the item needs an orchestrator decision at apply time (see SUMMARY.md).
- council round 1 (--kind issue, GPT 6.3 Astra): clean in 80 s; one cut (" for this issue") accepted; final body = round-1/cut-body.md, sha256 278883127a98821c9dd4e2f6d2c7240188988c560a37f8f57f40e400b81451a0; answers in COUNCIL/HEADS-2280-PTR-20261217/round-1/RESPONSES.md.
- style-check on the final body: same 2 FAIL and 11 WARN as the live body (style-check-final-*.txt); words 608 -> 616.
- 2026-12-17T03:48:38Z: re-read before queueing: #2280 open, 0 comments, body and title sha256 unchanged; #2295 open, draft, not merged (live/recheck-*.json).
- transcript: 32 assistant messages so far, all anthropic/claude-opus-5-5 (no refusal fallback).
