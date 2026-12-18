Target: Kicksecure/privleap#11, an issue we (faycalbaklouti) opened: "PrivleapCommon.parse_config_file does not reset current_stream_stdin between [action:] sections [bug:low]". It reports two things: StreamStdin leaking into the next [action:] section, and duplicate StreamStdin keys being accepted.

Thread: the maintainer ArrayBolt3 said the reset bug was fixed in 64790b14 on his arraybolt3/trixie branch, not yet merged into master. Another account verified both parts fixed and asked him to close the issue. ArrayBolt3 answered today that he lacks close rights and would need adrelanos. We opened the issue, so we can close it ourselves.

Verified facts (GitHub API, 18 Dec 2026):
- ArrayBolt3/privleap branch arraybolt3/trixie, commit 64790b14 resets current_stream_stdin for each [action:] section.
- Same branch, commit b147e2b7 rejects a second StreamStdin key in one action ("Multiple 'StreamStdin' keys in action").
- Kicksecure/privleap master is still at f78dcfdd, so neither commit is on master yet.

What the comment must say, in one or two short sentences: we are closing the issue since we opened it (so nobody else has to); both parts are fixed by 64790b14 and b147e2b7 on arraybolt3/trixie, which are not on master yet.
Must not: ping anyone (no @mentions), restate the thread, thank effusively, or add headings or lists.
Last line exactly: Written with AI assistance (comment written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
