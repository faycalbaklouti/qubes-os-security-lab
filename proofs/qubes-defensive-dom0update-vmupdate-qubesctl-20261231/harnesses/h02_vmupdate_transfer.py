#!/usr/bin/env python3
"""
Runs the real UpdateAgentManager and QubeConnection of vmupdate against a
stand-in for a TemplateVM. The qube still has an update agent from an earlier
run, whose entrypoint ends with exit status 0, and creating the directory for
a new agent fails: either with exit status 1, or because qrexec-client was
killed by SIGKILL.

Before the fixes, vmupdate runs the old agent and tells the Qubes Update tool
that the update succeeded. After them it stops and reports an error.

Environment: CORE_ADMIN_LINUX and CORE_ADMIN_CLIENT are checkouts of
qubes-core-admin-linux and qubes-core-admin-client.
"""
import argparse
import io
import os
import signal
import sys
from unittest.mock import Mock, patch

sys.path.insert(0, os.environ["CORE_ADMIN_LINUX"])
sys.path.insert(0, os.environ["CORE_ADMIN_CLIENT"])

# pylint: disable=wrong-import-position
from vmupdate.agent.source.args import AgentArgs
from vmupdate.agent.source.status import FinalStatus, Status
from vmupdate import update_manager


class FakeProc:
    def __init__(self, returncode):
        self.returncode = returncode
        self.stdout = io.BytesIO()
        self.stderr = io.BytesIO()
        self.stdin = None

    def wait(self):
        return self.returncode

    def communicate(self, *_args, **_kwargs):
        return b"", b""


def run_update(first_command_status):
    """Return the final status reported to the updater, the result code and
    the number of commands started in the qube. The first command is the one
    that creates the directory for the new agent."""
    qube = Mock(klass="TemplateVM")
    qube.name = "template"
    qube.is_running.return_value = True
    statuses = [first_command_status]
    started = []

    def run_service(service, **_kwargs):
        started.append(service)
        return FakeProc(statuses.pop(0) if statuses else 0)

    qube.run_service.side_effect = run_service
    notifier = Mock()
    parser = argparse.ArgumentParser()
    AgentArgs.add_arguments(parser)
    agent_args = parser.parse_args(["--no-cleanup"])
    logs = (Mock(), Mock(), 20, "update-template.log", Mock())
    with patch.object(update_manager, "init_logs", return_value=logs):
        manager = update_manager.UpdateAgentManager(
            Mock(), qube, agent_args, show_progress=False, dom0=False
        )
        result = manager._run_agent(agent_args, notifier, Mock(value=False))
    final = [
        call.args[0].info
        for call in notifier.put.call_args_list
        if call.args[0].status == Status.DONE
    ]
    return final, result.code, len(started)


failures = 0
for label, status in (
    ("mkdir exits with 1", 1),
    ("mkdir is killed by SIGKILL", -signal.SIGKILL),
):
    final, code, started = run_update(status)
    print(f"{label}: final status {final[0].value}, code {code}, commands {started}")
    if final[0] == FinalStatus.SUCCESS or started != 1:
        print(f"FAIL: {label}: the old agent ran and its success was reported")
        failures += 1
    else:
        print(f"ok: {label}: stopped with an error and ran nothing else")
sys.exit(1 if failures else 0)
