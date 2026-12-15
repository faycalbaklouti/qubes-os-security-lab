import importlib.machinery
import importlib.util
import os
import pathlib
import sys
from unittest.mock import MagicMock

import pytest

_qubesadmin = MagicMock()


class _FakeQubesVMNotStartedError(Exception):
    pass


class _FakeQubesVMNotFoundError(KeyError):
    pass


_qubesadmin.exc.QubesVMNotStartedError = _FakeQubesVMNotStartedError
_qubesadmin.exc.QubesVMNotFoundError = _FakeQubesVMNotFoundError
sys.modules.setdefault("qubesadmin", _qubesadmin)
sys.modules.setdefault("qubesadmin.events", MagicMock())
sys.modules.setdefault("qubesadmin.events.utils", MagicMock())
sys.modules.setdefault("qubesadmin.exc", _qubesadmin.exc)

from ansible_collections.qubesos.security.plugins.strategy import qubes_proxy


def _load_manage_policies():
    repo_root = pathlib.Path(qubes_proxy.__file__).resolve().parents[5]
    script_path = repo_root / "qubes-rpc" / "qubes-ansible-manage-policies"
    loader = importlib.machinery.SourceFileLoader(
        "qubes_ansible_manage_policies", str(script_path)
    )
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def _make_executor(host_name, domains, mgmt_dvm=None):
    host = MagicMock()
    host.name = host_name
    iterator = MagicMock()
    iterator._play.hosts = [host]
    iterator._variable_manager._loader = MagicMock()
    app = MagicMock()
    app.domains = domains
    created_vms = []

    def _add_new_vm(cls, template, label, name):
        vm = MagicMock()
        vm.name = name
        vm.klass = cls
        vm.template = template
        vm.features = {}
        vm.netvm = "default"
        vm.auto_cleanup = False
        vm.is_running.return_value = False
        domains[name] = vm
        created_vms.append(vm)
        return vm

    app.add_new_vm.side_effect = _add_new_vm
    qubes_proxy.qubesadmin.Qubes.return_value = app
    ex = qubes_proxy.QubesPlayExecutor(iterator, MagicMock(), {})
    ex.vm = domains[host_name]
    ex.vm.management_dispvm = mgmt_dvm
    return ex, created_vms


def test_never_reuses_preexisting_disp_mgmt_domain():
    mgmt_dvm = MagicMock()
    mgmt_dvm.label = "black"
    target = MagicMock()
    target.name = "vault"
    planted = MagicMock()
    planted.name = "disp-mgmt-vault"
    planted.klass = "AppVM"
    planted.is_running.return_value = True
    domains = {"vault": target, "disp-mgmt-vault": planted}

    ex, created = _make_executor("vault", domains, mgmt_dvm)
    dispvm = ex._start_mgmt_disp_vm()

    assert dispvm is not planted
    assert len(created) == 1
    assert dispvm.klass == "DispVM"
    assert dispvm.features["internal"] is True
    assert dispvm.netvm is None
    assert dispvm.auto_cleanup is True
    assert len(dispvm.name) <= 31
    assert dispvm.name != "disp-mgmt-vault"


def test_shared_21char_prefix_hosts_get_distinct_dispvms():
    mgmt_dvm = MagicMock()
    mgmt_dvm.label = "black"
    h1 = "shared-twentyone-pref-a"
    h2 = "shared-twentyone-pref-b"
    t1 = MagicMock(name=h1)
    t2 = MagicMock(name=h2)
    domains = {h1: t1, h2: t2}

    ex1, _ = _make_executor(h1, domains, mgmt_dvm)
    ex2, _ = _make_executor(h2, domains, mgmt_dvm)

    assert ex1.dispvm_mgmt_name != ex2.dispvm_mgmt_name
    assert len(ex1.dispvm_mgmt_name) <= 31
    assert len(ex2.dispvm_mgmt_name) <= 31


def test_manage_policies_rejects_appvm_even_from_dom0(monkeypatch, tmp_path):
    mod = _load_manage_policies()
    pol_file = tmp_path / "30-qubes-ansible.policy"
    monkeypatch.setattr(mod, "QUBES_ANSIBLE_POLICY_FILE", str(pol_file))

    planted = MagicMock()
    planted.klass = "AppVM"
    planted.features = {"internal": "1"}
    planted.netvm = None
    planted.tags = set()
    target = MagicMock()

    fake_app = MagicMock()
    fake_app.domains = {"disp-mgmt-vault": planted, "vault": target}
    monkeypatch.setattr(
        mod.qubesadmin, "Qubes", lambda: fake_app, raising=False
    )
    monkeypatch.setenv("QREXEC_REMOTE_DOMAIN", "dom0")
    monkeypatch.setenv("QREXEC_REQUESTED_TARGET", "vault")
    monkeypatch.setenv(
        "QREXEC_SERVICE_FULL_NAME",
        "ansible.CreateManagementPolicies+disp-mgmt-vault",
    )
    argv = ["qubes-ansible-manage-policies", "disp-mgmt-vault"]
    monkeypatch.setattr(mod.sys, "argv", argv)

    with pytest.raises(SystemExit) as excinfo:
        mod.main(argv)
    assert excinfo.value.code != 0
    assert not pol_file.exists()


def test_manage_policies_allows_valid_internal_offline_dispvm(
    monkeypatch, tmp_path
):
    mod = _load_manage_policies()
    pol_file = tmp_path / "30-qubes-ansible.policy"
    monkeypatch.setattr(mod, "QUBES_ANSIBLE_POLICY_FILE", str(pol_file))

    valid_disp = MagicMock()
    valid_disp.klass = "DispVM"
    valid_disp.features = {"internal": "1"}
    valid_disp.netvm = None
    valid_disp.tags = set()
    target = MagicMock()

    fake_app = MagicMock()
    fake_app.domains = {"disp-mgmt-vault-1a2b3c4d": valid_disp, "vault": target}
    monkeypatch.setattr(
        mod.qubesadmin, "Qubes", lambda: fake_app, raising=False
    )
    monkeypatch.setenv("QREXEC_REMOTE_DOMAIN", "dom0")
    monkeypatch.setenv("QREXEC_REQUESTED_TARGET", "vault")
    monkeypatch.setenv(
        "QREXEC_SERVICE_FULL_NAME",
        "ansible.CreateManagementPolicies+disp-mgmt-vault-1a2b3c4d",
    )
    argv = ["qubes-ansible-manage-policies", "disp-mgmt-vault-1a2b3c4d"]
    monkeypatch.setattr(mod.sys, "argv", argv)

    mod.main(argv)
    assert "disp-mgmt-vault-1a2b3c4d vault allow" in pol_file.read_text()

    del fake_app.domains["disp-mgmt-vault-1a2b3c4d"]
    monkeypatch.setenv(
        "QREXEC_SERVICE_FULL_NAME",
        "ansible.RemoveManagementPolicies+disp-mgmt-vault-1a2b3c4d",
    )
    mod.main(argv)
    assert pol_file.read_text() == ""
