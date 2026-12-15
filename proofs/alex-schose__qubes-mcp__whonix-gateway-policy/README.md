# qubes-mcp 1.2.0: AI qubes with the Whonix-Workstation tags can call a Whonix-Gateway outside AI space without a dialog

A qube in AI space can call a service of a Whonix-Gateway outside AI space when it carries the two tags of a Whonix-Workstation. dom0 allows the call without a dialog. This was observed on two bare-metal Qubes OS 4.3.2 systems, from an offline AI qube to a gateway-tagged stand-in qube. This is not a security finding. The call reached a stand-in handler, and no effect on the confidentiality or integrity of a gateway was shown. The source of the gateway's status service suggests that a caller could see whether the gateway runs and could occupy client slots. Neither run tested that. The finding is kept here as a low-priority bug of qubes-mcp.

```text
project   alex-schose/qubes-mcp, tag v1.2.0
commit    9bf3b7df5118df678fe6c02333120580f17542f5
```

## What happens

Qubes OS ships a policy file for Whonix, `80-whonix.policy`. It allows five services without a dialog between qubes that carry the Whonix tags:

| Service | From a qube tagged | To a qube tagged |
|---|---|---|
| `sdwdate-gui.Connect` | `sdwdate-gui-client` | `sdwdate-gui-server` |
| `sdwdate-gui.ConnectCheck` | `sdwdate-gui-client` | `sdwdate-gui-server` |
| `sdwdate.Connect` | `sdwdate-gui-client` | `sdwdate-gui-server` |
| `sdwdate.ConnectCheck` | `sdwdate-gui-client` | `sdwdate-gui-server` |
| `whonix.NewStatus` | `anon-vm` | `anon-gateway` |

A [comment in the code of qubes-mcp][code-stamp] says that an app qube made from a Whonix template in AI space keeps `anon-vm` and gets what the Whonix addon of Qubes OS puts on it. For a Whonix-Workstation template, [the addon adds][addon-tags] the tags `anon-vm` and `sdwdate-gui-client`. The policy file of qubes-mcp has no rule for the five services, so the rules of Qubes OS decide. A gateway that is enrolled in AI space is guarded, and qubes-mcp refuses AI space every call into a guarded qube. So the calls only reach a gateway outside AI space, such as a stock `sys-whonix`.

All five rules carry `autostart=no`, so a call does not start a halted gateway.

## Setup

Both systems ran Qubes OS 4.3.2 on bare metal. KSM (Linux memory deduplication) was off in dom0 on both.

| | First system | Second system |
|---|---|---|
| dom0 kernel | 6.18.66-2.qubes.fc41 | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 | 4.19.6 |
| qubes-core-dom0 | 4.3.53-1.fc41 | 4.3.53-1.fc41 |
| qubes-core-qrexec-dom0 | 4.3.15-1.fc41 | 4.3.15-1.fc41 |
| qubes-core-admin-addon-whonix | not recorded | 4.3.7-1.fc41 |

The caller was `ai-hub-whonix`, a qube in AI space with no net qube and with the two Whonix-Workstation tags. The target was a throwaway qube outside AI space with the two Whonix-Gateway tags and a stand-in handler for `sdwdate-gui.ConnectCheck`. The two recorded runs used this stand-in. The logs don't record which template the two qubes used.

Each system ran the call three times: on unmodified 1.2.0, with the first patch set installed, and with unmodified 1.2.0 installed again. The first patch set is the tested change of this folder together with the four others of the audit.

## Result

| Check | qubes-mcp 1.2.0 | With the first patch set | 1.2.0 again |
|---|---|---|---|
| Live call of `sdwdate-gui.ConnectCheck`, both systems | allowed, rc=0, the handler answered | refused, rc=126 | as on 1.2.0 |
| Policy matrix on the first system | five allows from the caller to the target, one per service | not run | not run |
| Offline test with the real policy parser | 1 failed | 1 passed | 1 failed |

The first line is from 1.2.0, the second from the run with the first patch set:

```text
ai-hub-whonix -> whonix-gw-standin sdwdate-gui.ConnectCheck: rc=0 out='y'
```

```text
ai-hub-whonix -> whonix-gw-standin sdwdate-gui.ConnectCheck: rc=126 out=''
```

On the second system the handler answered `yn`.

The tested change adds five lines to the policy file of qubes-mcp. They refuse the five services from AI space, with no "Denied" notification. The offline test of the second pass ran with the first patch set. The outputs in `harness/` don't name their tree. The 1874 unit tests of the project pass on the unmodified tree and with all five test changes of this audit applied. Those changes also add policy cases to the tests, among them cases for these five lines.

## Why this is not rated as a security issue

Neither audit pass showed that a caller can read or change anything in a gateway. Two things remain. Both are read from the source of `sdwdate-gui` at [commit `bd10070` of Kicksecure/sdwdate-gui][sdwdate-gui], and neither was tested. The reply of `ConnectCheck` tells the caller whether the status endpoint of the gateway is ready. The status server accepts at most 64 clients and drops a client that doesn't finish its handshake in 30 seconds, so a caller could hold slots. The server cleans the names and messages that clients send before it shows them.

That is denial of service at most, which Qubes OS does not classify as a security issue.

The second pass also reported that a current Whonix 18 gateway has no handler for `whonix.NewStatus`. No log of that check was kept.

## Not tested

- A real Whonix-Workstation template in AI space and a real Whonix-Gateway.
- The four services other than `sdwdate-gui.ConnectCheck` in a live call. The policy matrix shows that dom0 would allow them.
- Any effect on a gateway.
- The tested change on its own. It applies alone to 1.2.0, but the runs used it as part of the first patch set.

## Where it went

Nothing was sent to the project. The finding is not a security issue and comes from code analysis, not from a user report, so it stays in this tracker. The [audit notes](../../docs/audits/exp-u43-2026-12-14.md#findings) list it with the other findings.

## Names in the logs

The runs were on test systems that other tests share, and the test qubes had lab-specific names there. The logs here use role names. The [README of the audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md#what-the-copy-step-changed) lists every change that the copy step made.

| Name | Role |
|---|---|
| `ai-hub-whonix` | the AI qube with the two Whonix-Workstation tags |
| `whonix-gw-standin` | the throwaway qube with the two Whonix-Gateway tags |

## Files

Each file in `logs/` is cut from a full run log in the [audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md). The policy matrix is `host-a/02-policy-matrix.json` in that folder.

| Excerpt | Cut from | Lines |
|---|---|---|
| `logs/host-a-before.txt` | `host-a/04-before.txt` | 1-2, 24-26 |
| `logs/host-a-after.txt` | `host-a/05-after-and-normal-use.txt` | 1-3, 21-23 |
| `logs/host-a-reverted.txt` | `host-a/06-reverted.txt` | 1-3, 25-27 |
| `logs/host-b-before.txt` | `host-b/02-before.txt` | 1-2, 29-31 |
| `logs/host-b-after.txt` | `host-b/03-after-first-patch-set-and-normal-use.txt` | 1-3, 26-28 |
| `logs/host-b-reverted.txt` | `host-b/05-reverted.txt` | 1-3, 30-32 |

To check an excerpt, print the listed lines of the full log and compare, in this folder:

```sh
sed -n '1,2p;24,26p' ../alex-schose__qubes-mcp__audit-runs/host-a/04-before.txt | cmp - logs/host-a-before.txt
```

- `harness/test_poc_whonix_policy.py` and the three `harness-*.txt` outputs: the offline test. It loads the policy files of Qubes OS 4.3 that qubes-mcp keeps for its tests, the five Whonix rules and the policy file of qubes-mcp into the real parser.
- `patch-tested/tested-change.diff`: the change of this finding, one of the five in the first patch set. It was written for the test and is not reviewed by the project.

[code-stamp]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/birth.py#L42-L49
[addon-tags]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubeswhonix/__init__.py#L194-L196
[sdwdate-gui]: https://github.com/Kicksecure/sdwdate-gui/tree/bd100709411a21d05caafe17c7bb299fee3db624

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
