boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636
2026-12-27T03:36:12Z
tree=e2bbbb8d755e1e774c732506660bb00812357267
c32c787f4caf572f1facaecb610665b0df4609b8 aecaedc88b299d2877d7e82c7059e79f441a8043 q-dev: list attachments from the cache again
d189a2844f2111bee5ccc082fc0d6a5a883d72af e2bbbb8d755e1e774c732506660bb00812357267 q-dev: add tests for attachments listed from the cache
C5.5 private rebase only: SHIP
reviewer=ai-gateway/gemini/gemini-4-carbon
messages=ai-gateway-anthropic/claude-sonnet-5-6 (initial), ai-gateway-anthropic/claude-sonnet-5-5 (final), trimmed for the deferred-event exception
scope=unsigned local two-commit replay only; not submission or live use
1. Minimal: restore cached backend ports, update after qrexec success, defer mid-call changes for already cached ports.
2. USBDeviceExtension owns devices_cache and ports_in_progress. Both handlers share _hold_port/_release_port; replay goes through on_qdb_change and the guarded list. No duplicate logic.
3. Reuses Port, USBDevice, utils.device_list_change, allow_usb_service, error classes and TC_30 fixtures with mock.patch and AsyncMock.
4. Nothing to remove. All seven original PR cases, three upstream readiness tests and the test_075 decorator change are preserved.
5. No changes outside the two original files. No blocker for the local rebase. A newly appearing, uncached port is not held.
