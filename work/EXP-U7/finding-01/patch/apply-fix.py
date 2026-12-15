#!/usr/bin/python3
"""Apply the finding-01 fix to a qubes-core-admin tree (main or release4.3)."""
import sys

tree, branch = sys.argv[1], sys.argv[2]

p = tree + "/qubes/api/misc.py"
s = open(p).read()
old_cls = 'class QubesMiscAPI(qubes.api.AbstractQubesAPI):\n    SOCKNAME = "/var/run/qubesd.misc.sock"\n'
new_cls = (
    "# A template announces about a hundred entries; a qube can write any\n"
    "# number of them into its QubesDB.\n"
    "MAX_FEATURES_REQUEST = 1024\n\n\n" + old_cls
)
assert s.count(old_cls) == 1
s = s.replace(old_cls, new_cls)
old = "        keys = self.src.untrusted_qdb.list(prefix)\n"
assert s.count(old) == 1
if branch == "main":
    new = old + (
        "        self.enforce(\n"
        "            len(keys) <= MAX_FEATURES_REQUEST,\n"
        '            reason="Too many requested features",\n'
        "        )\n"
    )
else:
    new = old + "        self.enforce(len(keys) <= MAX_FEATURES_REQUEST)\n"
s = s.replace(old, new)
open(p, "w").write(s)

p = tree + "/qubes/tests/api_misc.py"
s = open(p).read()
exc = "ProtocolError" if branch == "main" else "PermissionDenied"
anchor = "    def test_010_notify_tools(self):\n"
assert s.count(anchor) == 1
test = '''    def test_004_features_request_too_many(self):
        qdb_entries = {
            "/features-request/supported-rpc.test.%d" % i: b"1"
            for i in range(qubes.api.misc.MAX_FEATURES_REQUEST + 1)
        }
        self.configure_qdb(qdb_entries)
        with self.assertRaises(qubes.exc.EXCNAME):
            self.call_mgmt_func(b"qubes.FeaturesRequest")
        self.assertEqual(self.app.mock_calls, [])
        self.assertEqual(
            self.src.mock_calls,
            [mock.call.untrusted_qdb.list("/features-request/")],
        )

    def test_005_features_request_max(self):
        qdb_entries = {
            "/features-request/supported-rpc.test.%d" % i: b"1"
            for i in range(qubes.api.misc.MAX_FEATURES_REQUEST)
        }
        self.configure_qdb(qdb_entries)
        response = self.call_mgmt_func(b"qubes.FeaturesRequest")
        self.assertIsNone(response)
        self.assertEqual(self.app.mock_calls, [mock.call.save()])

'''.replace("EXCNAME", exc)
s = s.replace(anchor, test + anchor)
open(p, "w").write(s)
