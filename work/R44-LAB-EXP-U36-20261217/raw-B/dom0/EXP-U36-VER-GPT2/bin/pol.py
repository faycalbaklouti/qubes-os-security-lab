#!/usr/bin/python3
import sys

from qrexec.exc import AccessDenied
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info


def decide(policy, system_info, source, target, service_arg):
    service, _, argument = service_arg.partition("+")
    try:
        request = Request(
            service, "+" + argument, source, target, system_info=system_info
        )
        rule = policy.find_matching_rule(request)
    except AccessDenied as err:
        return f"deny ({err})"
    where = f"{rule.filepath}:{rule.lineno}"
    try:
        resolution = policy.evaluate(request)
    except AccessDenied:
        return f"deny [{where}]"
    kind = type(resolution).__name__.replace("Resolution", "").lower()
    if kind == "ask":
        targets = list(resolution.targets_for_ask)
        return (
            f"ask ({len(targets)} targets offered, {target} offered: "
            f"{target in targets}, default: {resolution.default_target}) [{where}]"
        )
    return f"{kind} target={resolution.target} [{where}]"


def main():
    args = sys.argv[1:]
    if not args or len(args) % 3:
        sys.exit("usage: pol.py SOURCE TARGET SERVICE[+ARG] [SOURCE TARGET SERVICE[+ARG] ...]")
    policy = FilePolicy()
    system_info = get_system_info()
    for i in range(0, len(args), 3):
        source, target, service_arg = args[i : i + 3]
        print(
            f"POLICY {service_arg} {source} -> {target}: "
            f"{decide(policy, system_info, source, target, service_arg)}"
        )


if __name__ == "__main__":
    main()
