# EXP-U36 Finding 02: Spawning or background-refilling a disposable from a running disposable template with a deferred template change clones `active_template` (`TemplateVM`) into `DispVM` and prevents `qubesd` from starting on restart (`[bug:mid]`, tracker-only)

## Summary

On `QubesOS/qubes-core-admin` `main` (`e4f81ba169bc` / `a9419362d5b9`), neither `AppVM.active_template` (`qubes/vm/appvm.py:124`) nor `DispVM.active_template` (`qubes/vm/dispvm.py:280`) sets `clone=False`. When a disposable template (`AppVM` with `template_for_dispvms=True`, such as `default-dvm`) is running and has a pending deferred template change (`active_template` explicitly set to a `TemplateVM`, e.g. `fedora-44-xfce`), creating any new `DispVM` from it calls `self.clone_properties(template, ...)` (`qubes/vm/dispvm.py:425-439`), which bypasses `_setter_template` via `_property_init` and copies the `TemplateVM` into `dispNNNN.active_template`.

Two paths trigger this live:
1. **Direct disposable request (`logs/d3_dvm_running.py.log`, `logs/d3b_leftover.py.log`):** Requesting `qvm-run --dispvm=test-dvm ...` fails in `DispVM.start()` (`qubes/vm/dispvm.py:1199`: `AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'`), fails again in error-cleanup `_delete_domain() -> _preload_cleanup()` (`dispvm.py:1144`: `AttributeError: 'TemplateVM' object has no attribute 'get_feat_preload'`), and leaves `dispNNNN` persisted in `/var/lib/qubes/qubes.xml` with `<property name="active_template">fedora-44-xfce</property>`.
2. **Automatic background preload refill triggered by any `@dispvm` caller (`logs/p1_preload_main.py.log` step `4b`):** On stock R4.4 (`preload-dispvm-max=1` on `dom0` by default), consuming the single waiting preload succeeds (`disp5964`, `rc=0`), and `use_preload()` automatically fires `domain-preload-dispvm-used` in the background, creating `disp6451` and silently writing `<property name="active_template">fedora-44-xfce</property>` into `qubes.xml`. Note that under shipped `90-default.policy:52,135` (`qubes.OpenURL * @anyvm @dispvm allow`, `qubes.VMExecGUI * @anyvm @dispvm allow`), any untrusted AppVM can consume a waiting preload without a user prompt once an administrator has deferred a template change on a running disposable template.

On the next `qubesd` restart or host reboot (`logs/d3b_leftover.py.log`), `Qubes.load()` calls `load_properties()` -> `DispVM._setter_template` (`dispvm.py:88`), raising `qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True`. `qubesd.service` fails all 5 systemd restart attempts and stays dead until an administrator manually edits `/var/lib/qubes/qubes.xml` (`logs/d3c_recover.log`).

## Threat-model classification

- **Non-security reliability / availability bug (`bug:mid`, `tracker-only` under the 12–14 Dec `qubes-devel` and non-security submission rules):** No confidentiality or integrity boundary is crossed, and triggering the `qubes.xml` corruption requires a disposable template to be running with a deferred template change. Upstream's integration tests (`qubes/tests/integ/dispvm.py:1353-1457`) missed this because they create all test disposables *before* deferring the disposable template's `template` change.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE`, `GITHUB-SNAPSHOT/INDEX.json`, and upstream `QubesOS/qubes-core-admin` PRs/issues (`#870`, `#919`): no existing issue or PR covers cloning `active_template` into `DispVM`. (`qubes-core-admin-client` commit "Skip clone of active_template" only updated client-side `qvm-clone`, not `qubesd`'s `DispVM.__init__` `clone_properties`.)

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Scripts and traces: `poc/d3_dvm_running.py`, `poc/d3_dvm_running.py.log`, `poc/d3b_leftover.py`, `poc/d3b_leftover.py.log`, `poc/d3c_recover.sh`, `poc/d3c_recover.log`, and `logs/p1_preload_main.py.log` (`4b`).
- Fix specification: `patch/PATCH-SPEC.md`.
