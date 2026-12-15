# REV-999-BODY lane notes

host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (lane host); lab host `aws` boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality (with references/repos/qubes-core-admin.md), qubes-maintainer-review 2026-12-14T18:01:49Z
guide read: qubes-core-admin 2026-12-14T18:01:49Z

## Facts checked for the texts (sources)

- Two triggers, both live on Qubes OS 4.3.2 with the official qubes-core-dom0 4.3.53-1: A (restart 97 s before expiry) and B (named disposable of a disposable template with the rule); 3/3 pings passed 8 s after expiry, QubesDB kept the accept rule (logs/live/1-before-stock.txt); 10-minute check (logs/live/4-stock-10-minutes.txt: 600 s after expiry, 3/3).
- With the change: rule first observed absent +0.02 s (A) and +0.09 s (B), polled every 0.2 s; 0/3 pings (logs/live/2-after-patched.txt). Stock again: bug back (logs/live/3-stock-again.txt).
- Installed RPM built from 434fe072; qubes/firewall.py and qubes/vm/mix/net.py blobs equal to the final backport e4862268, whose added and removed lines equal b9dea620's (backport-equivalence.txt). Cherry-pick to v4.3.53: two context conflicts.
- Unit: base (main's code under the commit's tests) 5 failed, fix 70 passed (logs/unit/revert-check/base.txt, fix.txt). Whole suite: same 50 failing tests on main and the commit (diff of the FAILED/ERROR lines, run 14 Dec 18:5x on the published logs: "same").
- `%systemd_postun_with_restart qubesd.service` in rpm_spec/core-dom0.spec.in on main and v4.3.53: an update of qubes-core-dom0 restarts qubesd.
- Qube Settings: ui/settingsdlg.ui "Allow full access for " + spin box + " min"; qubesmanager/firewall.py writes expire= for it (qubes-manager main 55a87fe7).
- Size: b9dea620 vs 54618967: 4 files, +111 -14 (code +32 -12); PR head cbb0d313: +589 -26 (code +136 -24) (DUPLICATION.md, PR files list in the snapshot).
- Upstream main moved to a9419362 (4 commits since 54618967, none in the four files; git ls-remote 18:47 UTC). PR head still cbb0d313.
- The three changed lines of test_006_auto_expire_rules in b9dea620 are the same as the PR head's (snapshot diff), whose patch model is not recorded (RESUBMIT-ATTRIB: patch "unknown").

## Writer model and route

This lane ran on anthropic/claude-fable-5-2 from 17:59 UTC; a provider failure moved it to ai-gateway-anthropic/claude-fable-5-2, then another to anthropic/claude-opus-5-5 (about 18:5x UTC). PLAN.md, prose.md, trailer.md, reply.txt and title.txt were written after the second switch. SUMMARY.md has the per-message model counts from out.jsonl.

## Style-check warnings and their answers

- body.md, WARN S6 long_sentence on `Models used: ...`: kept; the model line has a fixed one-line form (D2.1, AGENTS.md rule 4).
- reply.txt, WARN S6 long_sentence on `Written with AI assistance (...)`: kept; fixed disclosure form for comments (D5.1).
- body.md, INFO S3 "is affected": kept; it is the project's own phrase (label `affects-4.3`).
- body.md, INFO words 377: reference data. About 78 of them are the issue, model and disclosure lines; every visible sentence carries one D2.1/D2.3/D4.1 fact.
- reply.txt, INFO words 126: about 45 are the disclosure line. The brief asks for the size numbers and what was removed, and C6.3 for the reason we didn't take his design.

## Final check (after the arbiter round, 14 Dec 22:0x UTC)

- body.md: 0 FAIL, 1 WARN (S6 on the fixed-form `Models used:` line, kept); detectors ran (spaCy in /root/venv-style).
- reply.txt: 0 FAIL, 0 WARN (the earlier S6 warning on its disclosure line went away when the line was shortened).
- The first fold's command block passes `bash -n` (fold1-commands.sh).
- Texts are byte-identical to the inputs of council round 5 (RESULT: clean).
