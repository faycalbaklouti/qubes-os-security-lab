Title: services: hub clone of a lead bypasses A8 firewall and anonymity gate [sec:mid]

Cloning a project lead from the hub produces a normal managed qube that keeps the lead's network without its firewall lock or anonymity badge. The hub can then open that clone's firewall to unrestricted outbound traffic even when the hub and every project worker are offline, and clones of visible anonymous leads run outside the anonymity gate.

Security grounds: a compromised hub (`mcp-control`) controlling `qmcp.CloneAIManagedQube` and `admin.vm.firewall.Set` can bypass `qubes-mcp`'s operator-owned lead firewall (A8), hub birth-egress boundary, and anonymity gate on any default normal-mode install with a visible networked lead or visible anonymous project. Shown: on Qubes OS 4.3.2 with `qubes-mcp` 1.2.0 (`9bf3b7d`), an offline hub cloned a firewall-locked lead onto its enrolled gateway and wrote `action=accept` (`rc=0`), and cloned a visible anonymous lead without `qmcp-anon`, leaving the clone untouched after `qmcp gate` stopped the project. No Qubes OS dom0 boundary is crossed.

In `dom0/qmcp/services.py`, `_clone_slot()` places a lead's clone in no slot (`None`) and `birth.stamp()` strips `qmcp-lead`, `qmcp-lead-pNN`, and `qmcp-anon`. `svc_clone()` still calls `_birth_netvm(..., authoritative=True)`, copying the lead's `netvm`, while `_clone_network()` skips clones with `project is None`.

```
admin.vm.firewall.Set on ai-alpha-lead:            rc=126 (denied by A8)
qmcp.CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0, netvm='gw-api', no qmcp-lead tag
admin.vm.firewall.Set action=accept on ai-hub-lc:   rc=0 (qvm-firewall: 0 accept)
```

Matching `qmcp project lead --keep-old`, a hub clone of a non-anonymous lead should be born offline (`netvm=None`, re-checked under the create and source locks), and cloning an anonymous project's lead in normal mode should be refused.

Verified live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`) before, with that fix (`qmcp check: GREEN`, normal spawn/proxy/run/firewall checks passing), and after reverting ([full proof](PROOF_URL)).

<details>
<summary>Observed trace on unmodified qubes-mcp 1.2.0 (Qubes OS 4.3.2)</summary>

```text
--- F1a: Offline hub clones normal lead ---
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-api' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

--- F1b: Hub clones visible anonymous project lead ---
CloneAIManagedQube ai-anonvis-lead -> ai-hub-alc: rc=0 out={"ok": true, "name": "ai-hub-alc"}
ai-hub-alc netvm='gw-tor' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
after gw-tor->clearnet-upstream, qmcp gate rc=1
  ai-anonvis-lead tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-anon', 'qmcp-blocked', 'qmcp-lead', 'qmcp-lead-p02', 'qmcp-owner_dom0', 'qmcp-stopped']
  ai-hub-alc tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
```

</details>

Written with AI assistance.
