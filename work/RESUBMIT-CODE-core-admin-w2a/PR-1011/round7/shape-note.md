# Shape round, QubesOS/qubes-core-admin#1011: the tree that would ship

- Commit: 1f6843f5458b47e92507bd8658e406ee0364c9f3, one commit on main a9419362d5b9acfb72f855c8037f8d7323180505.
- Tree (`git rev-parse HEAD^{tree}`): 1639582a813d90a49a97c4634d232844aa784698.
- Checkout on this host, read-only for reviewers: `/srv/lanes/RESUBMIT-CODE-core-admin-w2a/src/wt/pr1011` (branch
  `w2a-1011`). `git -C <that path> diff a9419362 HEAD` is the whole change.
- `git diff --shortstat a9419362 HEAD`: 2 files changed, 45 insertions(+). The PR head it replaces (a64b06fa)
  has 3 files changed, 1093 insertions and 31 deletions.
- Written by: Claude Fable 5.2 (design and first code, 14 Dec) and Claude Opus 5.5 (the round-3 to round-6
  changes to the test, the error message and the commit message, and the two removals of round 6, 15 Dec).
- Symptom the change answers (QubesOS/qubes-issues#11365): when a qube starts with the IP address of a qube that
  already runs on the same netvm, its firewall rules replace those of the running qube, because the netvm keeps
  firewall rules in QubesDB keyed by IP address. A clone keeps the manually set IP of its original.
- Owner: `NetVMMixin`, where `on_pre_spawn()` writes those entries; the refusal sits beside it as a
  `domain-pre-start` handler, like the start refusals in `DVMTemplateMixin` and the backup-restore extension.
- Duplication count (C3.7): a pass over `self.netvm.connected_vms` with an address comparison, 0 places on base,
  1 on head. `reload_connected_ips()` walks the same list to write QubesDB entries and is left alone.
- `style-check --kind shape --git <checkout> --base a9419362`: 0 failures, 0 warnings (22 changed non-test code
  lines; 19 test code lines for 13 non-test lines). `style-check --kind commit-msg`: 0 failures, 0 warnings.
- Rounds: patch round 3 blocking (answered in the code and the message), patch rounds 4 and 5 incomplete (both
  Gemini critics timed out; GPT 6.3 Astra 0 blocking points both times), shape round 6 blocking with two removals
  (round-6-RESPONSES.md): the test reuses the fixture's `self.nonetvm`, and a wrong two-line comment in the
  handler is gone. Since round 6 nothing else changed.
- Live run: the 4.3.53 backport of e5169248 (the tree of round 6) ran on bare metal. Its handler is the same code:
  Python's `ast.dump` of `qubes/vm/mix/net.py` is equal for e5169248 and 1f6843f5, and for their two backports.
