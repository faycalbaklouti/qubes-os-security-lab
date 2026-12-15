"""N2 harness stub: ansible_runner is not installed on the test host. The
global-config module imports it at load time; nothing here runs a playbook."""


def run(*_args, **_kwargs):
    raise RuntimeError("ansible_runner stub: not available in the N2 harness")
