# RESUBMIT-V3-core-admin-client: lane notes

Lane host: aws2 (hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Session 01a27ce1-67cf-775c-9edc-29a20bdbf359.
Model of this lane: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5; writer gate moved the lane from Fable 5.2 at 2026-12-16T03:24:36Z, family.note).

skills loaded: qubes-code-quality (debe010d), qubes-description-quality (05feccfa), clear-human-communication (bb48f5b4), qubes-submission-council (cbac893b), qubes-maintainer-review (988273c9) 2026-12-16T03:32:06Z
guide read: qubes-core-admin-client (references/repos/qubes-core-admin-client.md bb56e0ae) 2026-12-16T03:32:06Z
rules read: /srv/lanes/AGENTS.md, /root/.omo/agent/AGENTS.md, rules/REVIEW-RULES.md, rules/CLARITY-RULES.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-16T03:32:06Z

## Log
- 2026-12-16T03:30Z upstream main e0746d6 (includes our #540 as 1d5b0d3). PR heads: #546 1657a8a, #541 873d64a, both on 9bd168a. GitHub snapshot taken 2026-12-16T03:03:15Z.
- Maintainer words: marmarek's `PipelineRetry` on #546 (2026-12-15T03:03:49Z) and on #541 (2026-12-15T03:05:18Z). That retriggers CI and asks nothing, so no reply is owed on either PR. No reviews, no inline comments.
- Duplicate check: JUDGE-QUEUE items/claimed/held/held-archive/held-released/prejudge/verdicts have nothing for #546 or #541; done/ has only the creation of #546 (EXP-U1b-ver-qvm-template-regular-files-pr.md). tracker docs/submissions.md lists both as ours. This lane revises our own open PRs; no other PR covers them.
- Earlier reworks: RESUBMIT-CODE-core-admin-client (PR-546, revision a6720915) and RESUBMIT-CODE-core-admin-client-w2a (PR-541, revision c401443b). Neither queued an item. Both ran on host <lab-host> (boot_id f5499e3c), not this aws2 (qubes-lab-aws2); /srv/lanes/RESUBMIT-CODE-core-admin-client*/out.jsonl does not exist here and `lanes4` does not resolve. So their code counts as unverified (brief): any code change is written again in this session. Their decisions and proof logs are read as input only.
- Attribution of the posted code (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB): #546 patch Claude Opus 5.5 (EXP-U1b-ver), #541 patch Claude Opus 5.5 (session "Upstream Qubes OS performance review fixes").
- 03:45Z #546 gap reproduced on aws2 with GNU tar 1.35 as user nobody: the posted os.walk() refused nothing in a 0300 template directory, truncate cut 1984 -> 512 bytes (PR-546/repro-0300.md).
- Owner notes and options: PR-546/PLAN.md, PR-541/PLAN.md. Council plan rounds 03:46Z: #546 clean (GPT 6.3 Astra), #541 blocking 4 points (GPT 6.3 Astra), all answered (round-1/RESPONSES.md).
- Code written in this session on main e0746d6, every line by Claude Opus 5.5 (no reuse of the earlier reworks' code, whose transcripts are not on this host).
- Duplication counts (C3.7). #546: walks over the extracted tree 0 on base, 1 on head; refusal idiom (stderr + return False) after extraction 1 on base, 3 on head (two new, distinct conditions). #541: loops over _vm_objects in refresh_cache() 1 on main, 2 on the posted head, 1 on head.
- Triage of review findings (C3.8). #546 round 2 (Gemini 4 Neon): regular-file case added to the test (a: test of the owner, no new branch); messages rewritten (a). Round 1 and 3 points: messages and plan only. The listing-error refusal is outcome (b): reproduced with real tar as non-root (repro-0300.md) and live (run.log, PR-head arm). #541 rounds 1-3: test list replies, identity assertion, messages (a); the unconditional cache_enabled check and second loop removed (a). Nothing found on main was folded in.
- git diff --shortstat against the base. #546: posted 46 insertions (vs 9bd168a) -> 46 after round 1 -> 52 after round 2 (+6 test lines for the regular-file case) -> 52 final. #541: posted 64 -> 42 after round 1 -> 39 after round 2 -> 40 final (+1 identity assertion).
- CI image localhost/rv3cac-ci:f45 = qubesos-ci:latest + the two jobs' before_script packages (ci/Containerfile); CI jobs per commit and unit arms on the lab host; the image was removed at 04:45Z.
- One full-suite run of ed67ba4 had an extra error in test_071_validators while two other CI containers ran; a solo rerun shows only main's 2 test_300_r4_no_space errors (Xvfb under load, not the change).
- Shape rounds (GPT 6.3 Astra, verdict ship): #541 tree c92aa706 at 04:2xZ, #546 tree d3341bcf at 04:33Z. style-check --kind shape: 0 failures, 0 warnings on both.
- Live #541: perf2bm (bare-metal Qubes OS 4.3.2, KSM run=0 in dom0) under /root/e2e/LOCK and LOCK.display, 04:24-04:29Z, SWAP START/END lines, stock restored, rpm -V shows only the pre-existing /var/run/qubes mode difference before and after, throwaway qube rv3c541-a removed. Restart window CurrentState 49 / 0 / 49.
- Live #546: dom0 lab (Qubes OS 4.3.2) under /root/e2e/LOCK, 04:27:52-04:34:14Z, SWAP START/END, rpm -V clean, no rv3c546 qube left, scratch dir removed at 04:45Z.
- Real templates: 18 newest R4.3 template packages contain only regular files and directories (drwxrws--- / drwxrwxr-x), header check 04:33Z.
- Bodies: prose_writer.py (Claude Fable 5.1); #546 needed two reruns (security-grounds FAIL, then the pylint/test-job wording); #541 one rerun (same wording). Disclosure sentence added by this lane.
- 04:47-04:51Z prose rounds (cut-only plus reader test, GPT 6.3 Astra): both clean; body.md and title.txt of each PR are the cut texts byte for byte. council.py had been updated at 04:37Z: a title read on its own is gated only on reader question 1.
- 04:52Z proof READMEs: "Not tested" sections added (Debian and Arch builds for #546; Qube Manager and release 4.3 for #541) so every claim of the bodies is on the proof page; style-check --kind issue 0/0 on both.
- 04:5xZ live state re-read (anonymous API): #546 head 1657a8a, #541 head 873d64a, 2 comments each, 0 review comments.
- 04:57Z queued JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-PR-546.json and -PR-541.json (pr-revision); every referenced path checked on the lab host; bodies, titles and bundles checked by sha256 against the council artifacts and push.md.
