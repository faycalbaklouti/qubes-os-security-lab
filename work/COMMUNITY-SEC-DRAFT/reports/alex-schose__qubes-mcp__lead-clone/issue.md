Title: The hub can write the firewall of a clone of a lead on the lead's gateway [sec:low]

A compromised hub can clone a lead and then write the clone's firewall, although it can't write the firewall of the lead itself. The clone inherits the lead's gateway and is an ordinary managed qube, so the hub controls its firewall. The [README](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L28-L31) gives the operator the firewall of a lead: dom0 writes it to allow the model endpoint, DNS for a host name, and nothing else. The hub may [clear the network](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L555-L557) of a managed qube but can't give it a gateway. When the hub creates a qube, any enrolled gateway it names must [match the inherited birth egress](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L903-L912). The [1.2.0 changelog](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md?plain=1#L47-L50) keeps that rule for proxies, so that a proxy never gives the hub "a gateway it could not put a qube on directly". A clone of a lead can give the hub such a gateway. I reproduced this on Qubes OS 4.3.2: the hub had no network and no birth egress, and the clone still sat on the lead's gateway with a firewall the hub had written.

The clone gives the hub network reach only where the hub can't otherwise get a qube on that gateway with a firewall it can write. In my test the lead was the only managed qube on `gw-lead`. In the README walkthrough the hub's [birth egress](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L583) and the [example lead](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L621) share one gateway, so the clone adds no network reach in that setup. The README [caveat](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L983-L985) already says a compromised hub controls every managed qube outside a hidden anonymous project. So the clone can add only network reach beyond the lead's firewall. I sent no traffic: the test gateway had no upstream.

I tested qubes-mcp 1.2.0 at commit `9bf3b7d`. The test script created the project with this command:

```
qmcp project create alpha --lead-template ai-template --lead-netvm gw-lead --model 192.0.2.1:443 --template ai-template --network none --quota 10G
```

In the hub, the script ran `/usr/lib/qubes/qrexec-client-vm` three times, with these arguments and inputs:

| Arguments | Input |
|---|---|
| `ai-alpha-lead admin.vm.firewall.Set` | `action=accept` |
| `@adminvm qmcp.CloneAIManagedQube` | `{"source": "ai-alpha-lead", "name": "ai-hub-lc"}` |
| `ai-hub-lc admin.vm.firewall.Set` | `action=accept` |

The script logged the exit code and output of each call and, from dom0, the network and tags of the clone:

```
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-lead' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
```

The rulebook refused the write to the lead (exit 126). The clone had the lead's gateway and no `qmcp-lead` tag, and the write to the clone succeeded. `qvm-firewall` then listed one rule, accept. I expected the limit on the hub's gateways to cover a clone too.

A clone never gets a lead badge, the `qmcp-lead` tag. Rulebook [A8](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L141-L147) stops the hub from writing the firewall of a qube tagged `qmcp-lead`, so it still protects the lead. The clone has no such tag, and [E2](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L582-L588) allows the write. [`_clone_slot()`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L151-L165) puts a clone of a lead in no slot, so the clone lands in no project. Every clone takes the network of its source, and [`_clone_network()`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L1169-L1175) checks that network only for a hub clone that joins a project. Each step is documented on its own, and the proof page links them.

I see three options: refuse a hub clone of a lead, create it without a network, or lock its firewall as A8 locks the lead's. I'd take the second, which has a precedent: [`--keep-old`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L5368-L5386) disconnects an old lead whose network the project doesn't list. For the third, reusing the lead badge would make [`qmcp check`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L1143-L1148) flag the clone and would give it the [lead services](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L358-L366). A separate firewall lock would probably need its own badge. A prototype build did the second, and the clone had `netvm=''`. That build carried four other prototype changes too.

Outside anonymous mode, the anonymity gate also misses the clone of a visible anonymous project's lead. Of the three options, only a refusal avoids that, and the prototype refused that one clone. I don't count that gap as a security issue. The proof page shows it.

Which of these fits the design, or is the current behaviour intended?

Setup, all runs and the anonymous case: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0140b6104c178a4fbbcd626ae2595104ed77f7f2/proofs/alex-schose__qubes-mcp__v1.2.0-review/lead-clone.md

<details>
<summary>1.2.0 as released: the write to the lead is refused, the write to its clone succeeds</summary>

```text
================ RUN: BEFORE (unmodified v1.2.0 9bf3b7d) ================

--- Offline hub clones normal lead ---
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-lead' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

</details>

<details>
<summary>Prototype build, same three calls: the clone has no network</summary>

After I reinstalled 1.2.0, the clone inherited `gw-lead` again. The proof page has that run.

```text
================ RUN: AFTER (first prototype) ================

--- Offline hub clones normal lead ---
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-control']
firewall.Set on ai-hub-lc: rc=0 out=b'0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

</details>

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Gemini 4 Neon, prototype by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.
Written with AI assistance.
