Title: services: hub clone of a lead keeps the lead's network outside A8 and escapes the anonymity gate [sec:mid]

When the hub clones a project's lead with `qmcp.CloneAIManagedQube`, the clone lands in no slot without `qmcp-lead` or `qmcp-anon`, yet keeps the lead's `netvm`. Because `qmcp-lead` is stripped, policy rule A8 no longer blocks `admin.vm.firewall.Set`, so a compromised hub gets unrestricted egress on the lead's enrolled gateway even when the hub and all workers are offline. For a visible anonymous project in normal mode, the clone also loses `qmcp-anon` and sits on the anonymising router outside the anonymity gate.

Security grounds: the attacker is a compromised or prompt-injected hub (`mcp-control`) operating against `qubes-mcp`'s own operator-owned lead firewall (A8), hub birth-egress restriction, and anonymity gate. Any normal-mode install with a visible project whose lead sits on an enrolled gateway the hub cannot otherwise reach, or with a visible anonymous project, is affected. No Qubes OS dom0 boundary is crossed.

Where: in `dom0/qmcp/services.py`, `_clone_slot()` puts a lead's clone in no slot (`None`) and `birth.stamp()` strips `qmcp-lead`, `qmcp-lead-pNN`, and `qmcp-anon`. `svc_clone()` still calls `_birth_netvm(..., authoritative=True)`, which copies the lead's `netvm` verbatim onto the clone.

Reproduced on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, Xen 4.19.6, KSM off) with `qubes-mcp` 1.2.0 (`9bf3b7d`):

1. Offline hub (`netvm=None`), normal project `alpha` with offline workers and lead `ai-alpha-lead` on enrolled gateway `gw-api` (firewall locked to `192.0.2.1:443`):
   - Control: `qrexec-client-vm ai-alpha-lead admin.vm.firewall.Set` (`action=accept`) -> `rc=126` (denied by A8).
   - `qmcp.CloneAIManagedQube {"source": "ai-alpha-lead", "name": "ai-hub-lc"}` -> `{"ok": true, "name": "ai-hub-lc"}` with `netvm=gw-api` and no `qmcp-lead` tag.
   - `qrexec-client-vm ai-hub-lc admin.vm.firewall.Set` (`action=accept`) -> `rc=0`, `qvm-firewall ai-hub-lc list` shows `0 accept`.
2. Visible anonymous project (`p02`) with lead on enrolled anonymising gateway `gw-tor`:
   - `qmcp.CloneAIManagedQube` -> `ai-hub-alc` born on `gw-tor` without `qmcp-anon` or `p02` badges.
   - Moving `gw-tor` onto a non-anonymising upstream and running `qmcp gate` blocks and stops the project's lead while leaving `ai-hub-alc` untouched.

Fix direction: match what `qmcp project lead --keep-old` already does when a lead loses its role and firewall lock. Give the hub's clone of a non-anonymous lead `netvm = None` (re-checked under the create and source locks), and refuse cloning an anonymous project's lead in normal mode so no copy escapes the anonymity gate or leaves a stray `qmcp-anon` badge outside a slot.

Tested live across all three arms on Qubes OS 4.3.2 (KSM off): before (`9bf3b7d`) both cases reproduce; after the patch a normal lead's clone is born offline (`netvm=''`), cloning an anonymous lead is refused (`an anonymous project's lead cannot be cloned`), and `qmcp check` stays GREEN alongside normal `qubes_list`, `qubes_spawn`, `qubes_run`, and `firewall.Set` checks; reverted (`9bf3b7d`) both cases reproduce again. I have a minimal patch with tests ready to send as a PR if this direction looks right.

Written with AI assistance.
