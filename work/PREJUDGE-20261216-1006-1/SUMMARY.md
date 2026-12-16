# PREJUDGE-20261216-1006-1: SUMMARY

skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T10:07Z. No repository guide exists for qubes-whonix under references/repos/.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-Whonix-qubes-whonix-PR-11 ([Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11)) | post | Tree 6efcc31f (one fix commit cf4342e7 on current master) and body.md (sha256 e1f93c4c) pass every check. The earlier hold (a shape round after code round 3) is now settled by the orchestrator's 10:03Z decision. | commit-msg 0 FAIL 0 WARN; shape 0 FAIL 1 WARN; pr-body 0 FAIL 0 WARN |

Verdict: JUDGE-QUEUE/verdicts/RESUBMIT-V3-Whonix-qubes-whonix-PR-11.json (title `replace-ips: open /home config paths with O_NOFOLLOW [bug:low]`, pr_head_seen b392e8c9, no other activity on the PR).

## Answers to the WARNs
- shape `size`: 42 changed non-test lines, above 30. The checks have to run on the opened descriptor, because a check on the path can be raced. Truncation moves after the checks, and the descriptor is closed on failure. The shape critic said ship, and the old head was 50 lines.

## Notes (not blocking)
- push.md is an instruction file that isn't posted. It still names an older proof permalink (13f990f7); the body has the correct 7493ef3f link.
- The Whonix PR template's legal checkbox isn't in the body, the same as in the live body. Ticking it is the account holder's decision.
- lanes4 doesn't resolve from aws2. The lane ran on aws2, so all of its transcripts were readable.

## Style-check output
### commit-msg (--kind commit-msg --repo Whonix/qubes-whonix)
```
INFO subject: 52 characters; Whonix/qubes-whonix subjects: median 38, p90 58
INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 10: "Open files under /home with O_NOFOLLOW and O_NONBLOCK, and" -> start with a short subject; move the detail after the verb or into its own sentence
result: 0 failures, 0 warnings
rc=0
```
### shape (--kind shape --git <checkout at cf4342e7> --base origin/master; no review to pass as --last-review)
```
INFO tree: 6efcc31fecac4e21c7bf01bad19945a2970cfa6e (record this hash with the shape review; push only this tree)
WARN size: 42 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 0 test code lines for 26 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 1 warnings
rc=0
```
### pr-body (--kind pr-body --repo Whonix/qubes-whonix --title "replace-ips: open /home config paths with O_NOFOLLOW [bug:low]")
```
INFO title: 52 characters before the tag
INFO words: 155 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
INFO S2 heavy_subject: [low] line 1: "A FIFO in place of either config file" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 5: "is skipped" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 7: "are now skipped" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
rc=0
```

## Model record
| Step | Model |
|---|---|
| judging (all checks, verdict, this summary) | Claude Opus 5.5 (anthropic/claude-opus-5-5), every assistant message of this session; no refusal fallback |
