# qubes-mcp 1.2.0: two services tell an existing qube name from a missing one without a dialog

A compromised agent in qubes-mcp 1.2.0 can test whether a qube with a guessed name exists, and a wrong guess raises no dialog. This was shown on bare-metal Qubes OS 4.3.2 from the hub, from a project lead and from a third qube in AI space. The agent controls only the qrexec calls of its own qube. For two ordinary services, the exit code of a call can depend on whether its target name exists. Which names this reveals depends on the caller and the service. Only names leak, and only names the agent can guess.

The boundary is a promise in the qubes-mcp README. For qubes outside AI space it says that "a qube outside AI space answers exactly like one that does not exist". For a hidden project it says that "the hub's services answer about them as about names that do not exist". The two services here belong to Qubes OS and not to the hub, so the words of that second sentence don't cover them. Its intent probably does, because the hub can use them to tell the qube of a hidden project from a name that doesn't exist.

The advisory is [04-LOW in the community folder](../../advisories/04-community-projects/04-LOW-qubes-mcp-qube-name-probes.md). It links the passages of the project that set this boundary, and it has the limits and the fix state.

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
| qubes-notification-daemon | not recorded | 1.1.2-1.fc41 |

The first audit pass ran on the first system and probed with the clock service from a lead only. A second pass ran on the second system and added the hub and the notification service. The results below are from the second system unless a line says otherwise.

## What the runs did

The script that drove the calls was not kept, so the logs name each call and its result but not the command line.

1. From a project lead: call `qubes.GetDate` with five target names. One is a name that no qube has. The others are a qube outside AI space, the hub, a guarded template and the lead of a hidden project.
2. From the hub: the same service, with a stock template in place of the hub.
3. From the hub, from the lead and from a third AI qube: `qubes.Notifications` with the same five kinds of name. The call sent only the version handshake of the notification protocol and then closed, so no notification was sent.
4. Control: `qubes.GetDate` from the third AI qube, which carries the Whonix-Workstation tags. Qubes OS refuses the clock service to such qubes.

The second system ran these probes four times: on unmodified 1.2.0, with the first patch set, with the complete change described below, and on 1.2.0 again. The first patch set is the five tested changes of the audit together. The first system ran step 1 without the qube outside AI space, and the control, on 1.2.0, with the first patch set and on 1.2.0 again.

## Result on qubes-mcp 1.2.0

Exit code of the call, by caller and by kind of target name:

| Caller and service | No such qube | Qube outside AI space | Guarded template, hidden lead | The hub |
|---|---|---|---|---|
| Lead, `qubes.GetDate` | 0 | 0 | 126 | 126 |
| Hub, `qubes.GetDate` | 0 | 126 | 126 | not probed |
| Hub, lead or third AI qube, `qubes.Notifications` | 0 | 126 | 126 | 126 |

The hub also got 126 from the clock service for a stock template of Qubes OS. Some of the lines, with `[...]` for the lines left out:

```text
  lead GetDate -> missing      (no-such-qube): rc=0 out=''
  lead GetDate -> outside      (outside-qube): rc=0 out=''
  lead GetDate -> hub          (mcp-hub): rc=126 out=''
[...]
  hub  GetDate -> missing      (no-such-qube): rc=0 out=''
  hub  GetDate -> outside      (outside-qube): rc=126 out=''
  hub  GetDate -> fedora-tpl   (fedora-44-xfce): rc=126 out=''
[...]
  lead   Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> outside      (outside-qube): rc=126 ver_hex= ver_len=0
```

The first system gave the same results for the lead and the clock service: 0 for the missing name, 126 for the hub, the guarded template and the hidden lead. It did not probe a qube outside AI space.

## Why the answers differ

qrexec turns a target name that no qube has into the keyword `@default`, and the rules that allow these calls for `@default` send them to dom0. An existing name stays a name, and a refusal can apply to it. Rules at the top of the policy file of qubes-mcp refuse both services to a stopped or held caller, whatever the target. For the other callers:

- qubes-mcp has no rule that allows the clock service from AI space. The default policy of Qubes OS allows it for every target but dom0 and runs it in dom0, except from Whonix-Workstation qubes. Rules of qubes-mcp for every service refuse AI space some targets: dom0, the hub, leads, guarded qubes, the qubes of hidden projects, and stopped and held qubes. No such rule covered the ordinary outside qube used in the test, so a lead's clock call for it is allowed like one for a missing name.
- The policy file of qubes-mcp allows a notification from AI space for `@default` and refuses it for every target name.
- The policy file allows the hub both services for `@default`, and the clock service also for the name `dom0`. Rules at the top of the file refuse the hub every call to the qubes of hidden projects and to stopped and held qubes. The other existing qubes that the tests probed reach the last rule of the file, which refuses the hub everything not allowed before.

The notification half is the default behavior of Qubes OS 4.3 for every qube, because its own policy allows the notification service only without a target name. qubes-mcp copies that rule into its policy file, but its design promises more than Qubes OS does.

## The two tested changes

Exit code on the second system, for the existing names that all four runs probed:

| Probe | 1.2.0 | First patch set | Complete change | 1.2.0 again |
|---|---|---|---|---|
| Lead, `qubes.GetDate`, for the hub, a guarded template or a hidden lead | 126 | 0 | 0 | 126 |
| Hub, `qubes.GetDate`, for a qube outside AI space, a guarded template or a hidden lead | 126 | 126 | 0 | 126 |
| Any of the three callers, `qubes.Notifications`, for each existing qube | 126 | 126 | 0 | 126 |
| Control: clock service from the qube with the Whonix-Workstation tags | 126 | 126 | 126 | 126 |

A missing name gave 0 in every column. The hub probed one more name in each run. It was a stock template in three runs, with 126 each time, and the hub itself in the run with the complete change, with 0. The table leaves both out.

The first change comes from the first audit pass. It lets the clock service from AI space through to dom0 before the rules that refuse by target. It closes the probe from leads and leaves the other two open, so it is incomplete. It ran as part of the first patch set, and that run included the nine normal-use checks, which passed.

The complete change comes from the second pass. It adds five rules. One keeps the clock service refused for qubes with the tag `anon-vm`, which Whonix-Workstation qubes carry. Four send the two services to dom0 for every target but dom0 (`@anyvm`), from AI space and from the hub. The new rules stand above the rules that refuse by target, three of which move down. The change removes the four old rules, which allowed the two services only without a target name or refused a notification addressed to a qube.

The second pass kept this change as `complete-change.diff`, a diff of the whole policy file against 1.2.0. That diff also holds the five Whonix rules of the first patch set. The logs don't record the other files of the build that ran it.

The complete change ran live on the second system only, for the probes and for `qmcp check`, which ended GREEN. The nine normal-use checks were not repeated with it.

The complete change is not a finished fix. With it, dom0 no longer refuses a notification that names another qube and handles it like one without a target name. Whether that is wanted is a design choice for the project.

The unit tests of the project show the same thing. All 1874 pass on 1.2.0 and with the first patch set, which also adds policy cases for its own rules. With the first patch set and the policy file of the complete change, the two policy matrix tests fail, each on these four cases:

```text
ai notification addressed to a qube: qubes.Notifications ai-work -> ai-work2: got 'allow target=dom0', want 'deny'
ai notification addressed to a qube: qubes.Notifications ai-work -> personal: got 'allow target=dom0', want 'deny'
ai notification addressed to a qube: qubes.Notifications lead-p01 -> ai-work2: got 'allow target=dom0', want 'deny'
ai notification addressed to a qube: qubes.Notifications lead-p01 -> personal: got 'allow target=dom0', want 'deny'
```

On unmodified 1.2.0 with only `complete-change.diff` applied, four tests fail. That tree has the five Whonix rules but none of the test changes of the first patch set. The two matrix tests fail again, one of them on one more case. The check that every rule decides something lists the clock rule for `anon-vm` and the five Whonix rules. The check that every rule names a known source lists the clock rule. The four logs are in the `offline/` part of the audit-runs folder.

## Policy parser logs

Two logs in `logs/` come from the real qrexec policy parser. It was loaded with the policy files of Qubes OS 4.3 that qubes-mcp keeps for its tests, and with the policy file of qubes-mcp. The logs show the decision for six callers and eleven target names, for the unmodified file and for both changes. They agree with the live results.

They also cover what the live runs didn't: a plain worker as the caller, and the lead of another project, a stopped qube and a held qube as targets. As a caller, a stopped or a held qube is refused both services for every target. For the hub, the clock service is allowed for the literal name `dom0` in all three versions of the file, and the notification service is refused. AI qubes are refused both services for that name.

## Not tested

- The "Denied" notifications that Qubes OS shows for refused calls, and the dom0 journal. The logs captured neither.
- The clock service from a plain worker on a live system.
- How an agent could learn the name of a hidden project. Its label is eight random characters.
- Either change live on its own. The first change ran as part of the first patch set. For the complete change, the logs don't record the other files of the build.

## Names in the logs

The runs were on test systems that other tests share, and the test qubes had lab-specific names there. The logs here use role names. The [README of the audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md#what-the-copy-step-changed) lists every change that the copy step made.

| Name | Role |
|---|---|
| `mcp-hub` | the hub |
| `ai-alpha-lead` | the lead that made the calls |
| `outside-qube` | a qube outside AI space |
| `tpl-guarded` | a guarded template in AI space |
| `fedora-44-xfce` | a stock template of Qubes OS, not renamed |
| `no-such-qube` | a name that no qube has |

The lead of the hidden project has the random label that dom0 picked, so its name differs between the two systems. `mcp-control` in a log heading and in the policy parser logs is the default name that qubes-mcp gives the hub. The other names in the policy parser logs are those of the test fleet of qubes-mcp.

## Files

The six excerpts in this table are cut from full run logs in the [audit-runs folder](../alex-schose__qubes-mcp__audit-runs/README.md).

| Excerpt | Cut from | Lines |
|---|---|---|
| `logs/host-a-before.txt` | `host-a/04-before.txt` | 1-2, 27-33 |
| `logs/host-a-after.txt` | `host-a/05-after-and-normal-use.txt` | 1-3, 24-30 |
| `logs/host-a-reverted.txt` | `host-a/06-reverted.txt` | 1-3, 28-34 |
| `logs/host-b-before.txt` | `host-b/02-before.txt` | 1-2, 32-63 |
| `logs/host-b-after-first-patch-set.txt` | `host-b/03-after-first-patch-set-and-normal-use.txt` | 1-3, 29-60 |
| `logs/host-b-reverted.txt` | `host-b/05-reverted.txt` | 1-3, 33-64 |

To check an excerpt, print the listed lines of the full log and compare, in this folder:

```sh
sed -n '1,2p;32,63p' ../alex-schose__qubes-mcp__audit-runs/host-b/02-before.txt | cmp - logs/host-b-before.txt
```

- `logs/host-b-after-complete-change.txt`: the whole log of the run with the complete change. It is the same file as `host-b/04-after-complete-probe-change.txt` in the audit-runs folder.
- `logs/policy-parser-unmodified-and-first-patch-set.txt` and `logs/policy-parser-complete-change.txt`: the policy parser logs. The second starts with the diff it tested.
- `patch-tested/complete-change.diff`: the complete change, as the second pass kept it. It is a diff of the whole policy file against 1.2.0 and also holds the five rule lines of the Whonix finding.
- `patch-tested/first-change-incomplete.diff`: the first change, with its changes to the policy tests of the project. It is incomplete, as shown above.
- `harness/test_poc_getdate_oracle.py` and the three `harness-*.txt` outputs: an offline test of the first pass for the clock service from AI space. It fails on 1.2.0 and passes after the first change. The outputs don't name the tree of that run. The second pass got the same result with the first patch set.

Both diffs were written for the tests and are not reviewed by the project.

Models used: finding, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2 and Claude Fable 5.1, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
