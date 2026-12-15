import pathlib, subprocess, sys
lane = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
repo = lane / "src/qubes-core-qrexec"
def git(*a):
    return subprocess.run(["git", "-C", str(repo), *a], capture_output=True, text=True, check=True).stdout
git("checkout", "-q", "-B", "tracker/remotevm-dom0-policy-source", "origin/main")
p = repo / "qrexec/policy/parser.py"
s = p.read_text()
old = '''                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                ]
            )
            return "\\n".join(lines)

        # DispVM case
'''
new = '''                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                ]
            )
            if request.requested_source:
                lines.append(f"policy_source={request.source}")
            return "\\n".join(lines)

        # DispVM case
'''
assert s.count(old) == 1, s.count(old)
p.write_text(s.replace(old, new))
t = repo / "qrexec/tests/policy/parser.py"
ts = t.read_text()
anchor = "\n\n# class TC_30_Misc(qubes.tests.QubesTestCase):\nclass TC_50_Misc(ParserTestCase):"
test = '''
    # A dom0 service called for a RemoteVM is told the RemoteVM's name, as a
    # qube target is.
    def test_138_execute_remotevm_to_dom0(self):
        asyncio.run(self._test_138_execute_remotevm_to_dom0())

    async def _test_138_execute_remotevm_to_dom0(self):
        policy = parser.StringPolicy(policy="* * test-remotevm1 dom0 allow")
        request = parser.Request(
            "qubes.SomeService",
            "+arg",
            "test-relayvm1",
            "dom0",
            system_info=self.system_info,
            requested_source="test-remotevm1",
        )
        resolution = policy.evaluate(request)
        result = await resolution.execute()
        self.assertEqual(
            result,
            """\\
user=DEFAULT
result=allow
target=dom0
autostart=True
requested_target=dom0
policy_source=test-remotevm1""",
        )
'''
assert ts.count(anchor) == 1
t.write_text(ts.replace(anchor, test + anchor))
msg = """policy: tell dom0 services the RemoteVM a relayed call comes from

A call relayed for a RemoteVM is checked against the policy as that
RemoteVM. For a qube target the answer carries policy_source=, so the
service sees the RemoteVM as its source. The dom0 branch left the line
out, so a dom0 service saw the relay qube instead.

qrexec-daemon already uses policy_source for dom0 targets; only the
policy answer was missing it.
"""
git("add", "-A", "qrexec")
subprocess.run(["git", "-C", str(repo), "commit", "-q", "-m", msg], check=True)
print(git("log", "-1", "--format=%H %s"), end="")
print(git("diff", "--stat", "HEAD~1"), end="")
(lane / "patches/remotevm-dom0-policy-source-main.patch").write_text(git("format-patch", "-1", "--stdout"))
r = subprocess.run(["python3", "-m", "pytest", "-q", "-o", "python_files=*.py", "qrexec/tests/policy/parser.py", "-k", "test_138 or test_121 or test_125"], cwd=repo, capture_output=True, text=True)
print("local pytest:", (r.stdout + r.stderr).strip().splitlines()[-1][:200])
git("checkout", "-q", "fix/remotevm-transport-target")
print(git("status", "--short", "--branch"), end="")
