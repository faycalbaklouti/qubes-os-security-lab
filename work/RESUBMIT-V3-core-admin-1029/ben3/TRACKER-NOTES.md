# Tracker notes from the #1044 revision (17 Dec 2026), not submitted

## Running templates take part in both default_netvm loops (also on main)

`Qubes.on_property_pre_set_default_netvm()` and `on_property_set_default_netvm()` (qubes/app.py) visit every qube
with `hasattr(vm, "netvm") and vm.property_is_default("netvm")`. A TemplateVM's `netvm` has `default=None`
(qubes/vm/templatevm.py:60-68), so its netvm never follows default_netvm, but it still matches that test.

- On main, `on_property_pre_set_netvm()` runs the stopped-target check for it: with a running template whose netvm
  is at its default, `qubes-prefs default_netvm <a stopped net qube>` is refused with `QubesVMNotStartedError`
  for the template, although its netvm stays None. (Read from the code, not run.)
- In the set loop the template gets `oldvalue=<old default_netvm>`, which isn't its own old value (None);
  `on_property_reset_netvm()` then fires `property-set:netvm` with newvalue None. On main that only reloads the old
  net qube's connected IPs; with #1044's move it also calls `detach_network()`, which returns when the template's
  libvirt XML has no interface (shown on perf3bm for fedora-44-xfce in run F).
- A narrower selection (only qubes whose default follows default_netvm) would change which qubes both loops visit;
  it is its own change, not part of #1044. No user report found; non-security, so it stays here.

## The draft's loop break, as a user sees it (run F, draft arm)

On the draft package, a libvirt error for one qube ends `on_property_set_default_netvm()` with a `libvirtError`,
which qubesd's Admin API treats as an unhandled exception (no QubesException reply), and `app.save()` doesn't run:
qubesd holds the new default_netvm while qubes.xml keeps the old one until the next save. The revision avoids it by
catching the error per qube. Recorded here because it explains the exit code and message the arms show.
