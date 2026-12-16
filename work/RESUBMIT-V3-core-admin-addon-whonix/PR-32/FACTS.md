# FACTS: QubesOS/qubes-core-admin-addon-whonix#32

Title (unchanged): Enable anon-timezone for Whonix qubes by default [bug:mid]
Kind: bug (privacy), not security: maintainers labelled the user report QubesOS/qubes-issues#11308 `privacy`; only code already running inside the Whonix qube can read the value, nothing reaches remote parties. No security grounds paragraph.

## Symptom

Applications in Whonix qubes can read dom0's timezone from QubesDB (`qubesdb-read /qubes-timezone`), although Whonix keeps its clock in UTC. Reported by a user in QubesOS/qubes-issues#11308: `qvm-features <whonix qube> anon-timezone` is unset on a default install.

## Who is affected, when

Every Qubes-Whonix user whose dom0 is not set to UTC: Whonix-Workstation and Whonix-Gateway qubes, their disposables and StandaloneVMs.

## Cause

core-admin omits `/qubes-timezone` when the `anon-timezone` feature is set on the qube or its template (`create_qdb_entries()` reads it with `features.check_with_template("anon-timezone", False)`; added in core-admin v4.3.15). Nothing sets that feature for Whonix. On QubesOS/qubes-issues#8381 adrelanos (Whonix) wrote that a change in this add-on is probably needed; marmarek said it can't be a global default because most users want local time.

## The change (one commit, qubeswhonix/__init__.py, +18 lines)

- New static helper `set_anon_timezone(vm)`: on a local, non-Kicksecure qube without a template (TemplateVM, StandaloneVM), set `anon-timezone` to True if it isn't set yet.
- Called from `apply_tags_and_features()` in the Whonix-Gateway and Whonix-Workstation branches (domain-add, domain-load at qubesd start, template change), and from the `domain-feature-set:whonix-ws` / `whonix-gw` handlers (a new template advertising itself from its post-install hook).
- The helper repeats the LocalVM and Kicksecure checks because the feature-set handlers don't have them.

## Why this design

- Only template-less qubes get the feature. App qubes and disposables inherit it through `check_with_template()`. Switching an app qube to a Fedora template removes the inherited default, so that qube gets dom0's timezone again; a per-qube feature would have stayed behind.
- Existing installs get it at the next qubesd start (domain-load), so no template hook has to run again.
- A value the user already set is kept: `qvm-features <template> anon-timezone ''` opts out, the same "only if unset" rule as `gui-events-max-delay`.
- Kicksecure qubes are skipped, as the rest of this extension does.
- Note for readers: `qvm-features <app qube> anon-timezone` still prints nothing on an app qube, because the value is on its template.

## Verification

The repository has no unit tests; CI runs pylint and the package builds. pylint 10.00/10 and `black -l80 --check` clean on the PR head (tree a19caf6a).

End to end, 16 Dec, nested Qubes OS 4.3.2 dom0 (qubes-core-dom0 4.3.53, Xen 4.19.6), dom0 timezone set to America/New_York. `main` needs qubes-core-dom0 >= 4.4.1, which 4.3.2 doesn't ship, so the test compared the shipped add-on 4.3.7 RPM with a 4.3.7 RPM plus this PR's diff (it applies unchanged). Throwaway qubes: a clone of whonix-workstation-18 as template, an app qube, a disposable template, a StandaloneVM.

Results (stock 4.3.7 -> with the patch):
- Template after `systemctl restart qubesd`: anon-timezone unset -> 1.
- Fresh-install path (template flags removed, `qubes.PostInstall` run in it, no qubesd restart): whonix-ws comes back but anon-timezone stays unset -> anon-timezone=1.
- In the app qube, `qubesdb-read /qubes-timezone; echo qdb-rc=$?`: `America/New_York` / `qdb-rc=0` -> `Failed to read /qubes-timezone` / `qdb-rc=2`.
- With the patch: disposable qdb-rc=2; StandaloneVM created from the template has its own anon-timezone=1 and qdb-rc=2.
- Regression checks with the patch: app qube switched to fedora-44-xfce reads America/New_York again (local time shown), back on the Whonix template qdb-rc=2; `qvm-features <template> anon-timezone ''` survives a qubesd restart and the app qube gets the timezone again; a template-less qube with kicksecure=1 doesn't get the feature.
- Whonix-Gateway, earlier run on 13 Dec with the same RPM: gateway template clone got anon-timezone=1, its app qube read qdb-rc=2, Tor bootstrapped to 100%.
- Stock RPM restored afterwards, rpm -V clean.

Decisive verbatim lines for the folds:

Before (stock 4.3.7):
```
[r32-ws:user]$ qubesdb-read /qubes-timezone; echo qdb-rc=$?; date
America/New_York
qdb-rc=0
```
After (4.3.7 + this PR), after `qubes.PostInstall` in the template, qubesd not restarted:
```
r32-wst: anon-timezone=[1] whonix-ws=[1] kicksecure=[]
[r32-ws:user]$ qubesdb-read /qubes-timezone; echo qdb-rc=$?; date
Failed to read /qubes-timezone
qdb-rc=2
```
Lint on the PR head:
```
$ PYTHONPATH=test-packages python3 -m pylint qubeswhonix
Your code has been rated at 10.00/10
$ black -l80 --check qubeswhonix
1 file would be left unchanged.
```

Untested: `qvm-template install` of a downloaded Whonix template (the run used `qubes.PostInstall`, the step it runs after unpacking); the `main` build on Qubes OS 4.4.

Proof link (full logs, commands, hashes): PROOF_URL

## Body structure required

Visible: what goes wrong for the user, what the change does, why only template-less qubes. Then `<details><summary><strong>Testing and verification</strong></summary>` with three to five plain sentences (where it ran, the 4.3.7 scope, before/after, regression checks, untested scope, proof link). Then plain `<details>` folds with the decisive lines above (before, after, lint). Then `Fixes QubesOS/qubes-issues#11308` as the last line. The lane adds the AI disclosure sentence after it; the writer doesn't write one.

## Limits

- Tested on Qubes OS 4.3.2 with the add-on 4.3.7 RPM plus this patch; `main` needs `qubes-core-dom0 >= 4.4.1`, which 4.3.2 doesn't ship. The patch applies unchanged to both.

## References

Fixes QubesOS/qubes-issues#11308. Background: QubesOS/qubes-issues#8381.
