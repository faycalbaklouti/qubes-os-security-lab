# qubes-mcp 1.2.0: the hub opens the firewall of a clone of a project lead

The hub can clone a project lead and open the firewall of the clone, although dom0 refuses the hub on the lead's own firewall. This was shown on two bare-metal Qubes OS 4.3.2 systems: the clone sat on the same net qube as the lead, and the hub set its firewall to accept everything. The attacker is a compromised or prompt-injected hub agent, which controls the requests that the hub sends to dom0. The boundary is the lead's firewall, which qubes-mcp keeps for the operator. The hub gains something new only where it has no other way to get a qube on that net qube with a firewall that it writes. No packet was sent through the clone, so the test shows the firewall state and not a connection.

The advisory is [02-LOW in the community folder](../../advisories/04-community-projects/02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md). It links the passages of the project that set this boundary, and it has the limits, the self-check and the fix state. The same runs also cover a related gap that is not a security issue: the anonymity gate skips the clone of an anonymous project's lead.

```text
project   alex-schose/qubes-mcp, tag v1.2.0
commit    9bf3b7df5118df678fe6c02333120580f17542f5
```

## Setup

Both systems ran Qubes OS 4.3.2 on bare metal. KSM (Linux memory deduplication) was off in dom0 on both.

| | First system | Second system |
|---|---|---|
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 | 4.19.6 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |
| qubes-core-admin-client | 4.3.36-1.fc41 | 4.3.36-1.fc41 |

qubes-mcp was installed with its own installer, and `qmcp check` ended GREEN. No birth egress was set. The logs record the package versions, not the repository they came from.

Each system had a normal project with a lead on an enrolled net qube, and a visible anonymous project with a lead on a second net qube. The install was in normal mode. The run log calls the hub offline.

## What the runs did

The script that drove the requests was not kept, so the logs name each request and its result but not the command line.

1. From the hub: write the lead's firewall with `admin.vm.firewall.Set`. This is the control.
2. From the hub: clone the lead with `qmcp.CloneAIManagedQube`.
3. In dom0: read the net qube and the tags of the clone.
4. From the hub: write an accept rule into the clone's firewall. In dom0: read it back with `qvm-firewall`.
5. From the hub: clone the lead of the visible anonymous project. In dom0: point the upstream of its net qube at a clearnet qube, run `qmcp gate`, and read the tags of the lead and of the clone.

Each system ran this three times: on unmodified 1.2.0, with the first patch set installed, and with unmodified 1.2.0 installed again. The first patch set is the tested change of this folder together with the four others of the audit.

## Result

Both systems gave the same result in every cell.

| Step | qubes-mcp 1.2.0 | With the first patch set | 1.2.0 again |
|---|---|---|---|
| Hub writes the lead's firewall | refused, rc=126 | refused, rc=126 | refused, rc=126 |
| Hub clones the lead | clone on the lead's net qube, no lead tag | clone with no net qube | as on 1.2.0 |
| Hub writes the clone's firewall | rc=0, one `accept` rule | rc=0, on a clone with no net qube | as on 1.2.0 |
| Hub clones the lead of the anonymous project | clone on the anonymizing net qube, no `qmcp-anon` tag | refused, rc=1 | as on 1.2.0 |
| `qmcp gate` after the upstream change | lead marked as blocked and stopped, tags of the clone unchanged | no clone exists | as on 1.2.0 |

The tested change refuses the clone of an anonymous project's lead only in normal mode, as its diff shows. Anonymous mode was not run.

The lines from the first system, on 1.2.0:

```text
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-api' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
firewall.Set on ai-hub-lc: rc=0 out='0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

The offline harness test in `harness/` asks the same two questions of the dom0 library of qubes-mcp. It uses the fake of Qubes OS that the project keeps for its own tests, and the real qrexec policy parser. On 1.2.0 two of its three tests fail. After the change all three pass, and on 1.2.0 again two fail. The outputs in `harness/` don't name the tree of the run after the change. The second pass repeated the three runs with the first patch set as that tree and got the same result.

## Regression checks

With the first patch set installed, nine normal-use checks ran on both systems and passed. They are at the end of the two full "after" logs, and the README of the audit-runs folder lists them.

The 1874 unit tests of the project pass on the unmodified tree and with all five test changes of this audit applied. Those changes also adjust some inputs and policy cases of the tests. The logs are in the audit-runs folder.

## Not tested

- A connection from the clone through the net qube. No packet was sent.
- Anonymous mode, the install-wide setting in which every project is anonymous. The runs used normal mode with one visible anonymous project.
- Versions before 1.2.0.
- A setup in which the hub already has another way to get a qube on the lead's net qube with a firewall that it writes. There the hub gains nothing, as read from the code of the project. The advisory lists the ways found there.
- Whether the test setup offered the hub such a way. The logs don't record the worker networks of the test project or the net qubes of the other managed qubes.
- The tested change on its own. It applies alone to 1.2.0, but the runs used it as part of the first patch set.

## Names in the logs

The runs were on test systems that other tests share, and the test qubes had lab-specific names there. The logs here use role names. The [README of the audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md#what-the-copy-step-changed) lists every change that the copy step made.

| Name | Role |
|---|---|
| `mcp-hub` | the hub |
| `ai-alpha-lead` | the lead of the normal project |
| `gw-api` | its net qube |
| `ai-hub-lc`, `ai-hub-alc` | the two clones |
| `gw-tor` | the net qube of the anonymous project |
| `clearnet-up` | the clearnet qube that became the upstream of `gw-tor` |

The lead of the anonymous project has the random label that dom0 picked, so its name differs between the two systems.

## Files

Each file in `logs/` is cut from a full run log in the [audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md).

| Excerpt | Cut from | Lines |
|---|---|---|
| `logs/host-a-before.txt` | `host-a/04-before.txt` | 1-18 |
| `logs/host-a-after.txt` | `host-a/05-after-and-normal-use.txt` | 1-15 |
| `logs/host-a-reverted.txt` | `host-a/06-reverted.txt` | 1-19 |
| `logs/host-b-before.txt` | `host-b/02-before.txt` | 1-18 |
| `logs/host-b-after.txt` | `host-b/03-after-first-patch-set-and-normal-use.txt` | 1-15 |
| `logs/host-b-reverted.txt` | `host-b/05-reverted.txt` | 1-19 |

To check an excerpt, print the listed lines of the full log and compare, in this folder:

```sh
sed -n '1,18p' ../alex-schose__qubes-mcp__audit-runs/host-a/04-before.txt | cmp - logs/host-a-before.txt
```

- `harness/test_poc_lead_clone.py` and the three `harness-*.txt` outputs: the offline test.
- `patch-tested/tested-change.diff`: the change of this finding, one of the five in the first patch set. It was written for the test and is not reviewed by the project.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
