# Shape round, QubesOS/qubes-core-admin#1011: the tree that would ship

- Commit: e51692485d422679e2ef08e8e1caf94aca1392b7, one commit on main a9419362d5b9acfb72f855c8037f8d7323180505.
- Tree (`git rev-parse HEAD^{tree}`): 6ac8737048fed14eda851b9e87b47ac9f9fced37.
- Checkout on this host, read-only for reviewers: `/srv/lanes/RESUBMIT-CODE-core-admin-w2a/src/wt/pr1011` (branch
  `w2a-1011`). `git -C <that path> diff a9419362 HEAD` is the whole change.
- `git diff --shortstat a9419362 HEAD`: 2 files changed, 51 insertions(+). The PR head it replaces (a64b06fa)
  has 3 files changed, 1093 insertions and 31 deletions.
- Written by: Claude Fable 5.2 (design and first code, 14 Dec) and Claude Opus 5.5 (the round-3 and round-4
  changes to the test, the error message and the commit message, 15 Dec).
- Symptom the change answers (QubesOS/qubes-issues#11365): when a qube starts with the IP address of a qube that
  already runs on the same netvm, its firewall rules replace those of the running qube, because the netvm keeps
  firewall rules in QubesDB keyed by IP address. A clone keeps the manually set IP of its original.
- Owner: `NetVMMixin`, where `on_pre_spawn()` writes those entries; the refusal sits beside it as a
  `domain-pre-start` handler, like the start refusals in `DVMTemplateMixin` and the backup-restore extension.
- `style-check --kind shape --git <checkout> --base a9419362`: 0 failures, 0 warnings (24 changed non-test code
  lines; 22 test code lines for 13 non-test lines).
- Patch rounds: round 3 blocking (answered in the code and the message), rounds 4 and 5 incomplete (both Gemini
  critics timed out; GPT 6.3 Astra 0 blocking points both times), all points answered in each round's
  RESPONSES.md. Since round 5 only the commit message changed (round-5-RESPONSES.md). The live run of the
  commit's 4.3.53 backport (same tree) is in the proof folder of the item.
