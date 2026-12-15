# finding-01: hub clone of a lead keeps the lead's network outside A8 and escapes the anonymity gate

- Target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`)
- Component: `dom0/qmcp/services.py` (`svc_clone`, `_clone_slot`)
- Evidence tier: live bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, Xen 4.19.6, KSM off) + 3-arm offline harness

## What breaks

`qubes-mcp` enforces two operator-owned network boundaries on project leads:

1. Policy rule A8 denies the hub (`mcp-control`) from writing or reloading a lead's firewall (`admin.vm.firewall.Set/Reload * mcp-control @tag:qmcp-lead deny`), so a lead sitting on an enrolled gateway stays locked to its operator-approved model endpoint even if the hub and all project workers have no network (`netvm=None`).
2. For a visible anonymous project (`anonymous=True, hub_sees=True`) in normal mode, the lead wears `qmcp-anon` (blocking `qubes.OpenURL` and `qubes.OpenInVM` in A0) and is monitored and killed by `qmcp gate` if its anonymising router breaks.

`qmcp.CloneAIManagedQube` lets the hub clone any visible lead because leads carry `ai-managed` without `qmcp-guarded`. `_clone_slot()` puts a lead's clone in no slot (`None`), and `birth.stamp()` strips `qmcp-lead`, `qmcp-lead-pNN`, and `qmcp-anon`, leaving only `ai-managed` and `qmcp-owner_<hub>`. However, `svc_clone()` calls `_birth_netvm(..., authoritative=True)`, which copies the lead's `netvm` verbatim onto the clone.

As a result:

- An offline hub (with offline project workers) clones a normal lead, receives a non-lead managed qube on the lead's enrolled gateway, and immediately calls `admin.vm.firewall.Set` with `action=accept` (allowed by E2), bypassing A8 and gaining unrestricted outbound access through the lead's gateway.
- For a visible anonymous project in normal mode, cloning the lead produces an un-slotted copy of the lead's disk sitting on the anonymising router without `qmcp-anon`. When the router breaks, `qmcp gate` blocks and stops the project's lead while leaving the hub's clone running and untouched, and A0 no longer blocks `OpenURL`/`OpenInVM` from the clone.

## Threat model

- Attacker: a compromised or prompt-injected hub (`mcp-control`), which `qubes-mcp`'s own trust model treats as untrusted against operator-owned firewalls (A8), birth-egress restrictions, and the anonymity gate.
- Configuration: opt-in community software (`qubes-mcp` 1.2.0), any default normal-mode install with a visible project whose lead has a network not otherwise granted to the hub, or any visible anonymous project.
- Boundary crossed: `qubes-mcp`'s operator-owned lead firewall (A8), hub birth-egress isolation, and the anonymity gate. No Qubes OS dom0 boundary is crossed.

## Fix

Patch: `patch/0001-services-keep-hub-clones-of-leads-offline-and-refuse.patch` (based on `9bf3b7d`).

- When the hub clones a non-anonymous lead, force `netvm = None` (matching `qmcp project lead --keep-old`, which clears an old lead's network when it loses its lead role and firewall lock). Re-check lead/anonymity status under the create and source locks so a concurrent role change cannot bypass the check.
- When the hub attempts to clone an anonymous project's lead in normal mode (checked via `qmcp-anon` and project records, failing closed if records are unreadable), refuse the clone (`an anonymous project's lead cannot be cloned`), preventing copies from leaving the anonymity gate and avoiding stray `qmcp-anon` warnings in `qmcp check`.

## Three-arm proof (live bare-metal Qubes OS 4.3.2, KSM off)

Full raw logs: `live-proof/04-arm1-before.txt`, `live-proof/05-arm2-after-and-regression.txt`, `live-proof/06-arm3-reverted.txt`, plus 3-arm harness outputs in `poc/harness-{before,after,reverted}.txt`.

| Arm | Normal lead clone (`netvm` + `firewall.Set`) | Visible anonymous lead clone + `qmcp gate` |
|---|---|---|
| Before (`9bf3b7d`) | Control `firewall.Set` on lead `rc=126`; clone born on `gw-api` (`qmcp-lead` stripped), `firewall.Set action=accept` `rc=0` | Clone born on `gw-tor` without `qmcp-anon`; `qmcp gate` blocks/stops lead while clone stays untouched |
| After (patched) | Clone succeeds with `netvm=''` (offline); `qmcp check: GREEN` | Refused (`rc=1`, `an anonymous project's lead cannot be cloned`) |
| Reverted (`9bf3b7d`) | Clone born on `gw-api` again, `firewall.Set action=accept` `rc=0` | Clone born on `gw-tor` without `qmcp-anon`, untouched by `qmcp gate` |

Normal-use regression checks after patch: `qmcp check: GREEN`, `qubes_list`, `qubes_spawn` (worker and 1.2.0 project proxy), `qubes_run`, `admin.vm.firewall.Set` on managed worker, and the offline upstream suite (`test_projects.py`, `test_anon.py`, `test_dom0.py`) all pass.
