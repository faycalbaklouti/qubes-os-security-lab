# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/Kicksecure/privleap/issues/11
Title: PrivleapCommon.parse_config_file does not reset current_stream_stdin between [action:] sections [bug:low]
State: OPEN
Linked items: [{"source":{"url":"https://github.com/Kicksecure/privleap/pull/12","state":"CLOSED"}}]

## Current body (verbatim)

In `PrivleapCommon.parse_config_file` (`f78dcfdd`), `current_stream_stdin` is not reset when starting a new `[action:...]` section (and duplicate `StreamStdin` keys are accepted). If one config file defines multiple actions and an earlier action sets `StreamStdin=true`, that setting bleeds into subsequent actions in the same file.

Tested hardening patch (verified with targeted unit test; full `autopkgtest` hit pre-existing unrelated timeouts/failures on both baseline and patched):
- [37-kicksecure-privleap-reset-stream-stdin.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/37-kicksecure-privleap-reset-stream-stdin.diff)

Written with AI assistance.


## Comments

### Comment by ArrayBolt3 at 2026-12-13T15:57:16Z

> In PrivleapCommon.parse_config_file (f78dcfdd), current_stream_stdin is not reset when starting a new [action:...] section

This bug was fixed in commit `64790b14684257eaf8da7b10a2c1d0dca2bc726d` a week ago in my [`arraybolt3/trixie`](https://github.com/ArrayBolt3/privleap/tree/arraybolt3/trixie) branch, but hasn't been merged into master yet.

> (and duplicate StreamStdin keys are accepted)

This is still a bug, will fix. Thank you for the report!
