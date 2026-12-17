# PREJUDGE-20261217-2003-1

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council (2026-12-17 20:04 UTC)

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-usb-proxy-2-PR-65 | post | Every check passes. The earlier hold (19:31Z, a proof page out of date) is fixed in tracker 574e8969, and the body changed only by that proof link. The code diff equals the shape round 4 diff, and each commit passes TC_30 on its own (re-run here: 15, 15, 22). | pr-body 0 FAIL 0 WARN; commit-msg 0/0 on all three commits; shape 0 FAIL 2 WARN |

## WARN answers

- shape size (69 non-test lines, above 30): ben-grande's review asked for new behaviour (cache set only after success, no duplicate events), which needs the QubesDB hold, the comparison after the call and the one-call-per-port refusal. Shape rounds 3 and 4 already removed what wasn't needed.
- shape test ratio (3.9, 118 test lines): each test covers a case that ben or the council raised (paused attach and detach, the event during a call, a failed detach after a real change, overlapping calls), and the ratio is below the FAIL bar.

## Verdict inputs

- PR head 227e4adc95eee1a292a3d31cfb4ed9e96c27f78a, main 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2, newest human activity 2026-12-17T09:30:03Z (ben-grande), final anonymous read 20:10Z.
- Approved tree 642897d892276198766e2c2bbf492238a79b32f6, body sha256 f235e660cf45b152746993203f1ff189c3f277e96f7ce9fda24913014eb775c3, title `q-dev: list attachments from the cache again [bug:mid]`.
- Not checked here: push.md (executor instructions, not posted) still names proof commit 9823495b in its body row, while body.md links 574e8969. Both are the same proof folder, and 574e8969 only adds the models table, so this changes nothing that gets posted.
- RESUBMIT-ATTRIB/attribution.json doesn't exist; attribution-v1.json is the record, and the item's models list says so for the unknown finding session.

## Models used for each step

| Step | Model |
|---|---|
| judging (all checks, test re-run, verdict, this summary) | Claude Opus 5.5 (anthropic/claude-opus-5-5; all 17 assistant messages in this session's transcript, no fallback) |

Style-check outputs: style-check-body.txt, style-check-commits.txt, style-check-shape.txt in this folder.
