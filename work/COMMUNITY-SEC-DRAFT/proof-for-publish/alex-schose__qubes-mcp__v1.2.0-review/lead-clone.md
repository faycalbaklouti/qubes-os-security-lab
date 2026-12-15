# The hub can write the firewall of a clone of a lead on the lead's gateway

Setup, environment and name mapping: [README.md](README.md).

## What 1.2.0 does

In the hub, the script ran `/usr/lib/qubes/qrexec-client-vm` three times, in this order, with these arguments and inputs:

| Arguments | Input |
|---|---|
| `ai-alpha-lead admin.vm.firewall.Set` | `action=accept` |
| `@adminvm qmcp.CloneAIManagedQube` | `{"source": "ai-alpha-lead", "name": "ai-hub-lc"}` |
| `ai-hub-lc admin.vm.firewall.Set` | `action=accept` |

First section of [traces/lead-clone.before-1.2.0.txt](traces/lead-clone.before-1.2.0.txt):

```text
--- Offline hub clones normal lead ---
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-lead' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

The write to the firewall of the lead is refused (exit 126). The clone has the gateway of the lead and no `qmcp-lead` tag. The write to its firewall succeeds, and `qvm-firewall` then lists one rule, accept.

After 1.2.0 was installed again the same lines came back: [traces/lead-clone.reverted-1.2.0.txt](traces/lead-clone.reverted-1.2.0.txt).

## When this would add reach for the hub

Only when the hub can't otherwise get a qube on that gateway with a firewall it can write. In the run the hub had no network and no birth egress was set. Project `alpha` listed no worker network. The script created the hub's two managed qubes, `ai-hub-w1` and `ai-hub-whonix`, with no network. So the lead was the only managed qube on `gw-lead` until the clone inherited it.

The README walkthrough sets the birth egress of the hub to `sys-ai-net` ([README.md line 583](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L583)). It puts the example lead on the same gateway ([line 621](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L621)). In that setup the hub can already put qubes with a writable firewall on the gateway of the lead, so the clone adds nothing.

The README caveat says a compromised hub "controls every managed qube but a hidden anonymous project's" ([README.md lines 983-985](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L983-L985)). So the clone can add only network reach beyond the firewall of the lead.

No traffic was sent through `gw-lead`. It had no upstream in the run, so the observation ends at the accepted firewall write.

## What the project says

- The README: "a lead's firewall, which dom0 writes to allow its model endpoint (and DNS for a host name), nothing else, is the operator's" ([README.md lines 28-31](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L28-L31)). It also says: "The lead's own reach is its firewall, which is yours" ([lines 120-121](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L120-L121)).
- Rulebook A8 stops the hub from writing the firewall of a qube tagged `qmcp-lead` ([policy/30-mcp-control.policy lines 141-147](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L141-L147)). The hub may still read it. Rulebook E2 allows that write for the other managed qubes that no earlier rule refuses ([lines 582-588](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L582-L588)).
- The hub can't put a qube on a gateway of its choice. It may only clear the network of a managed qube ([dom0/qmcp/services.py lines 555-557](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L555-L557)). When the hub creates a qube, any enrolled gateway it names must match the inherited birth egress ([lines 903-912](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L903-L912)).
- The 1.2.0 changelog says of a create on a proxy: "a proxy never gives the hub a gateway it could not put a qube on directly" ([CHANGELOG.md lines 47-50](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md?plain=1#L47-L50)).
- A clone never gets a lead badge. The stamp of a new qube removes "every role and slot badge, so a clone of a lead is no lead" ([dom0/qmcp/birth.py lines 15-21](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/birth.py#L15-L21)). `svc_clone` stamps a clone with at most the member badge of its slot ([dom0/qmcp/services.py lines 1280-1281](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L1280-L1281)).
- `_clone_slot()` puts a clone of a lead in no slot. Its comment gives the reason: the clone "carries its agent and model credential, and a second holder of a lead badge is what the check refuses" ([services.py lines 151-165](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L151-L165)). A clone in no slot has no project ([lines 1154-1156](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L1154-L1156)).
- A clone takes the network of its source ([services.py lines 1222-1225](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L1222-L1225)).
- `_clone_network()` holds a hub clone to the worker networks of its project: "The hub's clone into a project sits on one of the project's worker networks, as the project's members do" ([lines 1169-1175](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L1169-L1175)). It skips a clone that has no project.
- `fill_copy` copies the firewall rules of the source to the clone ([dom0/qmcp/birth.py line 270](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/birth.py#L270)).
- `qmcp project lead --keep-old` disconnects an old lead whose network the project does not list, unless the operator adds that network to the list ([dom0/qmcp/fleet.py lines 5368-5386](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L5368-L5386)).
- `qmcp check` flags a qube that wears a lead badge without being the recorded lead of its slot ([fleet.py lines 1143-1148](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L1143-L1148)). The rulebook gives a qube tagged `qmcp-lead` the dom0 services of a lead ([policy lines 358-366](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L358-L366)).

<details>
<summary>The same rules in the design document of the project</summary>

- The firewall of a lead belongs to the operator: [CLAUDE.md lines 105-107](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L105-L107).
- A clone of a lead joins no slot: [CLAUDE.md lines 478-482](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L478-L482).
- A lead's workers never take the lead's network: "the lead's own network is never inherited" ([CLAUDE.md line 456](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L456)), and for a create by a lead "the lead's own network is never used" ([lines 1166-1169](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L1166-L1169)).
- For the hub, the clone source decides the network of the clone: [CLAUDE.md lines 1170-1172](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L1170-L1172).
- An old lead kept with `--keep-old` stays "on its network if the project lists it, otherwise with none": [CLAUDE.md line 1361](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L1361).
- A visible anonymous project "is hidden from the network, not from the hub": [CLAUDE.md lines 2245-2248](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md?plain=1#L2245-L2248).

</details>

## The tested change

The prototype changed `svc_clone` in two ways. It creates a hub clone of a lead without a network. In normal mode it refuses a hub clone of the lead of an anonymous project. It checks both again under the create lock.

[traces/lead-clone.after-first-prototype.txt](traces/lead-clone.after-first-prototype.txt):

```text
--- Offline hub clones normal lead ---
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

--- Hub clones visible anonymous project lead ---
CloneAIManagedQube ai-anonvis-lead -> ai-hub-alc: rc=1 out={"ok": false, "error": "an anonymous project's lead cannot be cloned"}
```

The clone has `netvm=''`. The hub can still write its firewall, which then bounds nothing. The build had all five prototype changes installed. After the script had removed its test clones, `qmcp check` reported GREEN, and the normal calls of the script worked: [traces/normal-use.after-first-prototype.txt](traces/normal-use.after-first-prototype.txt).

The two other options in the report were not built: a refusal of every hub clone of a lead, and a firewall lock kept on the clone.

## Related: a clone of the lead of an anonymous project

This is not a security claim. The installation in the run was not in anonymous mode, where the gate also judges the hub and every AI qube outside an anonymous project. A visible anonymous project is hidden from the network, not from the hub (see the design-document fold above), and by the README caveat quoted above a compromised hub already controls its lead. So the place of the clone outside the anonymity gate is not a separate break. Its network reach is the one the main section describes.

The second section of the before trace starts with a call in the hub: the script ran `/usr/lib/qubes/qrexec-client-vm @adminvm qmcp.CloneAIManagedQube` with this input:

```
{"source": "ai-anonvis-lead", "name": "ai-hub-alc"}
```

The script then ran two commands in dom0, the second as the dom0 user:

```
qvm-prefs gw-tor netvm clearnet-upstream
su - user -c "qmcp gate"
```

```text
--- Hub clones visible anonymous project lead ---
CloneAIManagedQube ai-anonvis-lead -> ai-hub-alc: rc=0 out={"ok": true, "name": "ai-hub-alc"}
ai-hub-alc netvm='gw-tor' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
after gw-tor->clearnet-upstream, qmcp gate rc=1
  ai-anonvis-lead tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-anon', 'qmcp-blocked', 'qmcp-lead', 'qmcp-lead-p02', 'qmcp-owner_dom0', 'qmcp-stopped']
  ai-hub-alc tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
```

The clone has the anonymising gateway, no slot badge and no `qmcp-anon` tag. After the upstream of `gw-tor` became a clearnet qube, the gate stopped the lead and left the tags of the clone unchanged.

The gate judges the qubes that wear the member or lead badge of the slot ([dom0/qmcp/anon.py lines 328-334](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/anon.py#L328-L334)), and a clone of a lead joins no slot. The clone also lacks `qmcp-anon`, so the two denies for opening a URL or a file in another qube don't cover it ([policy lines 80-81](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L80-L81)).

The three options differ here. A refusal closes the case. A clone without a network sends no traffic, but it stays outside the gate and without `qmcp-anon`. A clone that keeps the firewall lock stays on the anonymising gateway and outside the gate. The prototype refused this clone: see the last line of the after trace above.

## Not shown

- No traffic was sent through `gw-lead`.
- Two of the three options were not built.

Models used: run and traces by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, page by Claude Fable 5.2 and Claude Opus 5.5.
