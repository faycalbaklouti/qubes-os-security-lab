# JQ-IF5: judge for IF5-9323-pr and IF5-9582-pr

Judge lane JQ-IF5 ran 2026-12-13 01:31-01:57 UTC as a separate judge, on Opus 5.5 (which satisfies the prose rule). Both items were claimed at 01:32:47 UTC. Nothing was posted, pushed or signed, and nothing was posted on Matrix.

| Item | Decision | Why | Record |
|---|---|---|---|
| IF5-9323-pr (qubes-core-admin-client, qubes-issues#9323) | Held for spacing; judged ready; re-queued for 2026-12-17T00:40Z | Gates 1, 3 and 4 passed, and gate 2's code review passed. We opened 3 PRs in this repo in the last 24 hours, and slots are queued for 14, 15 and 16 Dec. Priority judged [bug:low]. | `JUDGE-QUEUE/held/IF5-9323-pr.md`, `items/IF5-9323-pr-spaced.json` |
| IF5-9582-pr (qubes-core-agent-linux, qubes-issues#9582) | Held, needs rework; not re-queued | In foreign mode (the Qubes default) it would reverse upstream 59736122, the Tailscale DNS-leak fix. A deterministic check shows main `['100.100.100.100']` vs the patch `['10.139.1.1', '10.139.1.2']`. Its tests are in `test_tools.py` instead of #711's `test_setup_dnat_to_ns.py`, and it conflicts with our own #705. Spacing too. | `JUDGE-QUEUE/held/IF5-9582-pr.md` |

## Files in this lane dir
- `pr-9323-title.txt`, `pr-9323-body.md`: the judged title and body (23,039 chars, down from 57,943).
- `qubes-core-admin-client-9323-judged.bundle` and `.patch`: unsigned commit c141e249deaa2b43db8eb5776a34f7b7e7b98ab6. Same tree 5ff49033 as the lane's 75080fe1; message rewrapped to 72 columns.
- `commit-msg-9323.txt`: that message.
- `evidence/chk9582.py`, `evidence/chk9582.out`: the deterministic main-vs-patch check for 9582.
- `evidence/ctx.txt`: repo context (history of the changed lines, CI, packaging, NM config).
- `evidence/s1.sh` to `evidence/s5.sh`: the scripts run, each logging boot_id and hostname. aws boot_id is 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.

## Checks
- Matrix inbox, checked 01:44 and 01:53 UTC: no message from an `:invisiblethingslab.com` account after 2026-12-13 00:25 UTC. The 4 ITL rows are ben's, from 12 Dec.
- No temporary local clone was made. All repo work ran on aws in `work/`, which was removed after the evidence was saved. The local scratch dir was deleted.

## For the orchestrator
- IF5-9323-pr-spaced is ready to post at its slot. The poster's steps are at the end of the held record.
- IF5-9582 needs a rework lane. The held record lists the failing states as tests, the live runs to add, and the body fixes.
- #9323 and #9582 both carry eol-4.2-candidate. Our live runs show both still affect 4.3, but nobody has said so on the issues. The 9323 PR at its slot will show it. A short "Affects 4.3" comment is an orchestrator decision; this judge posted none.
