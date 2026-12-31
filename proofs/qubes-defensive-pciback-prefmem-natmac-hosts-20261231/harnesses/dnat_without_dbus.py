#!/usr/bin/env python3
"""Run get_dns_resolved() of qubes-setup-dnat-to-ns without a system D-Bus.

Usage: dnat_without_dbus.py TREE

TREE holds qubes-core-agent-linux. The real script is loaded with the real
dbus module, and the system bus address points to a socket that does not exist,
as in a qube that has no D-Bus daemon. Exit code 1 means the lookup failed with
an exception, 0 means it returned the name servers of resolv.conf.
"""
import importlib.machinery
import importlib.util
import os
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
agent = os.path.join(tree, "qubes-core-agent-linux")
sys.path.insert(0, os.path.join(agent, "test-packages"))

with tempfile.TemporaryDirectory() as work:
    os.environ["DBUS_SYSTEM_BUS_ADDRESS"] = "unix:path=" + os.path.join(
        work, "no-such-socket")
    loader = importlib.machinery.SourceFileLoader(
        "dnat", os.path.join(agent, "network/qubes-setup-dnat-to-ns"))
    spec = importlib.util.spec_from_loader("dnat", loader)
    dnat = importlib.util.module_from_spec(spec)
    loader.exec_module(dnat)
    try:
        servers = dnat.get_dns_resolved()
    except Exception as exc:  # pylint: disable=broad-except
        print("get_dns_resolved() raised %s" % type(exc).__name__)
        print(str(exc).replace(work, "TMP"))
        sys.exit(1)
    if servers != dnat.get_dns_resolv_conf():
        print("unexpected name servers", servers)
        sys.exit(2)
    print("get_dns_resolved() fell back to resolv.conf")
