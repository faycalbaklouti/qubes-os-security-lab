#!/usr/bin/env python3
"""Evaluate qubes.ConnectUDP and qubes.ConnectTCP calls with qrexec's own policy
parser against a policy directory made of the given 90-default.policy plus
optional extra files.

usage: policy_eval.py <90-default.policy> [NN-name.policy=<one rule>]...
       policy_eval.py --examples <90-default.policy>

With --examples, every "# Example of policy:" line of the file for one of the
two services is installed as it stands in 30-example.policy, and the call it
describes is evaluated.
"""
import pathlib
import sys
import tempfile

from qrexec.policy import parser

NAMES = (
    "dom0",
    "client",
    "server",
    "resolver",
    "myudp-client",
    "myudp-server",
    "mytcp-client",
    "mytcp-server",
)
SYSTEM_INFO = {
    "domains": {
        name: {
            "tags": [],
            "type": "AdminVM" if name == "dom0" else "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "icon": "red",
            "guivm": None,
            "relayvm": None,
            "transport_rpc": None,
            "power_state": "Running",
            "uuid": "00000000-0000-0000-0000-00000000000{}".format(i),
        }
        for i, name in enumerate(NAMES)
    }
}
CALLS = (
    ("qubes.ConnectUDP", "+53", "client", "server"),
    ("qubes.ConnectUDP", "+53", "client", "@default"),
    ("qubes.ConnectUDP", "+5353", "client", "server"),
    ("qubes.ConnectUDP", "+", "client", "server"),
    ("qubes.ConnectUDP", "+53", "client", "dom0"),
    ("qubes.ConnectTCP", "+22", "client", "server"),
)
EXAMPLE = "# Example of policy: "


def evaluate(policy, calls):
    for service, arg, source, target in calls:
        request = parser.Request(
            service, arg, source, target, system_info=SYSTEM_INFO
        )
        try:
            resolution = policy.evaluate(request)
            result = "{} (target {})".format(
                type(resolution).__name__,
                getattr(resolution, "target", None),
            )
            rule = getattr(resolution, "rule", None)
            if rule is not None:
                result += " by {}:{}".format(
                    pathlib.Path(str(rule.filepath)).name, rule.lineno
                )
        except parser.AccessDenied as e:
            result = "denied ({})".format(e)
        print("  {}{} {} -> {}: {}".format(service, arg, source, target, result))


def main():
    examples = sys.argv[1] == "--examples"
    default = pathlib.Path(sys.argv[2 if examples else 1]).read_text()
    extra = [] if examples else sys.argv[2:]
    calls = CALLS
    with tempfile.TemporaryDirectory() as tmp:
        policy_dir = pathlib.Path(tmp) / "policy.d"
        policy_dir.mkdir()
        (policy_dir / "90-default.policy").write_text(default)
        if examples:
            rules = [
                line[len(EXAMPLE) :]
                for line in default.splitlines()
                if line.startswith(EXAMPLE + "qubes.Connect")
            ]
            (policy_dir / "30-example.policy").write_text(
                "".join(rule + "\n" for rule in rules)
            )
            calls = []
            for rule in rules:
                print("  + 30-example.policy: {}".format(rule))
                service, arg, source, target = rule.split()[:4]
                calls.append((service, arg, source, target))
            if not any(c[0] == "qubes.ConnectUDP" for c in calls):
                print("  (the file has no example for qubes.ConnectUDP)")
        for item in extra:
            name, rule = item.split("=", 1)
            (policy_dir / name).write_text(rule + "\n")
            print("  + {}: {}".format(name, rule))
        evaluate(parser.FilePolicy(policy_path=policy_dir), calls)


main()
