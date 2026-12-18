# Responses, plan round 3 (critic openai/gpt-6.3-astra), written by Claude Opus 5.5

Round 3 is the last plan round. Its blocking point was held for the orchestrator, which settled it on 18 Dec 2026 at 00:20 UTC: rejected as reachable only with a mock (qubes-code-quality C3.8 (d)). The reasoning and the code path are below, as the decision asks. The branch continues from tree 3d32d322 (fix 92df3379, tests 8425caef) with the accepted non-blocking points applied, then a patch round and a shape round on the final tree, where the point can still be raised with new evidence.

## BLOCKING

1. The extra pre-set lookup can still introduce a failure. **Rejected, C3.8 (d), settled by the orchestrator (ORCHESTRATOR-DECISIONS.md, 2026-12-18T00:20Z).** The orchestrator's reasoning: "The point needs libvirt to fail on exactly the one extra pre-set lookup and succeed on every call around it; when libvirt really fails, main fails as well, and only an injected mock failure produces the single-call case."

   The code path (net.py line numbers are the branch's, main's in brackets):
   - The two lookups. The pre-set probe is `self.netvm.is_running()` in `on_property_pre_set_netvm()` (net.py:655-660). The second is main's own `if oldvalue is not None and oldvalue.is_running():` in `on_property_set_netvm()` (net.py:690 [636]). For a halted client, main's pre-set makes no lookup, because `self.is_running()` short-circuits at net.py:675 [625].
   - Why both reach libvirt. `is_running()` reads `self.libvirt_domain` first (qubesvm.py:3077). A qube libvirt doesn't know returns None without being cached (`VIR_ERR_NO_DOMAIN`, qubesvm.py:1185-1193), so each call looks it up again. Any other libvirt error is re-raised after one reconnect attempt (`VirConnectWrapper` and `VirDomainWrapper`, app.py:63-150).
   - No gap between them. `qubes.property.__set__` fires `property-pre-set:netvm`, stores the value and fires `property-set:netvm` with no await in between (qubes/__init__.py:230-283). `fire_event()` runs only synchronous handlers (qubes/events.py:245-275), and the default_netvm loops in app.py:2038-2072 are synchronous too. No other qubesd code runs between the two lookups, so only the libvirt daemon itself can change state in that window.
   - What a real failure does. A connection that can't be reopened fails every call. It also fails main's own lookup, because the branch's second lookup is that same line, so main stops at that line after the new value is stored, exactly like the branch. The critic's sequence needs the first call to succeed and the second to fail while main's single call succeeds. With libvirt state over time, main's single call is the branch's second call, so the two can't differ there. The one real difference needs libvirt to fail on the probe and work again by the set handler, within one synchronous property set. Then the branch refuses the change before the value is stored (the pre-set exception reaches the caller), and main completes. It never stops after the value is stored. Only a mock that fails by call count, not by libvirt state, produces the critic's sequence.

   The two alternatives stay recorded: a probe inside `try`/`except` doesn't remove the difference (the failing call in the critic's sequence is main's line), and option (2), which drops the probe, would need new plan rounds.

## NON-BLOCKING (accepted, applied on the resumed branch)

1. Keep the two named exceptions and the qube logger in `block_in_netvm()`; leave `OSError`, `reload_connected_ips()` and detach failures out. **Accepted** (already so).
2. Docstring overstates recovery. **Accepted**: "QubesDB and libvirt errors are only logged, so that a failed firewall update doesn't interrupt the shutdown or the netvm change. The netvm may be stopping too."
3. Test comment "both qubes connected to netvm2". **Accepted**: "both qubes attempt to attach, and netvm1 blocks the second address".
4. F1 establishes continuation for halted clients. **Accepted**: F1 must fail on the previous package and complete on the new one, as planned. N1 and N2 cover attachment and resume. A hold applies if either F1 run is inconclusive.
5. "All of them are checked with `rpm -V`". **Accepted**: "Compare the restored default, qube list and service states with their saved values. Verify the stock package with `rpm -V`."
6. Firewall evidence. **Accepted**: the proof will tell a successful drop-policy write apart from enforcement, and keep the limitation that a failed write can leave earlier rules active.
7. PR structure. **Accepted**: lead with the firewall behaviour, link the #1044 comment as related work without claiming a fix for the detach failure, and regenerate the body from the final diff.
