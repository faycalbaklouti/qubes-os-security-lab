# JQ-MV2-T: judge for lane MV2-T's test-result comments on palainp's Mirage fixes (2026-12-13T16:57Z)

Independent clarity and maintainer-view judge for the five MV2-T judge-queue items, claimed at 16:45:23Z (aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725). I wrote none of these texts. All five passed every gate and were posted; our superseded PRs #242 and #13 are closed (not merged).

| Item | Decision | URL |
|---|---|---|
| MV2-T-mirage-firewall-243-comment | done | https://github.com/mirage/qubes-mirage-firewall/pull/243#issuecomment-7676363623 |
| MV2-T-mirage-firewall-244-comment | done | https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459 |
| MV2-T-mirage-dnshole-14-comment | done | https://github.com/palainp/qubes-mirage-dnshole/pull/14#issuecomment-7676368626 |
| MV2-T-mirage-firewall-242-close | done, PR closed (not merged) 2026-12-13T16:56:01Z | https://github.com/mirage/qubes-mirage-firewall/pull/242#issuecomment-7676372402 |
| MV2-T-mirage-dnshole-13-close | done, PR closed (not merged) 2026-12-13T16:56:04Z | https://github.com/palainp/qubes-mirage-dnshole/pull/13#issuecomment-7676373326 |

## What I changed before posting
- #243: split one 48-word setup sentence; the root-DNS observation got its own paragraph. Claims checked against `MV2-T/e2e/fw/summary.json`.
- #244: fixed one overstated sentence. It said a live rule change and `dsthost=` rules with DNS answering "gave the same results as main in both setups"; behind the OpenBSD-like netvm `dsthost=` is point 1 itself, and the rule change there ran only on #244 and the merged build (`F-C-normal-main` has no `reload.txt`). Also plainer wording for the DNS-down and NXDOMAIN notes, two long paragraphs split, and a permalink to `question-239-point3.md` (harness source and notes) inside the harness fold.
- dnshole#14 and both closing lines: posted as written.
Judgements: `judgements/`; exact posted texts: `texts/` (sha256 in each done record).

## Gates
1. Live re-read at 16:49Z and again right before each post: #243 (head 9a2b99ed), #244 (60482a73), dnshole#14 (db3cdc8d) open, unmerged, on the tested heads, 0 comments or reviews; #242 and #13 open, 0 comments. palainp had not merged, closed or changed course.
2. Each result comment leads with the answer to what he asked, keeps the key before/after lines visible (all found verbatim in the folds), folds the full traces, links a proof permalink that answers 200 logged out, answers his #244 question, and ends with "Written with AI assistance.".
3. #242 was closed only after the #243 and #244 comments went out (both tests passed), #13 only after the #14 comment (test passed). Nothing pushed to either branch.
4. No duplicates: 0 comments on every target before posting.

## Verification (API re-fetch 16:57Z)
| Target | Comments | Ours, identical | Last line | State |
|---|---|---|---|---|
| mirage/qubes-mirage-firewall#243 | 1 | 1 | Written with AI assistance. | open, merged=false, head 9a2b99ed |
| mirage/qubes-mirage-firewall#244 | 1 | 1 | Written with AI assistance. | open, merged=false, head 60482a73 |
| palainp/qubes-mirage-dnshole#14 | 1 | 1 | Written with AI assistance. | open, merged=false, head db3cdc8d |
| mirage/qubes-mirage-firewall#242 | 1 | 1 | Written with AI assistance. | closed, merged=false, head e76dc9a2 |
| palainp/qubes-mirage-dnshole#13 | 1 | 1 | Written with AI assistance. | closed, merged=false, head 7781c7e8 |

Judge queue: all five MV2-T items are in `claimed/` and `done/`; none in `held/`. Every public action is logged in ACTIONS.md (16:55-16:56 UTC).

## Maintainer steer checked
- `/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl` (read 16:51Z and 16:57Z): 12 lines (6 messages, each logged twice), newest the user's 14:24Z note; the only ITL messages are ben's two from 12 Dec (an openQA link request and a qubes-devel link); nothing about Mirage or palainp; `matrix-pending.json` empty.
- `forum-inbox.jsonl`: nothing from palainp or the Qubes team since his 12 Dec post; the newest posts (13 Dec) are community discussion, information only.

## Follow-ups for the orchestrator
1. The five public actions are not announced on Matrix (judges never post there).
2. If palainp answers on #243, #244 or dnshole#14, reply calmly and only to what he asks; wait at least a day before any change we push (rule 7e). These are his PRs, so we push nothing to them.
3. #243 and #244 each conflict with main only in `qubes-firewall.sha256` since our #241 was merged; the #243 comment tells him. Nothing for us to do.
4. Still open upstream, by his choice: point 2 of #238 (he plans a separate PR) and point 3 of #239 (he needs more time; the #244 comment answers his question without a patch). For his projects, issue first and wait for him before any PR.
5. The older held items MV2-mirage-firewall-242 and MV2-mirage-dnshole-13 (JQ-MV2) are obsolete and stay unposted.
