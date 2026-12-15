# Kind and priority of QubesOS/qubes-issues#11418 and its fix PR QubesOS/qubes-core-admin#1041

Both carry `[sec:low]` today. A maintainer's review argues the effect is mostly usability. Please judge the kind (`sec` or `bug`) and the priority (`low`, `mid`, `high`) skeptically, under the Qubes OS threat model, and give the reason. Rules: kind follows demonstrated impact only (attacker, what they control, boundary crossed, precondition, what was shown); support status, rarity or opt-in lower the priority, never the kind; an issue and its PR share the tag; on qubes-issues `low` maps to `P: minor`.

## The bug

The tags of a running qube change when dom0 changes its template, while the qube still runs its old template. Tag-based qrexec policy changes with them, before the deferred template change applies at the next start.

Qubes OS 4.4 lets dom0 (the administrator) change the template of a running app qube or named disposable; the qube keeps running the old template, `active_template` keeps the old one, and the new template applies at the next start. Qubes OS 4.3 refuses the change while the qube runs. The Whonix and Kicksecure add-ons set tags (`anon-vm`, `sdwdate-gui-client`) from the template. On the first template change of a running qube their handler runs before core-admin records `active_template`, so the tags follow the new template at once.

## What was shown live (Qubes OS 4.4.1 development, qubes-core-dom0 4.4.1-1.96, Whonix add-on 4.4.0, Kicksecure add-on 4.3.2)

- Running Whonix-Workstation switched to a Fedora template: `anon-vm` and `sdwdate-gui-client` are removed at once. The qube, still running Whonix, could read the dom0 clock with `qubes.GetDate`, which the Whonix policy denies. `qubes.OpenURL` and `qubes.OpenInVM` to another app qube evaluate to `ask` (a dom0 confirmation prompt) instead of the Whonix policy's deny.
- Running Fedora qube switched to Whonix-Workstation: it gains `anon-vm` and `sdwdate-gui-client` at once; the old Fedora system could call `sdwdate-gui.ConnectCheck` on sys-whonix and was refused `qubes.GetDate`.
- Running Fedora qube switched to a template with the `kicksecure` feature: it gains `sdwdate-gui-client` at once and could call `sdwdate-gui.ConnectCheck` on sys-whonix.
- Unit-level only (scratch check, real add-on handlers): a running Kicksecure qube switched to Whonix-Workstation already has `sdwdate-gui-client` and gains `anon-vm` at once.
- The test showed no Tor bypass, no IP address leak and no code execution. Only dom0 can change the template.

## The PR's security grounds (as posted)

"a compromised qube can then call qrexec services that dom0 refused before the change."

## The maintainer's answer (ben-grande, review of 2026-12-15T17:02Z)

"Well, yes, it can call, and it would be able to call on the next boot also." ... "What I don't like is that this change is not deferred for the next boot is mostly usability, some policy denied popups will appear."

## Author's proposed judgement: `[bug:low]`

The early access is the access the administrator's own change grants the qube from its next start; the tests showed earlier access to these services and no further loss of confidentiality or isolation. Users see policy denials and prompts in the old system until it shuts down. It needs a 4.4 development system and a template change while the qube runs, between templates that differ in their Whonix or Kicksecure features; a Whonix 17 to 18 upgrade keeps the tags. A `gui-events-max-delay` feature left behind after switching back is functional only, and switching a running Whonix-Gateway was not tested.

Question: is `bug:low` right, or does any part meet the `sec` bar? The titles the retitle would set are in the two title files (title only; the bodies stay as they are, since the maintainer quoted the PR body).

## Decision (after COUNCIL/REV-1041-BEN-kind round 1)

`[bug:low]` for QubesOS/qubes-issues#11418 and QubesOS/qubes-core-admin#1041. All three judges from other families chose it: GPT 6.3 Astra ("the demonstrated clock read and service access establish no further security impact under the Qubes threat model"), Gemini 4 Neon ("changing an app qube's template is a trusted dom0 action whose policy changes apply on next boot anyway"; low because it is "a transient usability edge case limited to unreleased Qubes OS 4.4") and Gemini 4 Carbon (it "neither alters `netvm` or `default_dispvm` nor opens any unconfirmed cross-qube boundary"; temporary denials and prompts that self-correct at shutdown). No maintainer label is undercut: the PR has no labels, and #11418's `P: default` came from the Bug report template at filing, not from a maintainer; no security label exists. Relabelling to `P: minor` is the maintainers' call.

Consequences: #11418 gets the new title "Whonix and Kicksecure tags follow a running qube's new template at once [bug:low]" and an in-place edit of two sentences, so the body makes no security claim (D6 row 10). #1041 gets only the tag in its title, and only while its head is still 452403495fdd; its body stays, because ben-grande quoted it in review 6355605085 (D3.8).
