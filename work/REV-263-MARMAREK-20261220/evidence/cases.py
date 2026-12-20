"""Print the transport service that the policy engine gives the relay.

Run from the root of a qubes-core-qrexec checkout with PYTHONPATH=. so the
checkout's own qrexec package and test fixtures are used.
"""

import asyncio

from qrexec.policy import parser
from qrexec.tests.policy.parser import _SYSTEM_INFO, patch_system_info

SYSTEM_INFO = patch_system_info(_SYSTEM_INFO)
REMOTEVM1_UUID = "uuid:" + _SYSTEM_INFO["domains"]["test-remotevm1"]["uuid"]

CASES = [
    (
        "ask rule, caller asks for @default, test-remotevm1 picked in the prompt",
        "* * test-vm1 @anyvm ask",
        "@default",
        "test-remotevm1",
    ),
    (
        "allow target=test-remotevm1, caller names test2-remotevm2",
        "* * test-vm1 @anyvm allow target=test-remotevm1",
        "test2-remotevm2",
        None,
    ),
    (
        "allow target=uuid:<test-remotevm1>, caller names test2-remotevm2",
        f"* * test-vm1 @anyvm allow target={REMOTEVM1_UUID}",
        "test2-remotevm2",
        None,
    ),
    (
        "allow target=uuid:<test-remotevm1>, caller names test-remotevm1",
        f"* * test-vm1 @anyvm allow target={REMOTEVM1_UUID}",
        "test-remotevm1",
        None,
    ),
    (
        "allow, caller gives test-remotevm1 as uuid:<test-remotevm1>",
        "* * test-vm1 @anyvm allow",
        REMOTEVM1_UUID,
        None,
    ),
    (
        "allow, caller names test-remotevm1",
        "* * test-vm1 @anyvm allow",
        "test-remotevm1",
        None,
    ),
]


def transport_service(policy, target, picked):
    request = parser.Request(
        "test.Service",
        "+argument",
        "test-vm1",
        target,
        system_info=SYSTEM_INFO,
    )
    resolution = parser.StringPolicy(policy=policy).evaluate(request)
    if picked is not None:
        resolution = resolution.handle_user_response(True, picked)
    answer = asyncio.run(resolution.execute())
    fields = dict(line.split("=", 1) for line in answer.splitlines())
    return fields["service"]


for number, (name, policy, target, picked) in enumerate(CASES, 1):
    try:
        result = transport_service(policy, target, picked)
    except Exception as e:  # pylint: disable=broad-except
        result = f"{type(e).__name__}: {e}"
    print(f"{number}. {name}")
    print(f"   policy: {policy}")
    print(f"   service={result}")
