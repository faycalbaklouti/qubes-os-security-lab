# qubes-mcp 1.2.0: a hub proposal can remove the guard from a template that only a hidden project uses

The operator can accept a hub proposal that removes the guard from a template on which only a hidden anonymous project is built. qubes-mcp refuses the same proposal when a qube outside AI space or a guarded qube is built on the template. This was shown on two bare-metal Qubes OS 4.3.2 systems. The `plan` field of the proposal, where qubes-mcp warns that accepting the proposal will fail, was empty (`plan=None`). The operator accepted the proposal, and qubes-mcp removed the guard. This is not a security finding. The operator must accept the proposal, and the log of the first system shows the anonymity gate stopping the hidden project in the same step. The finding is kept here as a low-priority bug of qubes-mcp.

```text
project   alex-schose/qubes-mcp, tag v1.2.0
commit    9bf3b7df5118df678fe6c02333120580f17542f5
```

## What happens

A managed template is one that the hub may edit as root. So a `qube-manage` proposal from the hub is refused for a template when qubes that the hub does not operate are built on it, "[since the hub would have root in what they run][code-refusal]". The check counts qubes outside AI space and guarded qubes. It does not count the qubes of a hidden project, which the hub can't operate either.

The [docstring of the check][code-dependants] says "outside AI space, or guarded", and the refusal message says the same. So the project may consider the present behavior intended, with the anonymity gate as the safeguard for hidden projects.

## Setup

Both systems ran Qubes OS 4.3.2 on bare metal. KSM (Linux memory deduplication) was off in dom0 on both.

| | First system | Second system |
|---|---|---|
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 | 4.19.6 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |

Each system had a hidden anonymous project whose lead was built on a guarded template that no other qube used, and a second guarded template that nothing was built on.

## What the runs did

The script that drove the requests was not kept, so the logs name each request and its result but not the command line.

1. From the hub: submit a `qube-manage` proposal for the template, through `qmcp.SubmitProposal`.
2. In dom0: read the `plan` field of the proposal with `qmcp proposal show`.
3. In dom0: accept the proposal with `qmcp proposal accept`, and read the tags of the template.

Each system ran this three times: on unmodified 1.2.0, with the first patch set installed, and with unmodified 1.2.0 installed again. The first patch set is the tested change of this folder together with the four others of the audit.

## Result

Both systems gave the same result in every cell.

| Step | qubes-mcp 1.2.0 | With the first patch set | 1.2.0 again |
|---|---|---|---|
| `plan` field of the proposal | empty | says that accepting it will fail and change nothing | empty |
| Accepting the proposal | rc=0, template managed | rc=1, proposal failed | rc=0, template managed |
| Tag `qmcp-guarded` afterwards | gone | still there | gone |
| Same proposal for the unused template | not run | accepted, rc=0 | not run |

On the first system, accepting the proposal on 1.2.0 printed this at the end of the error output:

```text
qmcp: the anonymity gate stopped wpeomtoz (p03): tpl-hidden is managed: the hub can change it
```

`wpeomtoz` is the random label of the hidden project. The log of the second system cuts the output of the command off before that point, so it neither shows nor rules out the same message.

The offline harness test in `harness/` asks the same question of the dom0 library of qubes-mcp. It uses the fake of Qubes OS that the project keeps for its own tests. On 1.2.0 one of its two tests fails. After the change both pass, and on 1.2.0 again one fails. The outputs in `harness/` don't name the tree of the run after the change. The second pass repeated the three runs with the first patch set as that tree and got the same result.

The tested change adds the tag of hidden projects to the check, in one line.

## Why this is not rated as a security issue

Three things stand between this gap and a hidden project that runs code the hub edited. The operator must accept the proposal, and a `qube-manage` proposal always needs the second confirmation. The gate stopped the hidden project when its template became managed, as the first system logged. And the operator would then have to guard the template again and unblock the project, although the hub may have edited the template in between.

## Regression checks

With the first patch set installed, nine normal-use checks ran on both systems and passed. One of them is the same proposal for the unused template, which was accepted. They are at the end of the two full "after" logs.

The 1874 unit tests of the project pass on the unmodified tree and with all five test changes of this audit applied. Those changes also adjust some inputs and policy cases of the tests. The logs are in the audit-runs folder.

## Not tested

- Whether the hidden project stays stopped until the operator acts. The logs show the stop on the first system, not what follows.
- A template that both a hidden project and other qubes are built on.
- The tested change on its own. It applies alone to 1.2.0, but the runs used it as part of the first patch set.

## Where it went

Nothing was sent to the project. The finding is not a security issue and comes from code analysis, not from a user report, so it stays in this tracker. The [audit notes](../../docs/audits/exp-u43-2026-12-14.md#findings) list it with the other findings.

## Names in the logs

The runs were on test systems that other tests share, and the test qubes had lab-specific names there. The logs here use role names. The [README of the audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md#what-the-copy-step-changed) lists every change that the copy step made.

| Name | Role |
|---|---|
| `tpl-hidden` | the guarded template that only the hidden project uses |
| `tpl-unused` | the guarded template that nothing is built on |
| `mcp-hub` | the hub |

The lead of the hidden project has the random label that dom0 picked, so its name differs between the two systems.

## Files

Each file in `logs/` is cut from a full run log in the [audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md).

| Excerpt | Cut from | Lines |
|---|---|---|
| `logs/host-a-before.txt` | `host-a/04-before.txt` | 1-2, 34-38 |
| `logs/host-a-after.txt` | `host-a/05-after-and-normal-use.txt` | 1-3, 31-36 |
| `logs/host-a-reverted.txt` | `host-a/06-reverted.txt` | 1-3, 35-39 |
| `logs/host-b-before.txt` | `host-b/02-before.txt` | 1-2, 64-68 |
| `logs/host-b-after.txt` | `host-b/03-after-first-patch-set-and-normal-use.txt` | 1-3, 61-66 |
| `logs/host-b-reverted.txt` | `host-b/05-reverted.txt` | 1-3, 65-69 |

To check an excerpt, print the listed lines of the full log and compare, in this folder:

```sh
sed -n '1,2p;34,38p' ../alex-schose__qubes-mcp__audit-runs/host-a/04-before.txt | cmp - logs/host-a-before.txt
```

- `harness/test_poc_hidden_manage.py` and the three `harness-*.txt` outputs: the offline test.
- `patch-tested/tested-change.diff`: the change of this finding, one of the five in the first patch set. It was written for the test and is not reviewed by the project.

[code-refusal]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L2587-L2591
[code-dependants]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L2465-L2470

Models used: finding, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
