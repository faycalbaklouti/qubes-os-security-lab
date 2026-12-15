# Advisory 20, live verdicts (13 December 2026)

Every sub-finding was run on stock Qubes OS 4.3.2 packages (`qubes-core-qrexec-4.3.15-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, template `fedora-44-xfce` with `qubes-core-qrexec-4.3.15-1.fc44`) in a private nested lab. KSM was on at the lab host; nothing here depends on timing or memory accounting. Until now these findings had only been shown with the policy parser in pytest and a fuzzer.

| Finding | Verdict | Security claim | Where it goes |
|---|---|---|---|
| H02-01 part A: the relay is told to reach the qube the caller named | Confirmed live, on one system and across two systems | Yes, in opt-in RemoteVM setups | PR for qubes-issues#10914, queued |
| H02-01 part B: a dom0 service sees the relay as the source of a RemoteVM's call | Confirmed live as a bug | No, downgraded | Tracker only, patch in `patches/` |
| H02-03: `@dispvm:...` in the source column never matches | Confirmed live | No, downgraded | Tracker; user report qubes-issues#11017 exists, maintainers chose a warning |
| H02-04 (a): a `@dispvm:uuid:` deny does not stop a call to `@dispvm` | Confirmed live | No, downgraded | Tracker only |
| H02-04 (b): an ask prompt offers targets that a deny rule above excludes | Two of three shapes confirmed live, one is not a bug | No, downgraded | Tracker only |

## H02-01 part A: confirmed, security

What happens. For a RemoteVM target, dom0 answers with the relay qube and a transport service named `TRANSPORT_RPC+<target>+<service>`. `<target>` is the target the caller asked for, not the one the policy resolved. After an `ask` prompt or an `allow target=` redirect the two differ.

Shown live on stock packages (logs in `proof/.../logs/arm1-stock/`):

- Rule `allow target=a20-drop-remote`, caller names `a20-vault-remote`: dom0 logs "allowed to a20-drop-remote", the relay is called with `a20-vault-remote`, the service runs in `a20-vault`.
- Stock rule `qubes.Filecopy * @anyvm @anyvm ask`, caller runs `qvm-copy-to-vm a20-vault-remote file`, the user types `a20-drop-remote` in the real dom0 prompt: the file lands in `a20-vault`.
- The same across two Qubes OS systems with the documented `qubesair.SSHProxy` script over SSH: the user picks `air-drop`, the file lands in `air-vault` on the second system.
- With a default target (`qvm-copy file`, or `@default allow target=`) the relay gets `@default` and the call fails. That is qubes-issues#10914, filed by marmarek in June 2026 and still open.

Threat-model placement.

- Attacker: a compromised qube that the policy lets reach a RemoteVM through an `ask` rule or a `target=` redirect. It only has to name another RemoteVM as the target of its call.
- Affected configuration: RemoteVM is set up (opt-in, not present in a default install), one relay qube serves two or more RemoteVMs, and the other system accepts the calling qube for more than one of them. The stock `ask` rules for `qubes.Filecopy`, `qubes.OpenInVM` and `qubes.OpenURL` are enough on the local side.
- Boundary that breaks: the choice made in dom0, by the user in the trusted prompt or by the policy's `target=`, does not decide which remote qube gets the call. The calling qube does.
- Limits seen live: a RemoteVM behind a different relay is not reachable this way (the relay has no QubesDB entry for it), an explicit deny for the named RemoteVM still denies, and when the other system refuses the caller for that qube the call fails there.

Proposed tag: `[sec:low]`. The break was demonstrated end to end, so `sec` holds. Low because the feature is opt-in and still has open functional bugs (#10913, #10914, #10916, #10917), and because it needs a second system that accepts the caller for several qubes. A judge may see `mid`: the stock policy is enough on the local side, and the trusted prompt is a core Qubes guarantee.

## H02-01 part B: confirmed bug, no security claim

A call relayed for a RemoteVM (`qrexec-client-vm --source-qube=<RemoteVM> dom0 <service>`) is checked against the policy as the RemoteVM, but the dom0 service then runs with `QREXEC_REMOTE_DOMAIN` set to the relay. For a qube target the name is right (`policy_source=` is sent); for dom0 the line is missing.

Live: `test.WhoAmI` in dom0 printed `source-seen=a20-relay`; the same call to a qube printed `source-seen=a20-work-remote`.

No boundary break was shown. The relay already speaks for its RemoteVMs by design (qrexec docs, "the relay could misrepresent the origin of a request"), and the dom0 services a RemoteVM can reach under the stock policy act on the caller's own records. One was tried live, `qubes.NotifyUpdates`: see `logs/arm1-stock/part-b-impact.txt`. Downgraded to a correctness bug, `[bug:low]`. Nobody reported it, so it stays in the tracker with its two-line patch.

## H02-03: confirmed behaviour, no security claim

`@dispvm:<template>` and `@dispvm:@tag:<tag>` are accepted in the source column by the parser and by `qubes-policy-lint` (exit code 0, no warning), and never match a caller. Live: a deny rule written that way did not stop a named disposable or an unnamed one (`disp8545`) based on that template; an allow rule written that way refused the call; the same deny with the disposable's literal name worked.

A user reported the allow side as qubes-issues#11017 ("@dispvm:<template> policy not working", open). marmarek answered there that `@dispvm` is not meant for the source field, and that the fix is a warning, with the policy editor rejecting it; ben-grande agreed. So the earlier tracker patch, which made these tokens match, goes against the maintainers' decision and should not be sent.

No shipped policy uses these tokens as a source. A deny written this way is skipped without any message, which is a trap for whoever writes the rule, not a break of a boundary Qubes sets up. Downgraded to `[bug:low]`. Because a user reported it, a small warn-on-load patch may go out as a PR for #11017 once qubes-core-qrexec has review capacity; this lane did not write it and did not claim the issue.

## H02-04: confirmed in part, no security claim

(a) A deny rule whose target is `@dispvm:uuid:<uuid of the template>` stops a call to `@dispvm:<name>` but not a call to `@dispvm`, even when that template is the caller's default. Live: the `@dispvm` call ran in `disp7246`; the same rule by name denied it. No tool writes `@dispvm:uuid:` rules, and nobody reported it. `[bug:low]`, tracker only.

(b) Targets offered by an ask rule that sits below a deny rule:

- deny `@dispvm:a20-dvm`, then ask: direct calls to `@dispvm:a20-dvm` and to `@dispvm` are denied, yet the prompt offers "Disposable VM (a20-dvm)". Picked in the real prompt, the call ran in a new disposable (`disp2961`). Confirmed.
- deny `dom0`, then ask rules that include `@adminvm`: a direct call to dom0 is denied, yet the prompt offers `dom0`. Picked in the real prompt, the service ran in dom0. Confirmed.
- deny `@dispvm`, then ask: the prompt offers `@dispvm:a20-dvm`. This matches how the engine treats direct calls (a rule for `@dispvm` matches only a request for `@dispvm`), so it is not a bug.

The calling qube cannot choose the denied target; the user has to pick it in dom0. No attacker-controlled break, so this is a prompt-content bug, `[bug:low]`, tracker only. It fits what marmarek wrote on qubes-issues#11367: the prompt should list the targets the policy allows.

## What changes in the tracker

Advisory 20 keeps its place in "outside threat model, worth fixing" as an opt-in item. Proposed edits are in `tracker-proposed/advisory-20-update.md`: live evidence replaces "shown in unit tests", the H02-03 patch is withdrawn in favour of the maintainers' warning, and the combined patch is replaced by the single fix for part A.
