#!/usr/bin/env python3
import asyncio
import sys
from copy import deepcopy
from pathlib import Path
from types import MappingProxyType

sys.path.insert(0, sys.argv[1])
from qrexec import exc
from qrexec.policy import parser


def qube(kind="AppVM", tags=(), **extra):
    return {"tags": list(tags), "type": kind, "default_dispvm": None, "template_for_dispvms": False,
            "power_state": "Running", **extra}


TRANSPORT = sys.argv[4]
DOMAINS = {
    "dom0": qube("AdminVM", uuid="00000000-0000-0000-0000-000000000000"),
    "work": qube(tags=["remote-work"], uuid="11111111-1111-1111-1111-111111111111"),
    "other": qube(uuid="22222222-2222-2222-2222-222222222222"),
    "relay": qube(tags=["relay"], uuid="33333333-3333-3333-3333-333333333333"),
    "vault": qube(uuid="66666666-6666-6666-6666-666666666666"),
    "remote-dev1": qube("RemoteVM", ["remote-zone"], relayvm="relay", transport_rpc=TRANSPORT,
                        uuid="44444444-4444-4444-4444-444444444444"),
    "remote-dev2": qube("RemoteVM", ["remote-zone"], relayvm="relay", transport_rpc=TRANSPORT,
                        uuid="55555555-5555-5555-5555-555555555555"),
}


def system_info():
    domains = deepcopy(DOMAINS)
    for name, info in list(domains.items()):
        info["name"] = name
        info["tags"] = tuple(info["tags"])
        domains["uuid:" + info["uuid"]] = domains[name] = MappingProxyType(info)
    return MappingProxyType({"domains": MappingProxyType(domains)})


CALLS = {
    "qubesair.GrpcProxy": [
        ("work", "remote-dev1", "qubesair.Ping", "+", "call through the RemoteVM, read-only service"),
        ("work", "remote-dev1", "qubesair.Exec", "+", "call through the RemoteVM, Exec"),
        ("work", "remote-dev1", "qubesair.StreamDesktop", "+", "call through the RemoteVM, desktop stream"),
        ("dom0", "remote-dev1", "qubes.GetAppmenus", "+", "dom0's own call through the RemoteVM"),
        ("work", "relay", "qubesair.GrpcProxy", "+remote-dev1+qubesair.Exec", "direct call to the relay, Exec"),
        ("work", "relay", "qubesair.GrpcProxy", "+remote-dev2+qubesair.FileCopy", "direct call to the relay, FileCopy on another RemoteVM"),
        ("work", "relay", "qubesair.GrpcProxy", "+remote-dev1+qubesair.StreamDesktop", "direct call to the relay, desktop stream"),
        ("other", "relay", "qubesair.GrpcProxy", "+remote-dev1+qubesair.Exec", "direct call from a qube that is not an allowed caller"),
    ],
    "qubesair.SSHProxy": [
        ("work", "remote-dev1", "qubesair.Ping", "+", "call through the RemoteVM, read-only service"),
        ("work", "remote-dev1", "qubesair.Exec", "+", "call through the RemoteVM, Exec"),
        ("work", "remote-dev1", "qubes.VMRootShell", "+", "call through the RemoteVM, a service the policy does not list"),
        ("work", "relay", "qubesair.SSHProxy", "+remote-dev1+qubesair.Exec", "direct call to the relay, Exec"),
        ("work", "relay", "qubesair.SSHProxy", "+remote-dev2+qubes.VMRootShell", "direct call to the relay, a service the policy does not list"),
        ("other", "relay", "qubesair.SSHProxy", "+remote-dev1+qubesair.Exec", "direct call from a qube without the remote-work tag"),
    ],
}[TRANSPORT]


async def decide(policy, source, target, service, argument):
    request = parser.Request(service, argument, source, target, system_info=system_info())
    try:
        resolution = policy.evaluate(request)
    except exc.AccessDenied as err:
        return "deny (" + str(err) + ")"
    if isinstance(resolution, parser.AskResolution):
        return "ask (targets offered: " + ", ".join(sorted(resolution.targets_for_ask)) + ")"
    answer = await resolution.execute()
    fields = dict(line.split("=", 1) for line in answer.splitlines())
    return "allow -> runs on target=" + fields["target"] + (" as service=" + fields["service"] if "service" in fields else "")


async def main():
    for label, path in (("policy as shipped", sys.argv[2]),
                        ("policy without the direct " + TRANSPORT + " allow", sys.argv[3])):
        policy = parser.StringPolicy(policy=Path(path).read_text())
        print("== " + label)
        for source, target, service, argument, what in CALLS:
            verdict = await decide(policy, source, target, service, argument)
            print(f"{source} -> {target}  {service}{argument if argument != '+' else ''}")
            print(f"    {what}: {verdict}")
        print()


asyncio.run(main())
