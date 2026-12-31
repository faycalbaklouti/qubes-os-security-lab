#!/usr/bin/env python3
"""
Two checks of qubes-mgmt-salt.

1. The real ManageVM.salt_call() and ManageVMRunner.collect_result() of
   qubessalt run a qube whose qubes.SaltLinuxVM call is killed by SIGKILL.
   Before the fix, qubesctl prints an error for the qube and its exit status
   is 0. After it, the status is not 0.

2. The input lines and the eval line of the real qubes.SaltLinuxVM script get
   the input that ManageVM.salt_call() sends, for a command with a backslash
   and a newline in its arguments. salt-ssh is a stand-in that prints its
   arguments. Before the fix the arguments are changed or the eval fails.

The Salt libraries are replaced by empty modules, qubesadmin is real.

Environment: QUBES_MGMT_SALT and CORE_ADMIN_CLIENT are checkouts of
qubes-mgmt-salt and qubes-core-admin-client.
"""
import importlib.util
import os
import re
import shlex
import signal
import subprocess
import sys
import tempfile
from unittest.mock import MagicMock, Mock, patch

TREE = os.environ["QUBES_MGMT_SALT"]
sys.path.insert(0, os.environ["CORE_ADMIN_CLIENT"])
for name in ("salt", "salt.client", "salt.config", "salt.version"):
    sys.modules[name] = MagicMock()

spec = importlib.util.spec_from_file_location(
    "qubessalt", os.path.join(TREE, "qubessalt", "__init__.py")
)
qubessalt = importlib.util.module_from_spec(spec)
spec.loader.exec_module(qubessalt)


class FakeProc:
    def __init__(self, returncode=0):
        self.returncode = returncode

    def communicate(self, *_args, **_kwargs):
        return b"output\n", b""

    def wait(self):
        return self.returncode


def killed_run(tmp):
    qube = MagicMock()
    qube.name = "work"
    dispvm = MagicMock()
    dispvm.name = "disp-mgmt-work"
    dispvm.is_running.return_value = True

    def run_service(service, **_kwargs):
        if service == "qubes.SaltLinuxVM":
            return FakeProc(-signal.SIGKILL)
        return FakeProc()

    dispvm.run_service.side_effect = run_service
    app = MagicMock()
    app.domains = {"disp-mgmt-work": dispvm}
    config = os.path.join(tmp, "config")
    os.mkdir(config)
    with patch.object(qubessalt, "LOGPATH", tmp), patch.object(
        qubessalt, "qrexec_policy"
    ), patch.object(
        qubessalt.ManageVM, "prepare_salt_config_for_vm", return_value=config
    ):
        manage = qubessalt.ManageVM(app, qube, mgmt_template=MagicMock())
        exit_code, text = manage.salt_call("state.highstate")
    runner = qubessalt.ManageVMRunner(app, [], ["state.highstate"])
    runner.collect_result(("work", exit_code, text))
    return runner.exit_code


def rpc_arguments(words):
    with open(os.path.join(TREE, "qubes.SaltLinuxVM"), encoding="utf-8") as script:
        lines = script.read().splitlines()
    wanted = [
        line
        for line in lines
        if re.match(r"(read |salt_command=|eval \"salt-ssh)", line)
    ]
    sent = "work\n" + " ".join(shlex.quote(word) for word in words) + "\n"
    with tempfile.TemporaryDirectory() as tmp:
        stub = os.path.join(tmp, "salt-ssh")
        with open(stub, "w", encoding="utf-8") as stub_file:
            stub_file.write("#!/bin/sh\nfor a in \"$@\"; do printf '%s\\0' \"$a\"; done\n")
        os.chmod(stub, 0o755)
        run = subprocess.run(
            ["bash", "-c", "\n".join(wanted)],
            input=sent.encode(),
            env=dict(os.environ, PATH=tmp + ":" + os.environ["PATH"]),
            capture_output=True,
            check=False,
        )
    return run.returncode, run.stdout.decode().split("\0")[:-1], run.stderr.decode()


failures = 0
with tempfile.TemporaryDirectory() as tmp:
    status = killed_run(tmp)
print("qubesctl exit status after a killed salt-ssh run:", status)
if status == 0:
    print("FAIL: a salt-ssh run killed by a signal gives exit status 0")
    failures += 1
else:
    print("ok: a salt-ssh run killed by a signal gives a failing exit status")

words = ["cmd.run", "printf %s a\\b", "first line\nsecond line"]
code, got, err = rpc_arguments(words)
print("arguments received by salt-ssh:", got, "exit status", code)
if got != ["-w", "work", *words]:
    print("FAIL: the arguments of the Salt command are changed", err.strip())
    failures += 1
else:
    print("ok: the arguments of the Salt command arrive as they were sent")
sys.exit(1 if failures else 0)
