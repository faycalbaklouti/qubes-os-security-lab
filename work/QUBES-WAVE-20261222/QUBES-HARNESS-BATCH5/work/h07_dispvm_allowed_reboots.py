#!/usr/bin/env python3
import sys, types, lxml.etree

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.exc
    import qubes.vm.dispvm

    if not hasattr(qubes.vm.dispvm.DispVM, "allowed_reboots"):
        print(f"[{label}] NOT_AFFECTED: DispVM has no 'allowed_reboots' property in this tree")
        return

    class FakeApp(qubes.events.Emitter):
        def __init__(self):
            super().__init__()
            self.events_enabled = False
            self.default_allowed_reboots = 0

    class DummyTemplate(qubes.PropertyHolder):
        name = qubes.property("name")
        qid = qubes.property("qid", type=int)
        allowed_reboots = qubes.property("allowed_reboots", load_stage=4, type=int, default=0, clone=True)
        def __init__(self, app, **kwargs):
            super().__init__(None, **kwargs)
            self.app = app

    class TestDispVM(qubes.PropertyHolder):
        auto_cleanup = qubes.vm.dispvm.DispVM.auto_cleanup
        allowed_reboots = qubes.vm.dispvm.DispVM.allowed_reboots
        def __init__(self, app, xml, template=None, **kwargs):
            self.app = app
            super().__init__(xml, **kwargs)
            if xml is None and template is not None:
                proplist = [
                    prop.__name__
                    for prop in template.property_list()
                    if prop.clone and prop.__name__ not in ["template"]
                ]
                self_props = [
                    prop.__name__
                    for prop in self.property_list()
                    if self.property_is_default(prop)
                ]
                self.clone_properties(template, set(proplist).intersection(self_props))

    app = FakeApp()
    tmpl = DummyTemplate(app, name="dvm-tmpl", qid=1, allowed_reboots=3)
    assert qubes.vm.dispvm.DispVM.allowed_reboots.clone is True

    disp_direct = TestDispVM(app, None, auto_cleanup=True)
    direct_rejected = False
    try:
        disp_direct.allowed_reboots = 3
    except qubes.exc.QubesPropertyValueError as exc:
        direct_rejected = True
        print(f"[{label}] control direct setattr(auto_cleanup=True, allowed_reboots=3) -> QubesPropertyValueError: {exc}")
    assert direct_rejected

    disp = TestDispVM(app, None, template=tmpl, auto_cleanup=True)
    print(f"[{label}] cloned DispVM(auto_cleanup=True) from template(allowed_reboots=3): auto_cleanup={disp.auto_cleanup}, allowed_reboots={disp.allowed_reboots}, is_default={disp.property_is_default('allowed_reboots')}")
    assert disp.auto_cleanup is True
    assert disp.allowed_reboots == 3
    assert disp.property_is_default("allowed_reboots") is False

    domain_el = lxml.etree.Element("domain")
    props_el = lxml.etree.SubElement(domain_el, "properties")
    for el in disp.xml_properties():
        props_el.append(el)
    xml_str = lxml.etree.tostring(domain_el, encoding="unicode")
    print(f"[{label}] serialized qubes.xml snippet: {xml_str.strip()}")
    assert 'name="auto_cleanup"' in xml_str and 'name="allowed_reboots"' in xml_str

    reload_failed = False
    reloaded = TestDispVM(app, domain_el)
    reloaded.load_properties(load_stage=2)
    try:
        reloaded.load_properties(load_stage=4)
    except qubes.exc.QubesPropertyValueError as exc:
        reload_failed = True
        print(f"[{label}] reload load_properties(load_stage=4) CRASHED with QubesPropertyValueError: {exc}")
    assert reload_failed
    print(f"[{label}] PASS: reproduced DispVM allowed_reboots clone bypass & qubes.xml reload crash")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
