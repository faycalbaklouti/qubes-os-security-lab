# Facts: withdrawing Kicksecure/tor-control-panel#7 and closing Kicksecure/tor-control-panel#6 (both ours)

Audience: Patrick Schleizer (adrelanos), Kicksecure maintainer. Nobody commented on or reviewed #7 or #6, so neither text answers anyone.
Kicksecure/tor-control-panel takes its development from org-ai-assisted/tor-control-panel: Kicksecure master merges org-ai-assisted/master (for example "Merge remote-tracking branch 'refs/remotes/org-ai-assisted/master'").

## What org-ai-assisted/tor-control-panel#18 covers
- Title "Harden torrc write path with structured IPC", opened 2026-11-28 by assisted-by-ai, open (read 2026-12-16T05:51Z, head 9852b1e).
- It fixes all three bugs of our #6 and #7:
  1. `unicode-show` is called with `--`, so it fails on every call: #18 drops the `--`.
  2. A failed check doesn't stop `tcp-write-torrc` from installing the file: in #18 the install returns 1 before the file is moved into place when the generator rejects the input or `unicode-show` fails.
  3. Any `ClientTransportPlugin` command is accepted: in #18 root builds the torrc from structured input and takes the plugin path from the transport table; the parser also rejects an unexpected plugin command.
- It came first: #18 was opened 2026-11-28, our #7 on 2026-12-12 (#6 the same day).

## What ours adds
- Nothing that #18 lacks. #7 is a smaller patch (2 files, +13/-1) to the old write path, which #18 replaces, so it would conflict with #18.

## Texts
- Comment on #7 (we close the PR unmerged right after): one or two sentences. We withdraw #7 in favour of org-ai-assisted/tor-control-panel#18, which fixes the same three problems and was opened first. At most one plain sentence on how #18 does it (root builds the torrc from structured input). No criticism of #18, no design comparison beyond that sentence.
- Comment on #6 (we close the issue right after): one sentence that closes it and points to org-ai-assisted/tor-control-panel#18.
- Write references as `org-ai-assisted/tor-control-panel#18` (GitHub links that form across repositories).
- First person singular for our action ("I'm closing"); no "we", no thanks, apologies, offers or "let me know".

## Leave out (X)
- Rate-limit or lane details, model names inside the prose, the proof folder, test runs, priority tags, our CI analysis, the history of how we found #18.

## Disclosure, last line of each comment, exactly as given by the lane after the round (do not write it)
