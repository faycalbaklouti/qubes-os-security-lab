# finding-03: AI qubes on Whonix templates reach out-of-scope Whonix gateways with no dialog

- Target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`) on Qubes OS 4.3.2
- Component: `policy/30-mcp-control.policy` interacting with Qubes OS 4.3.2's shipped `/etc/qubes/policy.d/80-whonix.policy`
- Evidence tier: live bare-metal Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1`, `qubes-core-dom0-4.3.53-1`, Xen 4.19.6, KSM off) + 3-arm policy-parser harness

## What breaks

`qubes-mcp` explicitly supports Whonix workstation templates in AI space (`birth.py` preserves `anon-vm`, and `CLAUDE.md` notes Whonix's Qubes addon adds `sdwdate-gui-client`), while `gateways.py` prohibits enrolling `sys-whonix` itself so `sys-whonix` stays outside AI space (without `qmcp-guarded`).

Qubes OS 4.3.2 ships `/etc/qubes/policy.d/80-whonix.policy` (absent from `qubes-mcp/tests/data/upstream-policy-4.3/`), which allows five services without a dialog:

- `sdwdate-gui.Connect`, `sdwdate-gui.ConnectCheck`, `sdwdate.Connect`, `sdwdate.ConnectCheck`: `@tag:sdwdate-gui-client` -> `@tag:sdwdate-gui-server` (`allow autostart=no notify=no`)
- `whonix.NewStatus`: `@tag:anon-vm` -> `@tag:anon-gateway` (`allow autostart=no`)

Because `policy/30-mcp-control.policy` has no catch-all deny for `@tag:ai-managed -> @anyvm` and no rules for these five services, any AI-managed Whonix AppVM — including an offline worker (`netvm=None`) or a worker in a hidden anonymous project — opens unprompted qrexec connections directly into out-of-scope `sys-whonix` (or any other Whonix gateway on the host).

## Threat model

- Attacker: code running in any compromised AI-managed qube built on a Whonix workstation template.
- Configuration: opt-in `qubes-mcp` 1.2.0 on default Qubes OS 4.3.2 when using a Whonix workstation template in AI space.
- Boundary crossed: AI space -> out-of-scope Whonix gateway (`sys-whonix`) with no operator dialog, contradicting `qubes-mcp`'s documented isolation of qubes outside AI space.
- Impact: exposes `sdwdate-gui-server`'s IPC socket in the operator's Whonix gateway (sanitizes text, up to 64 client connections — reachable for client-slot exhaustion or gateway liveness probing), even from an offline AI qube. `autostart=no` prevents waking a halted gateway. Framed honestly as low-priority hardening (`[bug:low]`).

## Fix

Patch: `patch/0001-policy-deny-Whonix-sdwdate-and-NewStatus-calls-from-.patch` (based on `9bf3b7d`).

Add section D6 to `policy/30-mcp-control.policy` denying all five services from `@tag:ai-managed` to `@anyvm` with `notify=no` (avoiding per-second Denied popups from `sdwdate-gui`'s retry loop), plus matching matrix assertions in `tests/test_policy.py`.

## Three-arm proof (live bare-metal Qubes OS 4.3.2, KSM off)

An offline AI-managed qube (`ai-hub-whonix`, `netvm=None`, tags `ai-managed`, `anon-vm`, `sdwdate-gui-client`) called `qrexec-client-vm <whonix-gw> sdwdate-gui.ConnectCheck` against a running out-of-scope qube carrying `anon-gateway` and `sdwdate-gui-server` with a test handler printing `y`. Full raw logs: `live-proof/02-live-policy-matrix.txt`, `live-proof/04-arm1-before.txt`, `live-proof/05-arm2-after-and-regression.txt`, `live-proof/06-arm3-reverted.txt`, and `poc/harness-{before,after,reverted}.txt`.

| Arm | Live `sdwdate-gui.ConnectCheck` from offline AI qube | Policy matrix Whonix allows |
|---|---|---|
| Before (`9bf3b7d`) | `rc=0`, `out='y'` (unprompted allow into out-of-scope VM) | 5 allows (live matrix) / 10 allows (synthetic matrix) |
| After (patched) | `rc=126`, `out=''` (denied by D6, `notify=no`) | 0 allows; non-AI Whonix control stays allowed |
| Reverted (`9bf3b7d`) | `rc=0`, `out='y'` again | 5 allows restored |
