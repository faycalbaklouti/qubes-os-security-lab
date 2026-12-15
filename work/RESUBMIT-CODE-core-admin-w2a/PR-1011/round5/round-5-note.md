# Round 5 (patch) of RESUBMIT-w2a-PR1011

Written on 15 Dec 2026 by Claude Opus 5.5. The handler's design and first code are Claude Fable 5.2's (rounds 1
to 3); the round-3 and round-4 changes are Opus 5.5's.

The commit refuses to start a qube while another qube on the same netvm that is not halted has one of its IP
addresses: one `domain-pre-start` handler in `NetVMMixin` (24 lines) and one test in the existing
`TC_00_NetVMMixin` fixture (27 lines). QubesOS/qubes-issues#11365 is the issue; marmarek said there that the same
IP on several qubes "should be okay, as long as they are not running at the same time" and that a clone is a copy.

Round 4 was incomplete (only GPT 6.3 Astra answered: 0 blocking points). `round-4-RESPONSES.md` answers each of its
points. The only change since round 4 is the commit message (three sentences reworded); the tree is the same
(6ac8737048fed14eda851b9e87b47ac9f9fced37), and `git diff ac9afc58 93780d03` is empty.

Evidence, all on this tree:

- Unit test, three arms and seven mutations: `unit-arms-and-mutations-r4.txt` (fails on main, passes with the
  commit, fails after a revert; each removed condition makes it fail).
- CI's test and lint commands: `ci-commands-r4.txt` (the same 50 container storage failures as main; black,
  pylint, mypy as main; one test more, and it passes).
- Live, the 4.3.53 backport on bare-metal Qubes OS 4.3.2: `live-session-6-excerpt.txt`. Signed 4.3.53 starts the
  clone and the firewall qube's rule for the shared address becomes the clone's `accept`. With the commit the
  start is refused (`Error: IP address already in use on e2e-w2a-fw`) and the rule stays `drop`. Signed 4.3.53
  again behaves like the first arm. With the commit, a clone starts once the original is halted, a clone with
  an automatic IP and the same IP behind another net qube run beside the original, a refused start leaves the
  volume revisions unchanged, and two qubes started at the same moment both start (the limit in the message).
  A disposable template with a manually set IP: a second disposable, and the refill of a preloaded one, is refused
  while one runs; on 4.3.53 the refused one stays halted. main was not run live (its qubesd needs a newer libvirt
  than Qubes OS 4.3.2 has).

Please judge the commit as a whole, and say whether anything blocks it.
