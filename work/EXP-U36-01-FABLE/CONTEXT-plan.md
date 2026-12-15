# Context for the plan (facts, not text to be posted)

Checkouts you can read on this host (fresh clones of upstream, 14 Dec 2026):
- `/srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin` at `main` a9419362d5b9 (one uncommitted change in `qubes/tests/vm/appvm.py`: the new assertion in `defer_tpl()`)
- `/srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin-addon-whonix` at `main` cc2b3689c8e0
- `/srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin-addon-kicksecure` at `main` a889f1999fff

## 1. Mechanism on `main`

`qubes/__init__.py:230-281`, `property.__set__`: fire `property-pre-set:<name>`, store the value (`_property_init`, line 267), fire `property-set:<name>`.

`qubes/events.py:170-243`: a post event runs the classes in reversed MRO order (base classes first); inside one class, class handlers run before extension handlers. `qubes/ext/__init__.py:90-100`: an extension handler is registered on `qubes.vm.LocalVM` unless it names a class. So for `property-set:template` on an `AppVM`, the add-ons' handlers (on `LocalVM`) run before `AppVM.on_property_set_template`.

`qubes/vm/appvm.py:61-76` (the only place that sets `active_template` to the old template):

```python
def template_changed(vm, oldvalue=None, newvalue=None):
    if oldvalue == newvalue:
        return
    if not vm.is_halted():
        if vm.property_is_default("active_template"):
            vm.active_template = oldvalue
        elif newvalue == vm.active_template:
            del vm.active_template
        return
    template_changed_update_storage_tree(vm)
```

It is called from `AppVM.on_property_set_template` (`appvm.py:204-209`) and from `DispVM.on_property_set_template` (`dispvm.py:941-960`, only when `auto_cleanup` is off). `active_template` defaults to `lambda self: self.template` (`appvm.py:124-130`, `dispvm.py:280-286`).

So during the first `property-set:template` of a running qube, `active_template` is still default and already returns the new template.

`DispVM.on_property_pre_set_template` (`dispvm.py:920-939`) refuses the change for a running disposable with `auto_cleanup`. `DVMTemplateMixin.__on_pre_property_set_template` (`mix/dvmtemplate.py:475-493`) returns in every branch. No other `property-pre-set:template` handler exists in core-admin or in the 204 repositories of the audit checkout.

The add-ons (`qubeswhonix/__init__.py:277-287`, `qubeskicksecure/__init__.py:68-77`):

```python
    @qubes.ext.handler(
        "property-set:template",
        "property-reset:active_template",
    )
    def on_property_set_template(self, vm, event, name, newvalue=None, oldvalue=None):
        self.apply_tags_and_features(vm)
```

`apply_tags_and_features()` uses `vm.features.check_with_template(...)`, which follows `active_template` (`qubes/features.py:193-200`). For a Whonix-Workstation template it adds the tags `anon-vm` and `sdwdate-gui-client` and sets the feature `gui-events-max-delay=100` if unset; otherwise it removes the two tags (the feature stays).

`release4.3`: `AppVM.on_property_pre_set_template` raises `QubesVMNotHaltedError` for a running qube, so 4.3 is not affected.

## 2. Maintainers on this code (QubesOS/qubes-core-admin#870, review thread on `qubes/vm/appvm.py`)

- marmarek, https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4243553793: "I mean the other way: `template` changed while the qube is running, but `active_template` remaining at default. While it would be nice to recover fully from such situation, maybe for now it's enough to ensure `active_template` is set before `template`? In that case, unfortunate crash would at most mean non-default `active_template` with value still equal to `template`."
- ben-grande, discussion_r4247641187: "I don't find a good place to write this. Placting it at `qubes.property` right after `instance._proprety_init(self, value)` seems wrong. Writing a temporary internal attribute on `property-pre-set:template` might do the job, but then to use it, `property-set:template` would have to work."
- marmarek, discussion_r4247854531: "There is no `await` between setting the template attribute itself (`instance._proprety_init(self, value)`) and setting active_template value, so it should be still okay if nobody calls app.save() in between (you either have both saved, or none)."
- The add-on changes that read `active_template` (QubesOS/qubes-core-admin-addon-whonix#31, QubesOS/qubes-core-admin-addon-kicksecure#3, both by ben-grande, merged 16 Oct 2026) say "Untested." in their descriptions.

## 3. Reproduction in the repository's fixtures, unmodified `main` a9419362

`defer_tpl()` with a handler registered on `qubes.vm.LocalVM` that records `vm.active_template` on `property-set:template` (Fedora 41 container, Python 3.13.9, pytest 8.3.4, `./run-tests`):

```
FAILED qubes/tests/vm/appvm.py::TC_90_AppVM::test_003_template_change_running
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_007_template_change
E   First differing element 0:
E   <Temp... name='test-inst-template-alt' ...>
E   <Temp... name='test-inst-template' ...>
```

Without the new assertion the three modules pass on `main` (57 passed).

## 4. Earlier live observations (other lanes, Qubes OS 4.4.1 development, core-dom0 4.4.1-1.96, Whonix add-on 4.4.0-1.4)

A Gemini model ran these commands and GPT 6.3 Astra reviewed the logs; this lane repeats them on its own system before anything is sent, so treat them as leads.

- Running `anon-whonix`, `qvm-prefs anon-whonix template fedora-44-xfce`: `active_template` stays `whonix-workstation-18`, the guest still reports `/qubes-base-template = whonix-workstation-18`, the tags `anon-vm` and `sdwdate-gui-client` are gone at once. Inside the qube, `qrexec-client-vm @default qubes.GetDate` goes from `Request refused` to printing dom0's time (`90-default.policy:34` denies `qubes.GetDate` to `@tag:anon-vm`). `qubes.OpenURL` and `qubes.OpenInVM` to a non-Whonix qube go from deny (`80-whonix.policy:38,43`) to ask.
- Running Fedora qube, template set to `whonix-workstation-18`: guest still Fedora, the tags `anon-vm` and `sdwdate-gui-client` appear at once, `qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck` goes from `Request refused` to answering `y`, and `gui-events-max-delay=100` stays after the change is reverted.
- A second change while running (the property is then set) restores the right tags.
- Not shown: any Tor bypass, IP disclosure, gateway control or code execution.

## 5. Sketch of option A (to judge the shape; the patch comes after this round)

```python
# qubes/vm/appvm.py
def defer_template_change(vm, oldvalue=None, newvalue=None):
    """
    If qube is running, keep the template in use as ``active_template``
    before the template property changes, so handlers of the change can
    already query it.
    """
    if oldvalue == newvalue or vm.is_halted():
        return
    if vm.property_is_default("active_template"):
        vm.active_template = oldvalue


def template_changed(vm, oldvalue=None, newvalue=None):
    ...
    if not vm.is_halted():
        if newvalue == vm.active_template:
            del vm.active_template
        return
    template_changed_update_storage_tree(vm)

class AppVM(...):
    @qubes.events.handler("property-pre-set:template")
    def on_property_pre_set_template(
        self, event, name, newvalue, oldvalue=None
    ):
        """Defer template change of running VM"""  # pylint: disable=unused-argument
        defer_template_change(self, oldvalue=oldvalue, newvalue=newvalue)

# qubes/vm/dispvm.py, end of the existing DispVM.on_property_pre_set_template
        qubes.vm.appvm.defer_template_change(
            self, oldvalue=oldvalue, newvalue=newvalue
        )
```

The reset branch stays in `property-set:template` on purpose: resetting `active_template` in the pre-set phase would make its default return the deferred template while the handlers of `property-reset:active_template` run.

Test, in `defer_tpl()` around the three existing template changes of a running qube:

```python
    active_seen = []

    def ext_handler(vm, _event, **_kwargs):
        active_seen.append(vm.active_template.name)

    with (
        mock.patch.object(qube, "get_power_state") as mock_power,
        # Extensions register their handlers on LocalVM.
        mock.patch.dict(
            qubes.vm.LocalVM.__handlers__,
            {"property-set:template": {ext_handler}},
        ),
    ):
        ...  # existing changes and assertions
        self.assertEqual(active_seen, [template_orig.name] * 3)
```

## 6. Kind and priority as reviewed: `[sec:low]`

Attacker: code in an already running qube, which controls only its own qrexec requests. Boundary: dom0's tag-based qrexec policy for that qube. Precondition: Qubes OS 4.4 development, and an administrator changing the template of a running qube between a Whonix and a non-Whonix template (a rare, deliberate action). Shown: calls the policy refused before the change are answered after it, while the guest is unchanged.
