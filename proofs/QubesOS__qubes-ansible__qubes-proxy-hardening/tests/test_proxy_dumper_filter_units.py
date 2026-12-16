import sys
import time
from unittest.mock import MagicMock

_qubesadmin = MagicMock()
sys.modules.setdefault("qubesadmin", _qubesadmin)
sys.modules.setdefault("qubesadmin.events", MagicMock())
sys.modules.setdefault("qubesadmin.events.utils", MagicMock())
sys.modules.setdefault("qubesadmin.exc", _qubesadmin.exc)

import yaml
from ansible.parsing.dataloader import DataLoader
from ansible.template import Templar
from ansible.utils.unsafe_proxy import AnsibleUnsafeText, wrap_var
from ansible_collections.qubesos.security.plugins.strategy import qubes_proxy


def test_host_vars_dump_preserves_ansible_unsafe(tmp_path):
    host = MagicMock()
    host.name = "work"
    iterator = MagicMock()
    iterator._play.hosts = [host]
    loader = DataLoader()
    iterator._variable_manager._loader = loader
    iterator._variable_manager._get_magic_variables.return_value = {}
    iterator._variable_manager.get_vars.return_value = {
        "untrusted_val": wrap_var("{{ lookup('pipe', 'echo EVALUATED') }}")
    }

    ex = qubes_proxy.QubesPlayExecutor(iterator, MagicMock(), {})
    ex.temp_dir = tmp_path
    ex._add_host_vars()

    dumped = (tmp_path / "host_vars" / "work.yaml").read_text()
    reloaded = DataLoader().load(dumped)
    assert isinstance(reloaded["untrusted_val"], AnsibleUnsafeText)
    templar = Templar(loader=DataLoader(), variables=reloaded)
    assert (
        templar.template("{{ untrusted_val }}")
        == "{{ lookup('pipe', 'echo EVALUATED') }}"
    )


def test_filter_control_chars_strips_cr_bs_bel_and_runs_linear():
    raw = (
        b"hello\rFAKE\b\b\a\x1b]0;TITLE\x07\x1b[0;32mGREEN\x1b[0m\tOK\n"
        + b"A" * 300_000
    )
    t0 = time.monotonic()
    cleaned = qubes_proxy.filter_control_chars(raw)
    elapsed = time.monotonic() - t0
    assert b"\r" not in cleaned
    assert b"\b" not in cleaned
    assert b"\a" not in cleaned
    assert b"\x1b]0;" not in cleaned
    assert b"\x1b[0;32mGREEN\x1b[0m\tOK\n" in cleaned
    assert elapsed < 0.5
