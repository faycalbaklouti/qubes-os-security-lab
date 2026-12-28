import asyncio
from qrexec.policy import parser
from qrexec.tests.policy.parser import _SYSTEM_INFO, patch_system_info

si = patch_system_info(_SYSTEM_INFO)
policy = parser.StringPolicy(policy="test.WhoAmI * test-remotevm1 dom0 allow\n")
request = parser.Request(
    "test.WhoAmI", "+", "test-relayvm1", "dom0",
    system_info=si, requested_source="test-remotevm1",
)
print(asyncio.run(policy.evaluate(request).execute()))
