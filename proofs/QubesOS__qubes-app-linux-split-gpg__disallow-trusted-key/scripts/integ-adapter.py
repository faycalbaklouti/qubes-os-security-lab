#!/usr/bin/python3
# Runs the TC_00_Direct tests of tests/splitgpg/tests.py, unchanged, against
# qubes made with qvm-create and driven with qvm-run through the running
# qubesd. Only ExtraTestCase's plumbing is replaced: qubes.tests needs qubesd
# stopped and serves its sockets itself for the whole run, which on a shared
# host serves everybody's qubes from a copy of qubes.xml.
# Usage: integ-adapter.py <template> [test method prefix ...]
import os
import subprocess
import sys
import unittest

import qubes.tests.extra
import splitgpg.tests

PREFIX = "e2e-sg11398-t-"
POLICY = "/etc/qubes/policy.d/29-e2e-sg11398-tests.policy"


class Qube:
    """What the tests use of VMWrapper: name, start() and run()"""

    def __init__(self, name):
        self.name = name

    def start(self):
        subprocess.run(["qvm-start", "--quiet", "--skip-if-running", self.name],
                       check=True)

    def run(self, command, wait=False, user=None, passio_popen=False,
            passio_stderr=False, **kwargs):
        args = ["qvm-run", "--quiet", "--no-gui", "--pass-io"]
        args += ["--user", user] if user else []
        args += [self.name, command]
        if passio_popen:
            return subprocess.Popen(
                args, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                stderr=subprocess.PIPE if passio_stderr else None)
        return subprocess.run(args, stdin=subprocess.DEVNULL,
                              stdout=subprocess.DEVNULL,
                              stderr=subprocess.DEVNULL).returncode


def create_vms(self, names):
    vms = []
    for name in names:
        subprocess.run(["qvm-create", "--quiet", "--class", "AppVM",
                        "--template", self.template, "--label", "red",
                        "--prop", "netvm=", PREFIX + name], check=True)
        self.addCleanup(subprocess.run, ["qvm-remove", "--force", PREFIX + name])
        self.addCleanup(subprocess.run, ["qvm-kill", PREFIX + name],
                        stderr=subprocess.DEVNULL)
        vms.append(Qube(PREFIX + name))
    return vms


def qrexec_policy(self, service, source, destination, allow=True,
                  target=None):
    if not os.path.exists(POLICY):
        self.addCleanup(os.unlink, POLICY)
    with open(POLICY, "a") as policy:
        policy.write(f"{service} * {source} {destination} "
                     f"{'allow' if allow else 'deny'}"
                     f"{' target=' + target if target else ''}\n")


extra = qubes.tests.extra.ExtraTestCase
extra.setUp = lambda self: None
extra.tearDown = lambda self: None
extra.enable_network = lambda self: None
extra.create_vms = create_vms
extra.qrexec_policy = qrexec_policy

template, prefixes = sys.argv[1], sys.argv[2:] or ["test_"]
cls = type(f"TC_00_Direct_{template}", (splitgpg.tests.TC_00_Direct,),
           {"template": template, "__module__": "splitgpg.tests"})
print("splitgpg.tests from", splitgpg.tests.__file__, flush=True)
names = [n for n in unittest.defaultTestLoader.getTestCaseNames(cls)
         if n.startswith(tuple(prefixes))]
suite = unittest.TestSuite(cls(n) for n in names)
result = unittest.TextTestRunner(stream=sys.stdout, verbosity=2).run(suite)
sys.exit(not result.wasSuccessful())
