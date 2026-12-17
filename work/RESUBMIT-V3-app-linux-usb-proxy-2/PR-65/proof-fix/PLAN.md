# PLAN: bring the PR-65 proof page up to date with head a7c7646

Item: RESUBMIT-V3-app-linux-usb-proxy-2-PR-65 (QubesOS/qubes-app-linux-usb-proxy#65). Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5), lane RESUBMIT-V3-app-linux-usb-proxy-2, 17 Dec 2026.

## Why

The pre-judge held the item (automatic round 1). The proof page the body links (tracker 65b4e5fa, republished as c11d1225 with the same README) is out of date on the point ben-grande asked about:

1. `branch-patches/` has the old commits 0fff5af, ab3c29a and 1d44ef0. The message of 0001 still has the clause N3 removed ("so only the caller reports a successful attach or detach").
2. The "Not covered" paragraph still has the gap wording N3-REVIEW rejected: "as it was before this revision", "in the milliseconds", "it still sends one extra `device-attach`".
3. The commit table describes the hold without its cache condition ("While a call runs, the QubesDB watch holds back attachment changes of that port").
4. The generated models table says the N3 review is "pending". N3-REVIEW, N3-REVIEW-2 and N3-REVIEW-3 (GPT 6.3 Astra) are all done, and the last one passed.

Code, tests, trees, commit messages, body text and replies don't change. Final tree stays 642897d892276198766e2c2bbf492238a79b32f6, head a7c7646.

## Options and choice

| Point | Options | Choice |
|---|---|---|
| 1 | (a) regenerate all three patches with `git format-patch origin/main..a7c7646`; (b) edit 0001 by hand | (a): the page then shows exactly the commits that ship, and the file names stay the same because the subjects are unchanged |
| 2 | (a) the wording n3-review/README.md proposed, which mirrors the reply that passed N3-REVIEW-3; (b) cut the gap sentence | (a): the page links from the events reply, so it should state the same gap the reply states |
| 3 | (a) add the cache condition with the commit message's own words; (b) cut the hold from the row | (a): same words as commit 1, "on a port that is already in the cache" |
| 4 | (a) fix the item's `models.review` and `council` record, and let the pipeline regenerate the table; (b) edit the table on the page | (a): the brief says the pipeline writes that table from the field, not the lane |

One more line I'll correct, because it isn't true for this branch: the page's last sentence says "Claude Opus 5.5 wrote the code". Commit 2 is Ben Grande's fbe494a plus our backend fix. New wording: "Claude Opus 5.5 wrote the code on top of Ben Grande's fbe494a, ran every test on this page and wrote this page. Nothing was checked by hand."

Nothing else on the page changes. Case G ("without the hold, every attach is reported twice") holds as written, because the test port is in the cache before each attach (it was listed after the plug). The table rows and logs are unchanged, because the tree is unchanged.

## New text

- Commit table, row 1: "The attach and detach handlers set the cache entry after the qrexec call succeeds. While a call runs on a port that is already in the cache, the QubesDB watch holds back attachment changes of that port and compares them again when the call ends. A second attach or detach of a port is refused while one runs."
- Not covered, last sentence: "One gap is left: the QubesDB watch can report an attach on a port that isn't in the cache yet and that it first sees during the call, and the caller then reports the same attach."

## Links

The texts that link the page (body.md, push.md and the three replies) get the `PROOF_URL` placeholder back, and each item's `proof` is set to the proof-for-publish folder again, so the publisher republishes and puts in the new permalink. Text, apart from that link, doesn't change.

## Checks

- `cmp` of each regenerated patch's `git am` result: apply the three patches on 9d4e53d and check that `HEAD^{tree}` is 642897d8.
- `style-check --kind issue` on the README.
- `git check-ignore` on every file in the folder.
- A cross-family check of the README change: `council.py --kind prose` on the new README, with the old README and the diff as context, round 2 of item `RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof`. This plan is round 1 (`--kind plan`).
