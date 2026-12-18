# qubes-mcp: agents can test which qube names exist without a dialog

A compromised agent in qubes-mcp 1.2.0 can test whether a qube with a guessed name exists, and a wrong guess raises no dialog. The agent can sit in the hub, in a project lead or in another qube of AI space, and it controls only the qrexec calls of its own qube. For two ordinary services, the exit code of a call can depend on whether its target name exists. The boundary is a promise of the README. For qubes outside AI space, "[a qube outside AI space answers exactly like one that does not exist][readme-invisible]". For a hidden project, "[the hub's services answer about them as about names that do not exist][readme-hidden]". The two services here are Qubes OS services, not the hub's, so the words of that second sentence don't cover them. Its intent probably does, because the hub can use them to tell the qube of a hidden project from a name that doesn't exist. The probes were shown on bare-metal Qubes OS 4.3.2 with the default policy file of qubes-mcp 1.2.0, from the hub, from a lead and from a third qube in AI space.

Which names an agent can tell apart depends on the caller and the service. The table below shows what the tests distinguished.

Only the existence of a name leaks, and only for names the agent can guess. The label of a hidden project is eight random characters, which makes guessing impractical. An agent that has learned such a name can confirm it.

This matters to an operator whose qube names reveal something, such as a client or a project.

Rating: low, in both audit passes and in the review.

[qubes-mcp](https://github.com/alex-schose/qubes-mcp) is a third-party project. It is not part of Qubes OS, and this page is not a Qubes Security Bulletin. The audit covered version 1.2.0, tag `v1.2.0`, commit `9bf3b7d`.

## What was measured

Exit code of the call on the second test system, by caller and by kind of target name:

| Caller and service | No such qube | Qube outside AI space | Guarded template, hidden lead | The hub |
|---|---|---|---|---|
| Lead, `qubes.GetDate` | 0 | 0 | 126 | 126 |
| Hub, `qubes.GetDate` | 0 | 126 | 126 | not probed |
| Hub, lead or third AI qube, `qubes.Notifications` | 0 | 126 | 126 | 126 |

The hub also got 126 from the clock service for a stock template of Qubes OS. In the run with the complete change, described below, the hub probed its own name in place of that template.

So a lead can tell the hub, guarded qubes and hidden qubes from names that don't exist, but not the ordinary outside qube tested here. With the notification service every caller can tell every tested kind of existing qube from a missing name, and so can the hub with the clock service.

The policy parser logs in the proof folder add two details. As a caller, a stopped or a held qube is refused both services. And the hub's clock call is allowed for the literal name `dom0`.

## What limits it

Every call in the table that revealed an existing name was refused, with exit code 126. Qubes OS reports a refused call with a "Denied" notification unless the rule says otherwise, and none of these rules does. The project's README notes that [the dom0 journal keeps every qrexec call][readme-journal]. So probing should not be silent for names that exist. The test logs captured neither the notifications nor the journal.

The notification half is the default behavior of Qubes OS 4.3 for every qube. qubes-mcp copies that rule into its policy file, but its design promises more than Qubes OS does.

The README lists [the ways in which the hub can still learn whether a name exists][readme-channels]:

- a create that collides inside the name prefix reserved for AI space,
- the outcome of a proposal that the operator accepted,
- the dialog services, where a missing name costs a dialog,
- the names of disposable templates, which Qubes OS itself gives away.

These two services are not on that list. Version 0.9.9 of the project closed an earlier existence check over every qube of the system, and its changelog calls the rule that did so "[a security boundary, not tidiness][changelog-099]".

## Am I affected?

The finding was shown with qubes-mcp 1.2.0 and the policy file that its installer writes. The installer prints the version in its first lines (`==> preflight passed: qubes-mcp 1.2.0, ...` in the test logs), and [`qmcp version`][cli-version] prints it later. `qmcp check` has a `policy file:` line that says whether the installed file is the one the installer rendered.

The logs record the results but not the commands. The test called the two services from a lead and from the hub, with a made-up target name and with the names of existing qubes, and compared the exit codes. A qube with the Whonix-Workstation tags is no place for the clock check, because Qubes OS refuses it the clock service for every target.

## Workaround

A change of the policy file was tested live and closed all three probes. It is an unreviewed test change, and it alters what dom0 does with a notification that names another qube. The project's own policy tests fail with it, so it is no workaround. No other workaround was tested.

Until the project changes this, assume that an agent can confirm a qube name that it can guess.

## How to check a fix

With a fix, a call to an existing name and a call to a missing name end with the same exit code. That has to hold for each row of the table above. The rows are the clock service from a lead, the clock service from the hub, and the notification service from each caller. The first test change passed for one of these and failed for the others.

The notification probe of the test sent the four-byte version handshake of the notification protocol and then closed the call. The exact client invocation was not kept.

With the complete change tested in this audit, every probe exited with 0. These are five of its lines, with `[...]` for the lines left out. The third line is the hub probing its own name:

```text
  GetDate -> missing      (no-such-qube): lead_rc=0 hub_rc=0
  GetDate -> outside      (outside-qube): lead_rc=0 hub_rc=0
  GetDate -> hub          (mcp-hub): lead_rc=0 hub_rc=0
[...]
  hub    Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> outside      (outside-qube): rc=0 ver_hex=00000100 ver_len=4
```

## Fix state

On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0. This audit reported it on 17 December 2026 as [alex-schose/qubes-mcp#4](https://github.com/alex-schose/qubes-mcp/issues/4), and there is no reply yet.

The audit tested two changes of the policy file. Both are kept in the proof folder as unreviewed diffs.

The first one lets the clock service from AI space through to dom0 before the rules that refuse by target. Its live runs used the first patch set, this change together with the four others of the audit. It closes only the clock-service probe from AI space. After it, the hub still got 126 from the clock service for every existing qube it probed, and so did every caller of the notification service. The first audit pass reported it as the fix. The second pass showed that it is incomplete.

The complete one does the same for both services and for the hub, for every target but dom0. The second pass kept it as a diff of the whole policy file against 1.2.0, and that diff also holds the five Whonix rules of the first patch set. Every probe then exited with 0 on the second test system, the clock service stayed refused for a qube with the Whonix-Workstation tags, and `qmcp check` ended GREEN. It is not a finished fix. It changes what happens to a notification that names another qube: dom0 no longer refuses it and handles it like one without a target name.

The project's unit tests show that. They ran twice with this change, as the [audit-runs README](../../proofs/alex-schose__qubes-mcp__audit-runs/README.md) records. The first run used the first patch set with the policy file replaced by this change. There the two policy matrix tests fail, each on the four cases that expect the refusal, and the other 1872 pass. The second run applied only the kept diff to unmodified 1.2.0, so it had the five Whonix rules but none of the test adjustments of the first patch set. Four tests fail there: the same two, the check that every rule of the file decides something, and the check that every rule names a known source. The other 1870 pass.

## Evidence

Unmodified qubes-mcp 1.2.0 on the second test system. `outside-qube` is a qube outside AI space. `mcp-hub` is the hub. The third existing name is a stock template.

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

The [proof folder](../../proofs/alex-schose__qubes-mcp__qube-name-probes/README.md) documents every probe, the runs with both changes and after their removal, and the policy parser logs. It also lists the versions and what was not tested.

[readme-invisible]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L96-L99
[readme-channels]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L98-L105
[readme-hidden]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L38-L40
[readme-journal]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L289-L291
[changelog-099]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md?plain=1#L3182-L3193
[cli-version]: https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/cli.py#L1147

Models used: finding, verification and tested patch by Gemini 4 Neon, review by Claude Opus 5.5, unit-test runs by Claude Fable 5.2 and Claude Fable 5.1, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
