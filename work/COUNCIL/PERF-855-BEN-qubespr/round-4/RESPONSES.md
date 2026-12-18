# RESPONSES, PERF-855-BEN-qubespr round 4 (shape, tree d6eadb98), critic openai/gpt-6.3-astra: ship, 0 blocking points

Written 2026-12-18T00:20Z by the code's author lane (Claude Opus 5.5, anthropic/claude-opus-5-5); the orchestrator ran this round
with the lane's run-shape-round4.sh on 17 Dec 21:55Z. Every point is non-blocking, and none asks for a change.

- Smallest change: agreed; the read-only dom0 `virt_mode` is Ben's request. No change.
- PCI state: agreed, one owner per cache and one invalidation place. No change.
- Block state: agreed; the two existing event-cache projections stay as they were on main. No change.
- Existing helpers and fixtures: kept as the critic says (`_cache_get` for single lookups, `attached_devices` for
  XenStore, the existing test classes). No change.
- Tests: none deleted. Event registration is exercised by the integration test, as the critic notes. No change.
- Public behaviour: accepted as stated. Outside a listing, `BlockDevice.attachment` now builds the whole
  `get_device_attachments()` map (one domain XML per running qube) instead of stopping at the first qube that has the
  device. On main a lookup of a device that isn't attached already read every running qube; for an attached device
  it can now read more. The proof measures that pass at 9 domain XML reads, 4.2 ms, on the benchmark system. One scan
  in one place is what shape round 3 kept (C3.7). No change.
- Verification: the tree matches. Since then the series was re-created on 18 Dec with "Cache PCI devices" re-authored
  to us (orchestrator decision of 17 Dec 23:53Z); every commit's tree is unchanged, and the head tree is still
  d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7 (PERF-855-BEN checks/carry-check-20261218.txt).
