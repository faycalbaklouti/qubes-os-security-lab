# L1-1006-pr-body: done (JQ8-1006, 2026-12-12)

Edited https://github.com/QubesOS/qubes-core-admin/pull/1006 body once in place (PATCH; no comment, no push, head
still 8b194aea). Live body re-read right before the edit and matched the copy judged (last edit 2026-12-11 03:05).
ben-grande's review (10 Dec: split commits, readable text; inline "When does this happen?") quoted no body text.

What changed and why:
- Verification now leads with the RPM end-to-end table (main vs PR per 240 s: rebalances 1902/1803 vs 85/22,
  target writes 21119/20243 vs 581/168, tracebacks 0) and states KSM off; the older perf-review run is one sentence.
- New "Trade-offs" section keeps the shutdown 5 s wait and adds L1-1006's raised-maxmem explanation (never postponed,
  waits for the next meminfo update, qmemman doesn't watch hotplug-max on main either; main ~16 updates/s) and a
  3-row latency table, including the 2.28-2.49 s first record and the lock-held outliers, linking 88443f9.
- Commit 1/2 bullets: "balancing at once" -> "applying a raised maximum memory in the next balance"; commit 2 split
  into shorter sentences; "not postponed" wording instead of "immediate" for raised-max balances.
- Traces: instead of the planned 12 blocks, 4 folds: balance-count run log (4 windows, verbatim), raised-maxmem
  per-raise timing (both analysis.txt + key journal lines), setup/build/restore (versions, RPM sha256s, rpm -V
  clean), and the existing "Additional test scenarios" fold. Old head 221dc04d run and the two 5 KB run.log files
  are only linked (traces dir at 8cedad9, raw dir at 88443f9).
- Not done: add_traces.py run with add-traces-1006.json (superseded by the hand-picked folds above).
Body 16,914 chars; rendered check: 2 tables, 4/4 details, code fences balanced; ends with "Written with AI assistance."
Logged with log_action.sh. Commit 8b194aea message ("still run immediately") left as is per the item notes.
