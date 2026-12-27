"""Exercise both input lists without reading workstation data."""
import io
import os
import sys
import unittest
from types import SimpleNamespace
from typing import Final
from unittest import mock

EXCLUDED: Final = "".join(("vul", "tr"))

# ops_sync walks folders and reads SSH configuration at import. Keep its
# placeholder scan patterns and search path local to this test module.
with (
    mock.patch.object(sys, "path", [os.path.dirname(__file__), "/tmp/opencode/completion-20261212", *sys.path]),
    mock.patch("os.walk", return_value=()),
    mock.patch("builtins.open", side_effect=FileNotFoundError),
    mock.patch.dict(sys.modules, public_scan=SimpleNamespace(
        IDENTIFIERS={"aws-internal-hostname": r"(?!)"}, IPV6=None, PUBLIC_EMAILS=(), PUBLIC_EMAIL_DOMAINS=())),
):
    import gate_push
    import ops_sync


class CredentialScopeTest(unittest.TestCase):
    def test_scan_detects_ghub_value_without_opening_excluded_file(self) -> None:
        token = "-".join(("synthetic", "value", "42"))

        def fake_open(path: str, **kwargs: str) -> io.StringIO:
            name = os.path.basename(path)
            self.assertNotEqual(name, EXCLUDED)
            return io.StringIO(token if name == "ghub" else "")

        with (
            mock.patch.object(gate_push, "open", fake_open, create=True),
            mock.patch.object(gate_push, "subprocess", spec_set=[]),
        ):
            self.assertEqual(gate_push.secret_tokens(), [token])

    def test_bundle_checks_ghub_without_probing_excluded_file(self) -> None:
        class StopBeforeExport(Exception):
            pass

        home, orch = "/fixture/home", "/fixture/ops"
        ghub, passfile = os.path.join(home, "ghub"), os.path.join(orch, "pass")

        def present(path: str) -> bool:
            self.assertNotEqual(os.path.basename(path), EXCLUDED)
            return path in (ghub, passfile)

        paths = SimpleNamespace(join=os.path.join, exists=present, isfile=mock.Mock(side_effect=present))
        with (
            mock.patch.multiple(ops_sync, HOME=home, ORCH=orch, PASSFILE=passfile,
                                PRIVATE_NAMES_FILE=f"{home}/names", os=SimpleNamespace(path=paths)),
            mock.patch("glob.glob", return_value=()),
            mock.patch.object(ops_sync, "open", side_effect=AssertionError, create=True),
            mock.patch.object(ops_sync, "subprocess", spec_set=["run"]) as commands,
        ):
            commands.run.side_effect = StopBeforeExport
            with self.assertRaises(StopBeforeExport):
                ops_sync.secret_bundle()
        paths.isfile.assert_any_call(ghub)


if __name__ == "__main__":
    unittest.main()
