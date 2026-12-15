# RESUBMIT-PROSE-core-admin-linux-w2 lane notes

host: this lane runs on aws4 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330; the ssh alias aws4 points to 127.0.0.1 here), not on aws2 as the brief's context says. Lab host aws: <lab-host>, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725. Council rounds run on aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) as the brief says, with every artifact on the lab host (aws:/ paths).

model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic; every assistant message in this lane's out.jsonl is claude-opus-5-5). The lane is configured for Claude Fable 5.2; the writer gate chose Opus 5.5 at 2026-12-15T16:26:26Z because Fable was unavailable (family.note). So "Claude Fable 5.2, which is you" reads as Opus 5.5 here: text by Claude Opus 5.5, and council.py runs with --author anthropic/claude-opus-5-5.

skills loaded: qubes-description-quality f4e23140, qubes-code-quality 89ff5616 (repository guide references/repos/qubes-core-admin-linux.md 0e0b8e30), clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T16:30Z (sha256 prefixes recorded 16:58Z)

inputs read (16:27-16:58Z): RESUBMIT-CODE-core-admin-linux-w2 (STATUS done, SUMMARY.md, NOTES.md, PR-250/251/253 DECISION, FACTS, patch, push.md, RESPONSES, TRACKER-NOTE), JUDGE-QUEUE items RESUBMIT-CODE-core-admin-linux-w2-251.json and -253-withdraw.json, JUDGE-QUEUE/README.md, OPS-RESUBMIT-APPLY-REPLY (TEMPLATE-NOTES.md, resubmit_apply.py key handling), RESUBMIT-ATTRIB/attribution.json (entries #250, #251, #253), SEC-KIND-XFAM/final (no entry for these PRs or for QubesOS/qubes-issues#11359 and #11373), GITHUB-SNAPSHOT taken 2026-12-15T16:21:44Z (#251: no comment or review; #253: only the Codecov bot comment), tracker proofs QubesOS__qubes-core-admin-linux__251 (12 Dec) and __251-nohostonly (15 Dec), L8-e2e-build-boot lane records, docs/submissions.md.

#250: no text from this lane. The code lane w2 skipped it as duplicate work (its SUMMARY.md and PR-250/DECISION.md): lane RESUBMIT-CODE-core-admin-linux owns the revision and is still running (16:35Z: its council round 3 on commit a6a034e, tree 997702d4, in progress; no STATUS, no queue item). The #250 body belongs to that lane's prose step once its code is final.

#251: code lane kept the tree 5ba87bf2 and wrote a new commit message (32b4331d); queue item kind pr-revision (a message-only force-push is still a push, so it stays pr-revision and is not turned into pr-body-edit).

#253: code lane withdraws the PR (close with one comment, push nothing; queue item kind pr-withdraw, which resubmit_apply.py does not handle, so a judge carries it out).

titles: no kind change (SEC-KIND-XFAM/final has nothing for these items; #11359 and #251 both bug:mid, #11373 and #253 both bug:mid), so no title.txt.
