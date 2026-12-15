# Opt-in qubes.Log receiver splits lines, answers OK on a full disk, and loses a second sender's lines under a flood (R4.4)

The new qube log service is refused by the shipped R4.4 policy, so this matters only to someone who enables it for several qubes logging into one log qube. Then concurrent senders can split each other's lines in the file back end, and a full disk drops lines while the senders get `OK`. In the journal back end, one sender's flood can make every line of another sender disappear.

What this run saw, with a test policy allowing two senders:

- Each 3,950-byte line went to the log file in 31 separate `write()` calls of up to 128 bytes. 1 of 300 short records from the second sender landed inside a long line from the first.
- With 0 bytes free, both senders got `OK` for every line while the file stayed empty, and nothing reached the journal instead.
- While one sender wrote 200,000 lines, the journal kept 35,000 of them and none of the second sender's 150 lines, which all got `OK`. All `qubes.Log` calls ran in one session scope.
- A relative `file://relative.log` path wrote into `/home/user`.
- A priority-0 line was stored at emergency level, but a graphical terminal in the log qube showed no broadcast.

Cause: the file stream is unbuffered and written with `fprintf()`, whose result is not checked, and the reply is always `OK`.

Not filed upstream: an opt-in service that isn't wired up yet, with no user report (user decision of 14 Dec). Logs: LOGS_URL (logs 70 to 72).

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
