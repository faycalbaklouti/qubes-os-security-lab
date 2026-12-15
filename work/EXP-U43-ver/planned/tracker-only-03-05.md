# Tracker-Only Non-Security Findings from `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7d`)

Both findings below were independently reproduced live across 3 arms on bare-metal Qubes OS 4.3.2 (`ksm_run=0`), and both are non-security (`[bug:low]`). Per the 14 Dec 2026 standing decision stopping non-security upstream submissions, no `JUDGE-QUEUE` item was created for either.

1. **`finding-03` (`[bug:low]` — Whonix `80-whonix.policy` 5-service fallthrough):**
   - An offline AI-managed qube carrying `anon-vm` and `sdwdate-gui-client` can invoke `sdwdate-gui.Connect`, `sdwdate-gui.ConnectCheck`, `sdwdate.Connect`, `sdwdate.ConnectCheck`, and `whonix.NewStatus` against out-of-scope Whonix gateways (`sys-whonix`) with no dialog (enrolled Whonix gateways are already blocked by A7 via `qmcp-guarded`).
   - Verified against `sdwdate-gui` source (`MAX_CLIENTS=64`, `HANDSHAKE_TIMEOUT_MS=30000`, `sanitize_for_richtext`) and real Qubes 4.3.2 `sys-whonix` (`whonix-gateway-18`, where `/etc/qubes-rpc/whonix.NewStatus` is already removed and `sdwdate.*` are legacy no-ops): impact is bounded to gateway liveness probing and `sdwdate-gui-server` client-slot DoS with no confidentiality or integrity break.
   - Reference patch: `proof-for-publish/alex-schose__qubes-mcp__exp-u43-ver/patches/03-whonix-policy.patch`.

2. **`finding-05` (`[bug:low]` — `fleet.outside_dependants()` omits `projects.HUBBLIND`):**
   - At `dom0/qmcp/fleet.py:2484`, `outside_dependants()` checks `core.UMBRELLA not in tags or core.GUARDED in tags` and omits `projects.HUBBLIND`, allowing a hub `qube-manage` proposal on a guarded template used only by a hidden anonymous project to skip refusal in `proposal show` and succeed in `proposal accept`.
   - Requires the operator's explicit `qmcp proposal accept` with second tick (which already warns that the template leaves the guarded state and reports dependant count via `_built_on`, plus `_would_stop` warns if the hidden project is currently GREEN), and the anonymity gate stops the hidden project immediately afterward.
   - Reference patch: `proof-for-publish/alex-schose__qubes-mcp__exp-u43-ver/patches/05-fleet-hidden-dependants.patch`.
