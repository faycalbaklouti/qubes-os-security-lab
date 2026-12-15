import ast, re, subprocess, hashlib, pathlib
lane = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
src = subprocess.run(["git", "-C", "/srv/qubes-lab/repos/qubes-core-admin", "show", "origin/main:qubes/tests/integ/misc.py"], capture_output=True, text=True, check=True).stdout
head = subprocess.run(["git", "-C", "/srv/qubes-lab/repos/qubes-core-admin", "rev-parse", "origin/main"], capture_output=True, text=True, check=True).stdout.strip()
m = re.search(r'"/etc/qubes-rpc/test\.Relay",\s*("""(?:.|\n)*?""")', src)
relay = ast.literal_eval(m.group(1))
(lane / "src" / "test.Relay").write_text(relay)
print("qubes-core-admin origin/main", head)
print("--- test.Relay (from qubes/tests/integ/misc.py, TC_10_RemoteVMMixin.setUp)")
print(relay, end="")
print("sha256", hashlib.sha256(relay.encode()).hexdigest())
doc = subprocess.run(["git", "-C", str(lane / "src/qubes-core-qrexec"), "show", "origin/main:doc/qrexec-remotevm.rst"], capture_output=True, text=True, check=True).stdout
i = doc.index(".. code-block:: bash")
block = doc[i:].split("\n", 2)[2]
lines = []
for ln in block.split("\n"):
    if ln.strip() == "" or ln.startswith("   "):
        lines.append(ln[3:] if ln.startswith("   ") else "")
    else:
        break
script = "\n".join(lines).strip("\n") + "\n"
(lane / "src" / "qubesair.SSHProxy").write_text(script)
print("--- qubesair.SSHProxy (from doc/qrexec-remotevm.rst)")
print("sha256", hashlib.sha256(script.encode()).hexdigest(), "lines", script.count("\n"))
print(script[-260:], end="")
