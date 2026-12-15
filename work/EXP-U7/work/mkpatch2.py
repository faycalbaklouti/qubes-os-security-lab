#!/usr/bin/python3
"""Apply the finding-02 fix to a qubes-core-admin tree (main or release4.3)."""
import sys

tree, branch = sys.argv[1], sys.argv[2]


def sub(s, old, new, count=1):
    assert s.count(old) == count, (old, s.count(old))
    return s.replace(old, new)


# ---- qubes/vm/dispvm.py
p = tree + "/qubes/vm/dispvm.py"
s = open(p).read()
ignored = ['"deferred-netvm-original"', '"internal"', '"preload-dispvm"']
if branch == "main":
    ignored.insert(1, '"ephemeral-storage"')
s = sub(
    s,
    '    "xid",\n]\n',
    '    "xid",\n]\n\n'
    "# Feature prefixes that a disposable does not share with its template.\n"
    "PRELOAD_OUTDATED_IGNORED_FEATURES = (\n"
    + "".join("    %s,\n" % i for i in ignored)
    + ")\n",
)
old = """        appvm_props = appvm.property_dict()
        props = self.property_dict()
        differed_props = [
            k
            for k in props.keys() & appvm_props.keys()
            if k not in PRELOAD_OUTDATED_IGNORED_PROPERTIES
            and getattr(self, k, None) != getattr(appvm, k, None)
        ]
"""
new = """        differed_features = sorted(
            k
            for k in self.features.keys() | appvm.features.keys()
            if not k.startswith(PRELOAD_OUTDATED_IGNORED_FEATURES)
            and self.features.get(k) != appvm.features.get(k)
        )
        if differed_features:
            differed["features"] = differed_features
            return differed

        appvm_props = appvm.property_dict()
        props = self.property_dict()
        differed_props = [
            k
            for k in props.keys() & appvm_props.keys()
            if k not in PRELOAD_OUTDATED_IGNORED_PROPERTIES
            and getattr(self, k, None) != getattr(appvm, k, None)
        ]
        # Inherited only if set on the template, else it is the template.
        default_dispvm = appvm
        if not appvm.property_is_default("default_dispvm"):
            default_dispvm = appvm.default_dispvm
        if self.default_dispvm != default_dispvm:
            differed_props.append("default_dispvm")
"""
s = sub(s, old, new)
open(p, "w").write(s)

# ---- qubes/vm/mix/dvmtemplate.py
p = tree + "/qubes/vm/mix/dvmtemplate.py"
s = open(p).read()
old = """        if name not in qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_PROPERTIES:
            self.refresh_outdated_preload(delay=30)

"""
new = old + '''    @qubes.events.handler("domain-feature-set:*", "domain-feature-delete:*")
    def on_dvmtemplate_feature_changed(
        self, _event, feature, **_kwargs
    ) -> None:
        """
        Refresh preloaded disposables if feature affects the disposable.
        """
        if not getattr(self, "template_for_dispvms"):
            return
        if not feature.startswith(
            qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_FEATURES
        ):
            self.refresh_outdated_preload(delay=30)

'''
s = sub(s, old, new)
open(p, "w").write(s)

# ---- qubes/tests/vm/dispvm.py
p = tree + "/qubes/tests/vm/dispvm.py"
s = open(p).read()
old = """            self.assertEqual(
                sorted(dispvm.is_preload_outdated()["properties"]),
                sorted(["netvm", "dns", "visible_netmask"]),
            )
"""
new = old + """            del self.appvm.netvm

            self.assertFalse(dispvm.is_preload_outdated())
            self.appvm.features["service.test"] = True
            self.assertEqual(
                dispvm.is_preload_outdated(), {"features": ["service.test"]}
            )
            del self.appvm.features["service.test"]
            self.appvm.features["preload-dispvm-delay"] = "1"
            self.assertFalse(dispvm.is_preload_outdated())

            self.appvm_alt.template_for_dispvms = True
            self.appvm.default_dispvm = self.appvm_alt
            self.assertEqual(
                dispvm.is_preload_outdated(),
                {"properties": ["default_dispvm"]},
            )
            del self.appvm.default_dispvm
            self.assertFalse(dispvm.is_preload_outdated())
"""
s = sub(s, old, new)
open(p, "w").write(s)
