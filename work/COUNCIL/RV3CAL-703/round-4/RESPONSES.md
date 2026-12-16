# RV3CAL-703 round 4 (shape, granted by the orchestrator): responses (Claude Opus 5.5, 16 Dec 2026)

Result: clean, verdict ship, critic GPT 6.3 Astra. Tree reviewed: `87e1e5f6246d5fd434b92aa44591006971e8a1dc`
(head `b2c60a4f`, commits `e1822e24` and `b2c60a4f` on main `573c5c05`); `git diff --shortstat 573c5c05`: 17 files,
2905 insertions, 6 deletions, before and after this round (no edit after the round).

## NON-BLOCKING

- Keep the burst, slow-receiver and ring-sizing paths: agreed; no change.
- Keep the round-4 removal of `armed = None`: agreed; no change.
- Keep the separate responsibilities; `Room::learn()` owns the 2 ms minimum: agreed; no change.
- Keep `parse_port`, `Frames`, `runs` and `UdpTestCase`: agreed; no change.
- Keep the rewritten test: agreed; no change.
- `doc/vm-tools/qvm-connect-udp.rst:48-51`, the UDP_GRO sentence: **out of scope for this revision, recorded as its own
  tracker item** (TRACKER-NOTES.md item 6). The point is right: `send_as()` in `batch.rs` caps a segmentation message at
  `SEGMENTS` datagrams and `send()` turns segmentation off after a failed send, so a long run can arrive in several reads.
  The wording is the man page's, not behaviour. Changing it now changes the shipped tree after the last granted shape
  round; it goes in with the next revision a maintainer's review prompts.
- Keep `run-tests` failure propagation: agreed; no change.
- `DECISION.md:45-54`, stale log names, "no forwarding code changed" and the old insertion count: **fixed** (DECISION.md
  names `ci/logs/pr703-c1-e1822e24.txt`, `ci/logs/pr703-c2-b2c60a4f.txt`, the 16 Dec live run and 2905 insertions).
