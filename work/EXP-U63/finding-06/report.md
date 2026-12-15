# EXP-U63 finding 06: the opt-in `qubes.Log` receiver splits lines, answers OK on a full disk, and loses one sender's lines under another sender's flood (independent live re-run of EXP-U36-06)

Verdict: **partly confirmed, partly narrowed**. Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0), with the opt-in service enabled by a test policy, plus `strace` in the receiving qube. Kind: reliability bug in an opt-in, not yet wired service (`bug`, EXP-U36: bug:mid; EXP-U36-ver downgraded it). Tracker note only.

## Setup

`logvm` (Fedora 44, `qubes-core-agent` from the template, `/usr/lib/qubes/vm-log`) receives `qubes.Log` from `work` and `sndr2`. The default policy has no `qubes.Log` rule, and a call from `work` was refused ("Request refused", policy evaluation: deny, no matching rule). The test policy `30-u63-qubes-log.policy` allowed both senders, and `vm-config.log-backend` selected the back end.

## Results (scripts `70-f06-a.py`, `71-f06-b.py`, `72-f06-c.py`)

| Claim of EXP-U36 | This run | Verdict |
|---|---|---|
| `file://` back end splits lines from concurrent senders | `strace` of one 3,950-byte line: 31 `write()` calls to the log file (30 of 128 bytes, one of 120), because the stream is unbuffered (`setbuf(f, NULL)`, `vm-log.c:132`) and glibc writes it in 128-byte pieces. With 3,000 long lines from `work` and 300 short lines from `sndr2` at the same time: 3,300 lines, 1 line starting with neither prefix, and 1 `sndr2` record inside a `work` line (`...AAAsndr2 <6> S2-SEQ-0271-END`) | confirmed; rate 1 in 300 here (EXP-U36: 40 in 150; EXP-U36-ver: 1 in 6,400) |
| OK on a full disk, nothing written | `/home` at 0 bytes free: `work` got `OK` 3 times for 2 lines, `sndr2` 2 times for 1 line, all rc 0; the log file stayed 0 bytes; no journal fallback line | confirmed |
| syslog back end: one sender's flood suppresses another sender's lines | `work` sent 200,000 lines and got 200,001 `OK`; `sndr2` sent 150 lines spaced 0.05 s apart during the flood and got 151 `OK`; the journal kept 35,000 `work` lines and **0** `sndr2` lines | confirmed, stronger than EXP-U36 (39 of 150 lost) |
| `<0>` lines are broadcast to `logvm` terminals | the line was stored at emergency priority (`journalctl -p emerg` shows it), but a GUI terminal open in `logvm` showed no broadcast (screenshot `f06-priority0-terminal.png`); `who` listed only the X session | narrowed: not shown for GUI terminals; a console login was not tested |
| `file://` accepts a relative path | `file://relative.log` wrote `/home/user/relative.log` ("work <6> relative path test line"); the service's working directory is `/home/user` | confirmed |

Why the second sender lost every line: the journal entries of `qubes.Log(work)` carry `_SYSTEMD_UNIT=session-3.scope` (`user-1000.slice`), so every `qubes.Log` call in `logvm` runs in one unit and shares its journald rate limit. That is probably the drop point. journald logged no "Suppressed" line that this run could find, so it was not verified whether the loss is the rate limit or the syslog socket.

## Differences from EXP-U36 and EXP-U36-ver

The splitting and the false `OK` on a full disk match both earlier lanes. The journal loss came back stronger than in EXP-U36, while EXP-U36-ver had not seen it; the difference is probably the load (200,000 lines in 13 s here). The terminal broadcast is not shown for the terminal users normally open. All of it needs the opt-in policy; the shipped R4.4 policy refuses `qubes.Log`.
