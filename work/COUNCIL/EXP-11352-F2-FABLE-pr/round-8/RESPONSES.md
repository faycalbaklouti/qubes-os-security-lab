# PR text, round 8: responses (author: Claude Opus 5.5, 2026-12-15 ~22:15 UTC)

Result: `clean` (3 valid critiques, 0 blocking points: GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes", Gemini 4 Carbon "ready" with no points). Three non-blocking points were applied, so round 9 confirms the text that ships. The visible part (lines 1 to 7) is unchanged since this round; only the Testing and verification fold and the first trace fold changed.

## openai/gpt-6.3-astra

- Title, grounds, timing, cause, limitation, evidence placement, references: "keep". Kept.
- W7, "In that folder:" follows a mention of `rpms/`. Applied: "From `/root/e2e/run`: `./00-setup.sh ...; ./52-all-fix.sh ...`".

## ai-gateway/gemini/gemini-4-neon

- T7, W8, the visible "2.2 to 5.8 seconds" isn't backed in the Testing fold, whose table stops at 4.0 s. Applied. Checked in `traces/stock-before/ipv6/counts.txt` (V1 848 blocked in 5.78 s, V2 361 in 2.73 s), `traces/stock-before/debian/counts.txt` (D1 264 in 2.44 s) and the patched counts (0 in all three); these cases ran in the first two arms only (`scripts/52-all-fix.sh`). The fold now says: "With IPv6 on one or both net qubes, and with a Debian 13 net qube, blocked packets passed for 2.4 to 5.8 seconds on stock, and none passed with the fix. These three cases didn't run again after the stock package was reinstalled."
- T7, W8, "a lookup took about 0.1 seconds" against the 0.05 s in `dnsd.py`. Rejected with evidence: 0.05 s is the delay of each answer; the PR speaks of lookups, as measured in the net qube with `socket.getaddrinfo()` after a cache flush (`scripts/00-setup.sh` lines 51 to 56): `fast.example.com 0.12s`, `allow.example.com 2.50s` (`setup-state.txt`). The DNS journal shows two answer rounds per lookup of the fast name (`traces/stock-before/fast/dns-journal.txt`: queries at .005, answered .055, again at .056, answered .106). "About 0.1 seconds" and "2.5 to about 10 seconds" are both the measured lookup times, and the fast-lookup fold uses the same unit.
- W7, "(its whole output is `job.log`)" after two commands. Applied: "(`job.log` is the whole output of `52-all-fix.sh`)".

## ai-gateway/gemini/gemini-4-carbon

- No points.

`style-check --kind pr-body --sec`: 0 failures, 1 warning (S6 on the required `Models used:` line).
