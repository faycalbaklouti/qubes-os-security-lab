Title: policy: AI qubes on Whonix templates reach out-of-scope Whonix gateways with no dialog [bug:low]

An AI-managed AppVM spawned from a Whonix workstation template carries `anon-vm` and `sdwdate-gui-client`, and Qubes OS 4.3.2's shipped `/etc/qubes/policy.d/80-whonix.policy` allows five services from those tags to `@tag:sdwdate-gui-server` and `@tag:anon-gateway` (`sys-whonix`) with no dialog: `sdwdate-gui.Connect`, `sdwdate-gui.ConnectCheck`, `sdwdate.Connect`, `sdwdate.ConnectCheck`, and `whonix.NewStatus`. Because `policy/30-mcp-control.policy` has no rules for these services and `sys-whonix` stays outside AI space (not `qmcp-guarded`), any AI Whonix qube — including an offline worker (`netvm=None`) or a hidden anonymous project's worker — can open qrexec connections directly into `sys-whonix`.

The practical impact is low (`sdwdate-gui-server` sanitizes client text and `autostart=no` prevents waking a halted gateway, though a compromised AI qube can probe gateway liveness and connect up to `MAX_CLIENTS=64` slots on `sdwdate-gui-server`). It isn't listed among `CLAUDE.md`'s residual risks and wasn't caught by `tests/test_policy.py` because `tests/data/upstream-policy-4.3/` does not include `80-whonix.policy`.

Reproduced live on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1`, Xen 4.19.6, KSM off) with `qubes-mcp` 1.2.0 (`9bf3b7d`):

```
# From offline ai-hub-whonix (netvm=None, tags ai-managed, anon-vm, sdwdate-gui-client)
# to a running out-of-scope gateway tagged anon-gateway, sdwdate-gui-server:
qrexec-client-vm <whonix-gw> sdwdate-gui.ConnectCheck
# Before (9bf3b7d): rc=0, stdout='y' (no dialog)
# After D6 denies:  rc=126, stdout=''
# Reverted:         rc=0, stdout='y'
```

Fix direction: add five `deny notify=no` rules from `@tag:ai-managed` to `@anyvm` in section D of `policy/30-mcp-control.policy` (`notify=no` because `sdwdate-gui`'s proxy retries every second), or document the channel as an accepted residual risk if you want AI Whonix qubes to keep using `sdwdate-gui`. I have a small patch with `tests/test_policy.py` coverage ready if you prefer to deny them.

Written with AI assistance.
