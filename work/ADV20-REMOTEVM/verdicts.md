# Advisory 20 (RemoteVM and `@dispvm` policy findings): live verdicts

Until now, findings H02-01, H02-03 and H02-04 of [advisory 20](/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) had only been shown with the policy parser in unit tests and a fuzzer. On 13 December 2026 each one was run on a live Qubes OS 4.3.2 system with official packages (`qubes-core-qrexec-4.3.15-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, template `fedora-44-xfce`). The systems were nested under QEMU/KVM with KSM on at the host; nothing here depends on timing or memory accounting.

One finding is a security problem in opt-in RemoteVM setups and has a fix. The others are real bugs with no demonstrated security impact. None affects a default install.

| Finding | Live result | Security claim | Next step |
|---|---|---|---|
| H02-01 part A: the relay qube is told to reach the qube the caller named | confirmed, on one system and across two | yes, `[sec:low]` proposed, opt-in RemoteVM setups only | fix for QubesOS/qubes-issues#10914, proof in [`../QubesOS__qubes-core-qrexec__remotevm-transport-target/`](proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md) |
| H02-01 part B: a dom0 service sees the relay as the source of a RemoteVM's call | confirmed | no | stays here, with a patch |
| H02-03: `@dispvm:...` in the source column never matches | confirmed | no | QubesOS/qubes-issues#11017 is the user's report; the maintainers chose a warning |
| H02-04 (a): a deny for `@dispvm:uuid:<uuid>` does not stop a call to `@dispvm` | confirmed | no | stays here |
| H02-04 (b): the ask prompt offers a target that a deny rule above excludes | confirmed for two rule shapes, not a bug for the third | no | one shape is covered by the open upstream pull request qubes-core-qrexec#250; the other stays here |

Finding H02-02 (the GuiVM prompt) was closed as intended behaviour by the maintainer on 11 December and was not tested again.

## H02-01 part A: confirmed, security problem in RemoteVM setups

A compromised qube that may reach a RemoteVM through an `ask` rule or an `allow target=` redirect can name another RemoteVM behind the same relay qube, and the call goes there. The user's choice in the dom0 prompt and the policy's `target=` do not decide. The stock `ask` rules for `qubes.Filecopy`, `qubes.OpenInVM` and `qubes.OpenURL` are enough on the calling system.

Who is affected: only systems where RemoteVM was set up by hand, where one relay qube serves two or more RemoteVMs, and where the other system accepts the caller for more than one of them. On the receiving system an `ask` rule does not work for a remote caller today (QubesOS/qubes-issues#10913), so the prompt on the calling system is the only place where a person confirms such a call.

Am I affected? In dom0:

```
qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM
```

No output means no RemoteVM exists and nothing here applies.

Until the fix is installed: add an explicit `deny` rule on the calling system for each RemoteVM a qube must not reach (a deny for the named target is honoured), and on the receiving system allow each remote caller only for the qubes it may reach. Both were checked live. After installing the fix, `rerun-kit/repro-run.sh` in the proof folder prints `RESULT: PASS`.

## H02-01 part B: a dom0 service sees the relay as the source

A call relayed for a RemoteVM (`qrexec-client-vm --source-qube=<RemoteVM> dom0 <service>`) is checked against the policy as the RemoteVM. The dom0 service then runs with `QREXEC_REMOTE_DOMAIN` set to the relay qube. For a qube target the name is right.

Live ([`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/remotevm-cases-official.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/remotevm-cases-official.txt), cases B1 and B2): the test service printed `source-seen=a20-work-remote` in a qube and `source-seen=a20-relay` in dom0.

No boundary break was found. By design the relay already speaks for the RemoteVMs behind it. On the test system the installed policy lets a RemoteVM reach nine dom0 services, all through stock rules ([`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-impact.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-impact.txt)). Two were tried:

- `qubes.NotifyUpdates` set `updates-available` on the relay qube's template. That flag only marks the template as having updates.
- `qubes.ReceiveUpdates` accepts only the UpdateVM, by name. With the relay's name it refused the call ("Domain a20-relay not allowed to send dom0 updates"). When the relay qube was made the UpdateVM for the test, the call passed that check and reached the unpacker ([`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-updatevm.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-updatevm.txt), [`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dom0-qrexec-log-for-relay.tail.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dom0-qrexec-log-for-relay.tail.txt)). A RemoteVM then gets what the UpdateVM has: it can offer packages, and dom0 takes only correctly signed ones. A relay qube that is also the UpdateVM is not a setup anyone documents.

Verdict: a correctness bug, `[bug:low]`. Nobody has reported it, so it is not sent upstream as its own item. Patch with a unit test: [`proof/advisory-20-remotevm-dispvm-live-verdicts/patches/remotevm-dom0-policy-source-main.patch`](proof/advisory-20-remotevm-dispvm-live-verdicts/patches/remotevm-dom0-policy-source-main.patch) (on `main` at `af105736920a`; `qrexec-daemon` already handles `policy_source=` for dom0 targets).

## H02-03: `@dispvm:...` in the source column never matches

`@dispvm:<template>` and `@dispvm:@tag:<tag>` are accepted in the source column by the parser, and `qubes-policy-lint` exits 0 without a warning. They never match a caller. Live ([`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt)):

| Rule | Caller | Result |
|---|---|---|
| `@dispvm:a20-dvm @anyvm deny`, then `@anyvm a20-vault allow` | named disposable `a20-disp1` based on `a20-dvm` | allowed |
| the same | unnamed disposable `disp584` started from `a20-dvm` | allowed |
| `@dispvm:@tag:adv20-dvm-tag @anyvm deny`, then allow | `a20-disp1` | allowed |
| `@dispvm:a20-dvm @default allow target=a20-vault` | `a20-disp1` | refused, "no matching rule found" |
| control: `a20-disp1 @anyvm deny`, then allow | `a20-disp1` | refused |

The refused allow rule is what a user reported as qubes-issues#11017. marmarek answered there that `@dispvm` is not meant for the source field and that the fix is a warning, with the policy editor rejecting it. So the earlier patch in this tracker, which made these tokens match disposables, goes against that decision and is withdrawn.

Verdict: `[bug:low]`. No shipped policy uses these tokens as a source. A deny written this way is skipped without a message, which misleads the person who writes the rule; it does not break a boundary that Qubes sets up.

## H02-04: `@dispvm` targets in deny rules

(a) A deny rule whose target is `@dispvm:uuid:<uuid of the template>` stops a call to `@dispvm:<name>` and does not stop a call to `@dispvm`, even when that template is the caller's default. Live: the call to `@dispvm` ran in a new disposable (`disp2254`); the same deny written with the template's name refused it. No tool writes `@dispvm:uuid:` rules. `[bug:low]`.

(b) Which targets an ask rule offers when a deny rule sits above it:

| Rules | Direct call | Offered in the prompt | Verdict |
|---|---|---|---|
| deny `@dispvm:a20-dvm`, then `@anyvm ask` | to `@dispvm:a20-dvm` and to `@dispvm`: refused | "Disposable VM (a20-dvm)" | bug |
| deny `dom0`, then `@adminvm ask` and `@anyvm ask` | to `dom0`: refused | `dom0` | bug |
| deny `@dispvm`, then `@anyvm ask` | to `@dispvm`: refused | "Disposable VM (a20-dvm)" | not a bug: a rule for `@dispvm` matches only a request for `@dispvm` |

For the two bug rows the denied target was picked in the real dom0 prompt and the call ran: in a new disposable (`disp2879`) and in dom0 ([`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dispvm-template.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dispvm-template.txt), [`proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dom0.txt`](proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dom0.txt)).

![dom0 prompt offering the denied disposable template](proof/advisory-20-remotevm-dispvm-live-verdicts/screenshots/ask-offers-denied-dispvm-template.png)

The calling qube cannot choose the denied target; the user has to pick it in dom0. So no attacker controls the outcome. `[bug:low]`.

The first row is already being fixed upstream by another contributor: QubesOS/qubes-core-qrexec#250 (open since October 2026, for the user report QubesOS/qubes-issues#9657) changes `collect_targets_for_ask()` so that a deny for the caller's default disposable template is no longer undone by `@dispvm`. Nothing is sent from here for that row. The `dom0` row and item (a) are not touched by that pull request.

## Files

| Path | Content |
|---|---|
| `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/remotevm-cases-official.txt` | RemoteVM cases on the official package, including B1 and B2 |
| `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-impact.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-updatevm.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dom0-qrexec-log-for-relay.tail.txt` | what dom0 services do with the relay's name |
| `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt` | H02-03 and H02-04 cases that need no prompt, and the targets each ask rule offers |
| `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-*.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/screenshots/` | the two prompt runs, whole dom0 screen |
| `proof/advisory-20-remotevm-dispvm-live-verdicts/patches/remotevm-dom0-policy-source-main.patch` | fix for part B, not sent upstream |
| `proof/advisory-20-remotevm-dispvm-live-verdicts/setup/` | policy file and scripts used |
