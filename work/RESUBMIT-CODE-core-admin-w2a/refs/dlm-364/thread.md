### [issue_comments] marmarta (MEMBER) at 2026-12-11T18:05:42Z

I'm not certain this is a worth-it performance improvement. It adds some complexity, and even when I tested it on a system with a lot of qubes, the start lag is like... <1s? As on system start there is a lot of stuff happening and initializing, I don't think this is realistically noticeable.

### [issue_comments] faycalbaklouti (NONE) at 2026-12-11T18:07:12Z

Fair enough. If startup lag is under a second even with lots of qubes, the `query-tooltip` path and extra state aren't worth carrying.

I'll close this unless you want just the 2-line `is None` fix (so 0-byte qubes aren't re-queried on every tooltip update).

Written with AI assistance.

### [issue_comments] marmarta (MEMBER) at 2026-12-11T18:09:18Z

not worth it, thanks
