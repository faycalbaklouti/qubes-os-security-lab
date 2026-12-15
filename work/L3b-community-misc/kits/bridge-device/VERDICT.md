# QubesOS-contrib/qubes-core-admin-addon-bridge-device and qubes-core-agent-linux-addon-bridge-device

Recommendation: DO_NOT_SEND (both). Reason: duplicate of maintainer work in progress (admin addon); cosmetic-only and already withdrawn (agent addon).

## qubes-core-admin-addon-bridge-device
- Upstream `master` `81eac87b53eb1d0750ae8fad3bf82a70a05f3a47` (2020-11-02). Unchanged since the audit.
- Findings (advisory 57 row 4): `on_domain_pre_start` timeout path does `continue` without sleeping, so qubesd spins at 100% CPU; `@asyncio.coroutine` stops the extension loading on Python 3.11+; no R4.3 `device_protocol` support.
- Maintainer already fixing all three: open PR #3 "Update build system and RPC policies" (fepitre, branch `devel20260416`, head `a8a630a738`, updated 2026-06-26) replaces the loop with `break` + `await asyncio.sleep(1.0)`, ports to `async def`, and moves to `qubes.device_protocol` (`BridgeDevice(qubes.device_protocol.DeviceInfo)`). Open PR #2 (2024) and `QubesOS/qubes-issues#7621` ("port RPC to new format") cover the rest. Sending our patch would duplicate this, which is one of the rejection reasons we were warned about.
- Remaining delta of our patch (paired `ip`/`netmask` validation, reading `<mac address=...>` in `generate_unused_mac`): not checked against PR #3 in detail and no demonstrated impact. If wanted, a short review comment on PR #3 is the right channel, not a new PR.

## qubes-core-agent-linux-addon-bridge-device
- Upstream `master` `c7312f2778d6207f449c912b044eb1718d28ea73` (2022-02-16). The candidate patch was withdrawn as cosmetic in the audit (`e3-contrib-mirage-coverage.md`). The maintainer also has open PR #3 "Rewrite publish-bridge and add systemd boot service" (2026-04-17). Nothing to send.
