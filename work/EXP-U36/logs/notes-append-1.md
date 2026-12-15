
## Findings so far (17:50Z), all live in lab u36 (nested, KSM on at L0), qubesd = main e4f81ba169bc

F01 (candidate sec:low, QubesOS/qubes-core-admin-addon-whonix, main cc2b3689 = 4.4.0):
  the first template change on a RUNNING qube flips the Whonix tags at once, although qubesd keeps the old template as
  active_template. Cause: the add-on's property-set:template handler (registered on LocalVM) runs before AppVM's own
  handler (template_changed) records the old template in active_template, so check_with_template() answers for the new
  template; the add-on does not listen to property-set:active_template. Intent says otherwise (add-on commit d37c4d1
  "Query active template instead of deferred one").
  Live (logs/w1_whonix.py.log): W2 running anon-whonix, template -> fedora-44-xfce: tags anon-vm and sdwdate-gui-client
  removed at once while /etc/os-release and /qubes-base-template are still Whonix; qubes.GetDate goes from
  "Request refused" to answering 2026-12-14T17:28:24+00:00; qubes.OpenURL/OpenInVM to a non-Whonix qube go from deny to
  ask. W1 the other way: a running Fedora qube gets anon-vm at once (whonix.NewStatus and sdwdate-gui.Connect to
  sys-whonix become allowed).
  A second change does not show it (active_template is already explicit): logs/d1_appvm.py.log S2b.
  Kicksecure add-on (a889f19) has the same handler pattern (tag sdwdate-gui-client only).
  Duplicate check 17:35Z: no open or closed PR/issue about it (add-on PR list, org search for active_template and
  "deferred template": logs/gh-search-dup-whonix-tags.json). Our own open PR on that repo: #32 (anon-timezone).
  Planned fix: add "property-set:active_template" to the handler's events in the add-on (one line).

F02 (non-security, QubesOS/qubes-core-admin main e4f81ba1/a9419362, tracker note only):
  a disposable requested while its disposable template RUNS with a deferred template change gets the template's
  active_template (a TemplateVM) copied by DispVM.__init__ -> clone_properties (no setter). Start fails
  (AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'), cleanup fails
  (... no attribute 'get_feat_preload'), the dispNNNN stays in qubes.xml with
  <property name="active_template">fedora-44-xfce</property>, and after the next qubesd restart qubesd does not start:
  qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True.
  Live: logs/d3_dvm_running.py.log, logs/d3b_leftover.py.log (5 failed starts of qubesd.service), logs/d3c_recover.log
  (manual repair: delete the property line, qubesd starts).
  Upstream tests (qubes/tests/integ/dispvm.py test_000..004) create the disposables before the deferral, never after.
  Planned fix: clone=False on both active_template properties (appvm.py, dispvm.py).

O1 (non-security): "active" feature lookup follows only the qube's own active_template. A running named disposable
  whose halted disposable template got a new template reports the new template's features
  (logs/d2_disp.py.log B1: root debian, cwt template-name fedora-44-xfce).
O2 (known area, tracker advisory 04 / R4.3 behaviour): a named disposable keeps the features and tags it copied from
  its first disposable template after its template is changed (d2 A3).
