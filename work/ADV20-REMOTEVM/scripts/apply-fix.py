#!/usr/bin/env python3
"""Apply the RemoteVM transport-target fix and its tests to a qubes-core-qrexec tree.

usage: apply-fix.py <repo dir> [--no-tests]
Works on main (service string built in two statements) and on release4.3
(one f-string inside the list).
"""
import pathlib
import sys

repo = pathlib.Path(sys.argv[1])
with_tests = "--no-tests" not in sys.argv

parser_py = repo / "qrexec/policy/parser.py"
src = parser_py.read_text()

MAIN_OLD = '''            service = f"{transport_rpc}+{request.target}+{request.service}"
            service += f"{request.argument}"
'''
MAIN_NEW = '''            target_name = uuid_to_name(request.system_info["domains"], target)
            service = f"{transport_rpc}+{target_name}+{request.service}"
            service += f"{request.argument}"
'''
R43_OLD = '''            transport_rpc = target_info["transport_rpc"]

            lines.extend(
                [
                    f"target={relayvm_name}",
                    f"target_uuid=uuid:{relayvm_info['uuid']}",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                    f"service={transport_rpc}+{request.target}+{request.service}{request.argument}",
'''
R43_NEW = '''            transport_rpc = target_info["transport_rpc"]
            target_name = uuid_to_name(request.system_info["domains"], target)

            lines.extend(
                [
                    f"target={relayvm_name}",
                    f"target_uuid=uuid:{relayvm_info['uuid']}",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                    f"service={transport_rpc}+{target_name}+{request.service}{request.argument}",
'''
if src.count(MAIN_OLD) == 1:
    src = src.replace(MAIN_OLD, MAIN_NEW)
elif src.count(R43_OLD) == 1:
    src = src.replace(R43_OLD, R43_NEW)
else:
    sys.exit("parser.py: expected code not found")
parser_py.write_text(src)

TESTS = '''
    # The transport RPC gets the target the policy resolved, not the one the
    # caller asked for.
    def test_135_execute_remotevm_redirected(self):
        asyncio.run(self._test_135_execute_remotevm_redirected())

    async def _test_135_execute_remotevm_redirected(self):
        policy = parser.StringPolicy(
            policy="* * test-vm1 @anyvm allow target=test-remotevm1"
        )
        request = self.gen_req("test-vm1", "test2-remotevm2")
        resolution = policy.evaluate(request)
        result = await resolution.execute()
        self.assertEqual(
            result,
            """\\
user=DEFAULT
result=allow
target=test-relayvm1
target_uuid=uuid:355304b8-bd5e-4699-9a2b-b6864fc26f6b
autostart=True
requested_target=test2-remotevm2
service=qubesair.SSHProxy+test-remotevm1+test.Service+argument""",
        )

    # Same when the user picks the RemoteVM in the ask prompt.
    def test_136_execute_remotevm_chosen_in_ask(self):
        asyncio.run(self._test_136_execute_remotevm_chosen_in_ask())

    async def _test_136_execute_remotevm_chosen_in_ask(self):
        rule = parser.Rule.from_line(
            None, "* * @anyvm @anyvm ask", filepath=Path("filename"), lineno=12
        )
        request = self.gen_req("test-vm1", "@default")
        resolution = parser.AskResolution(
            rule,
            request,
            user=None,
            targets_for_ask=["test-vm2", "test-remotevm1"],
            default_target=None,
            autostart=True,
        )
        resolution = resolution.handle_user_response(True, "test-remotevm1")
        result = await resolution.execute()
        self.assertEqual(
            result,
            """\\
user=DEFAULT
result=allow
target=test-relayvm1
target_uuid=uuid:355304b8-bd5e-4699-9a2b-b6864fc26f6b
autostart=True
requested_target=@default
service=qubesair.SSHProxy+test-remotevm1+test.Service+argument""",
        )

    # The relay looks the RemoteVM up by name, also when it was given by UUID.
    def test_137_execute_remotevm_by_uuid(self):
        asyncio.run(self._test_137_execute_remotevm_by_uuid())

    async def _test_137_execute_remotevm_by_uuid(self):
        uuid = "uuid:3d225b39-88e9-4696-8978-b27c1360e041"
        policy = parser.StringPolicy(policy=f"* * test-vm1 {uuid} allow")
        request = self.gen_req("test-vm1", uuid)
        resolution = policy.evaluate(request)
        result = await resolution.execute()
        self.assertEqual(
            result,
            f"""\\
user=DEFAULT
result=allow
target=test-relayvm1
target_uuid=uuid:355304b8-bd5e-4699-9a2b-b6864fc26f6b
autostart=True
requested_target={uuid}
service=qubesair.SSHProxy+test-remotevm1+test.Service+argument""",
        )
'''
if with_tests:
    tests_py = repo / "qrexec/tests/policy/parser.py"
    if not tests_py.exists():
        tests_py = repo / "qrexec/tests/policy_parser.py"
    tsrc = tests_py.read_text()
    anchor = "\n\n# class TC_30_Misc(qubes.tests.QubesTestCase):\nclass TC_50_Misc(ParserTestCase):"
    if tsrc.count(anchor) != 1:
        sys.exit("tests: anchor not found")
    tests_py.write_text(tsrc.replace(anchor, TESTS + anchor))
print("applied to", repo, "tests:", with_tests)
