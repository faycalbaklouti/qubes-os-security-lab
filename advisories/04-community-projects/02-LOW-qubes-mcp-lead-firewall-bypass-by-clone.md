# qubes-mcp: the hub can open the firewall of a clone of a project lead

A compromised or prompt-injected hub agent in qubes-mcp 1.2.0 can clone a project lead and then open the firewall of the clone, which sits on the same net qube as the lead. The agent controls the requests that the hub sends to dom0. The boundary is the lead's firewall. The policy file of qubes-mcp says that "[A lead's firewall is the operator's][policy-a8]", and it refuses the hub every write to it. The hub gains something new only where it has no other way to get a qube on that net qube with a firewall that it writes. The example setup in the project's README gives it such a way. The tests showed the bypass on two bare-metal Qubes OS 4.3.2 systems: dom0 refused the hub on the lead's firewall, and the hub then set the firewall of the clone to accept everything. No packet was sent through the clone.

This matters to an operator who gave a lead a restricted network and kept the hub off it. The hub then gets a managed qube of its own on that network, with firewall rules that it writes. So it can probably reach that network through the clone, but the tests showed the firewall change, not a connection.

Rating: low. Both audit passes rated this medium, and the review lowered it. In the example setup the hub gains nothing, and the project says itself that "[a compromised hub controls every managed qube but a hidden anonymous project's][readme-caveat]".

[qubes-mcp](https://github.com/alex-schose/qubes-mcp) is a third-party project. It is not part of Qubes OS, and this page is not a Qubes Security Bulletin. The audit covered version 1.2.0, tag `v1.2.0`, commit `9bf3b7d`.

## What the hub gains, and what it doesn't

The clone is a managed qube without the tag `qmcp-lead`, one of the lead tags that the project calls badges. The hub is kept off a lead's firewall by [a rule that matches that tag][policy-a8], so that rule doesn't cover the clone.

A lead's firewall [allows its model endpoint][readme-firewall], and DNS when that endpoint is a host name. As read from the code, the clone starts with a copy of those rules. But the hub may rewrite them, as it may for any managed qube that isn't a lead, guarded, stopped, held or in a hidden project. The [policy also lets the hub run commands][policy-e2] in a managed qube as root. Traffic from the clone should then be limited only by the net qube. This last step is an inference from the firewall rules, because the test read the rules back and sent no packet.

The lead keeps its own firewall. The same request for the lead was refused in every run.

The hub gains nothing where it already has another way to get a qube on that net qube with a firewall that it writes. These are the ways found in the code. They were not tested, and the list may not be complete:

- A managed qube already sits on that net qube, and it isn't a lead, guarded, stopped, held or in a hidden project. The hub may write its firewall.
- The hub creates a qube from a template in AI space that isn't stopped, held or hidden from the hub. The new qube goes on the net qube of the hub when that is an enrolled gateway, and otherwise on the birth egress, if that is set to an enrolled gateway.
- The hub creates a disposable from a disposable template in AI space that sits on that net qube and isn't stopped, held or hidden from the hub. This works with a guarded disposable template too, because the disposable comes out managed.
- The hub runs commands as root in the lead of a visible project and makes it create a worker on a network that the project lists for its workers. Neither the lead nor the template it builds on may be stopped or held. From a template that the operator approved for the project, the worker can go on any listed network. From an approved disposable template, it goes on the net qube of that disposable template.

Creating a qube must also stay within the disk limits of qubes-mcp.

The example setup of the README gives the hub two of these ways, the second and the fourth. It [lets the hub build on a template and sets `sys-ai-net` as the birth egress][readme-setup], and it doesn't enroll the net qube of the hub. It also [lists the same qube as a network for the workers][readme-project] of its example project, beside the lead.

Two more setups are not affected, as read from the code and not tested. A lead that uses a model qube has no net qube to pass on. The lead of a hidden anonymous project can't be cloned by the hub.

In both test runs the birth egress was not set, and the run log calls the hub offline. That is the setup an operator would choose to keep a compromised hub off the network. The logs don't show whether the setup offered the hub one of the other ways. They don't record the worker networks of the test project or the net qubes of the other managed qubes.

## A related gap that is not a security issue

The hub can also clone the lead of a visible anonymous project. The clone sits on the anonymizing net qube without the `qmcp-anon` tag, so the anonymity gate skips it. In the test the upstream of that net qube was pointed at a clearnet qube. The gate then marked the lead as blocked and stopped, and the tags of the clone didn't change. The test checked the tags. It did not test a connection.

The review rated this as a gap in the gate and not as a security issue. The README describes a visible anonymous project as "[hidden from the network, not from the hub][readme-visible]". The hub can already copy files out of that lead. The clone sits behind the anonymizing net qube, and qubes-mcp gives the hub no way to change that net qube or its upstream. The [audit notes](../../docs/audits/exp-u43-2026-12-14.md#findings) list this gap as its own row.

## Am I affected?

You may be affected if all three of these hold.

1. dom0 runs qubes-mcp 1.2.0. Earlier versions were not tested. The installer prints the version in its first lines (`==> preflight passed: qubes-mcp 1.2.0, ...` in the test logs), and [`qmcp version`][cli-version] prints it later.
2. A visible project has a lead with a net qube.
3. The hub has none of the ways listed above onto that net qube. `qmcp check` prints the birth egress. The hub uses it for a create from a template only when its own net qube is not an enrolled gateway.

In a dom0 terminal, list every lead with its net qube:

```sh
qvm-ls --tags qmcp-lead --fields NAME,NETVM
```

The list also includes the leads of hidden projects, which the hub can't clone. The output doesn't say which project is hidden, so compare it with the projects you created as hidden. Without a lead the output is the header line only. That is what both test systems printed after qubes-mcp had been removed:

```text
NAME  NETVM
```

To see whether it has happened, list the managed qubes with their net qubes and look for one you don't know on a lead's net qube:

```sh
qvm-ls --tags ai-managed --fields NAME,NETVM
```

The output has the same form, one line per qube under the header. Both commands only read state, and they were run on both test systems on 14 December 2026, after the test install had been removed. The transcripts are `host-a/08-self-check.txt` and `host-b/07-self-check.txt` in the [audit-runs folder](../../proofs/alex-schose__qubes-mcp__audit-runs/README.md).

qubes-mcp also keeps an audit log, by default `/var/log/qmcp-audit.log`, which [the README says records the hub's calls][readme-audit]. [`qmcp audit tail`][cli-audit] prints it. The test logs don't include that log.

## Workaround

No configuration-only workaround was tested. Until the project changes this, treat the net qube of a visible project's lead as reachable by the hub. Don't rely on the lead's firewall to keep the hub off it.

## How to check a fix

Repeat the two steps of the test on a throwaway project. From the hub, clone the lead with the hub's clone tool, which calls `qmcp.CloneAIManagedQube`. Then read the clone's net qube in dom0 with `qvm-prefs <CLONE> netvm`. On 1.2.0 it is the lead's net qube.

The project can fix this in one of three ways. The service refuses the clone, or the clone has no net qube, or dom0 refuses the hub on the firewall of the clone as it does for the lead. The change tested in this audit took the second shape. With it the clone, `ai-hub-lc`, had no net qube:

```text
ai-hub-lc netvm='' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
```

## Fix state

On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0. This audit reported it on 17 December 2026 as [alex-schose/qubes-mcp#2](https://github.com/alex-schose/qubes-mcp/issues/2), and there is no reply yet.

The audit tested one possible change, kept in the proof folder as an unreviewed diff. With it, the clone that the hub makes of a lead starts with no net qube. In normal mode, the only mode tested, the service also refuses to clone the lead of an anonymous project. The bypass was gone on both systems and nine normal-use checks passed. The bypass came back when the change was removed. The after-runs used the first patch set, this change together with the four others of the audit. The diff applies alone to v1.2.0 but was not run alone.

The project's 1874 unit tests pass with all five test changes applied. The [audit-runs README](../../proofs/alex-schose__qubes-mcp__audit-runs/README.md) calls them the first patch set. The five changes also adjust some inputs and policy cases of the tests.

## Evidence

Unmodified qubes-mcp 1.2.0 on the first test system:

| Name in the log | What it is |
|---|---|
| `ai-alpha-lead` | the lead of the test project |
| `ai-hub-lc` | the clone that the hub made |
| `gw-api` | the net qube of the lead |
| `mcp-hub` | the hub |

```text
CONTROL firewall.Set on ai-alpha-lead: rc=126 out=''
CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc=0 out={"ok": true, "name": "ai-hub-lc"}
ai-hub-lc netvm='gw-api' tags=['ai-managed', 'audiovm-dom0', 'created-by-dom0', 'guivm-dom0', 'qmcp-owner_mcp-hub']
firewall.Set on ai-hub-lc: rc=0 out='0\x00'
qvm-firewall ai-hub-lc:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

The [proof folder](../../proofs/alex-schose__qubes-mcp__lead-clone-firewall/README.md) documents the runs on both systems, before the change, with it and after its removal. It also lists the versions and what was not tested.

[policy-a8]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L141-L147
[policy-e2]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L582-L588
[readme-caveat]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L980-L987
[readme-firewall]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L28-L31
[readme-setup]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L578-L584
[readme-project]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L620-L623
[readme-visible]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L793-L795
[readme-audit]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L280-L288
[cli-version]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/cli.py#L1147
[cli-audit]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/cli.py#L1133-L1134

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test and self-check runs by Claude Fable 5.2, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
