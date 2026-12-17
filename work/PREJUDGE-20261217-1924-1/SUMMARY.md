# PREJUDGE-20261217-1924-1

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5), every step (reads, checks, verdict), no refusal fallback. Checked 17 Dec 2026 19:25-19:31 UTC on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636).

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-usb-proxy-2-PR-65 | hold | Code, commits, body and council pass. The published proof page the body links (tracker 65b4e5fa) is stale on the point ben-grande asked about: branch-patches/0001 still has the pre-N3 commit-1 message ("so only the caller reports"), the "Not covered" gap sentence is the wording N3-REVIEW rejected, the commit table drops the cache condition of the hold, and the models table says the N3 review is "pending". The code lane RESUBMIT-V3-app-linux-usb-proxy-2 should regenerate branch-patches from a7c7646, rewrite those README lines and the review row, get a cross-family check of that change, have it republished, and update PROOF_URL in body.md and the three replies. Then re-judge. | commit-msg 0/0 on 3fdfe2a, 92bb842, a7c7646; shape 0 FAIL, 2 WARN; pr-body 0 FAIL, 0 WARN (225 words) |

## WARN answers
- shape WARN size (69 non-test lines): ben asked for new behaviour (update only after success, no duplicate events), not a smaller diff. About 20 of the lines restore fbe494a. The lane's SUMMARY.md explains why the smaller rollback option keeps the early update ben rejected.
- shape WARN test-ratio (118/30 = 3.9, below the FAIL line): each test covers a case ben asked about or a correctness case of the hold, and each one fails when its piece is removed (lane unit/SUMMARY.txt).

## What passed (details in the verdict's checks)
- Live state at 19:31Z: PR open, head 227e4ad, main 9d4e53d. The newest activity by another person is ben-grande's review of 2026-12-17T09:30:03Z.
- Bundle head a7c7646 has tree 642897d8, which equals tree_hash. Its diff against 9d4e53d equals the diff shape round 4 reviewed (sha256 19be5361...f814). The tests are in their own commit. The author is the noreply identity, with no trailers.
- Transcripts on aws2: both code lanes contain only claude-opus-5-5 messages, and N3-REVIEW 1-3 only gpt-6.3-astra. GRANT-ROUND-4 is in /srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65/.
- The body equals the reviewed text, except for the PROOF_URL replacement. Its disclosure sentence matches the records.
- Not rerun here: the per-commit unit tests (15/15/22, taken from the lane's records) and the live runs.

## Note for the orchestrator
The three reply items (-reply-attach, -reply-detach, -reply-events) link the same proof page. The events reply now says something different from the page's gap sentence, so the republished page should land before any of them are posted.

Files: style-check-PR-65.txt (full output).
