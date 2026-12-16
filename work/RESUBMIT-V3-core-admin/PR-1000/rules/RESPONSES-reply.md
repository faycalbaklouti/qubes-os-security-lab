# RESPONSES: council RESUBMIT-V3-core-admin-PR-1000-rules-reply, round 1 (cut-only, reply)

Author of the text: Claude Fable 5.1 (prose_writer.py, WRITER-OUT model=claude-fable-5-1). Facts, code change and scratch check: Claude Opus 5.5.
Critic: openai/gpt-6.3-astra (cut and reader). RESULT: clean (0 open reader points).

- Three cuts: all taken as given. The cut of the second sentence dropped "the expired rule would stay in firewall.xml without firewall-changed firing", but the third sentence (scratch run) still says it, so nothing was restored.
- After the cuts, one punctuation edit for style-check S6: the semicolon in the last sentence became a full stop. No words changed.
- Reader 3, "doesn't say where the comparison happens": not added. Ben's comment sits on that line of dispvm.py, so the thread shows where.
- Reader 5 and 7, a regression test for expired-rule removal with the revision: the revision doesn't touch Firewall.save() or _expire_rules(), so their behaviour is the stock behaviour, covered by the existing test_006_auto_expire_rules. Per-commit CI results are in ci.md.
- Disclosure line added by the lane, naming every step and model.

style-check --kind reply: 0 failures, 2 warnings (W11 identifier density). Kept: ben asked about Firewall.save(), and the answer is which caller breaks (`_expire_rules()`, `load()`, `Rule.__eq__`, `api_rule`); words alone would be vaguer for him.
