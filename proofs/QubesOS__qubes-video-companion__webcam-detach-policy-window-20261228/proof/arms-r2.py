#!/usr/bin/python3
"""The three arms and the mutation checks for tests/test_webcam_attach.py.

usage: arms-r2.py base | r1 | mutations      (writes the result to stdout)

base       the tests against origin/main production code, one test per private /run/qubes
r1         the tests against the round-1 production code (165027a)
mutations  the tests against the final production code with one piece of the fix
           reverted at a time; every mutant must fail at least one test
"""
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
import tempfile

W = "/work"
REPO = W + "/repo"
CA = "/work/repos/qubes-core-admin"
QREXEC = "/work/repos/qubes-core-qrexec"
ROUND1 = "165027a7012de0746d33318f2ce940ee35d6b6a9"
ENV = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", PYTHONPATH=CA + ":" + QREXEC)


def archive(rev, dest):
    os.makedirs(dest)
    tar = subprocess.run(["git", "archive", rev], cwd=REPO, check=True,
                         capture_output=True).stdout
    subprocess.run(["tar", "-x", "-C", dest], input=tar, check=True)


def run_tests(tree, *ids, timeout=170):
    """Run unittest in a private /run/qubes; return (exit code, output)"""
    cmd = ("mount -t tmpfs tmpfs /run/qubes && mkdir -p /run/qubes/policy.d && "
           "cd tests && python3 -W default -m unittest -v " + " ".join(ids)
           if ids else
           "mount -t tmpfs tmpfs /run/qubes && cd tests && "
           "python3 -W default -m unittest discover -s . -v")
    try:
        proc = subprocess.run(["unshare", "-m", "sh", "-c", cmd + " 2>&1"], cwd=tree,
                              env=ENV, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return 124, "timed out"
    return proc.returncode, proc.stdout


def failed(output):
    return sorted(set(re.findall(r"^(?:FAIL|ERROR): (\w+) \(\w+\.(\w+)\.", output, re.M)))


def tests_of(tree):
    out = subprocess.run(["grep", "-hE", r"^    (async )?def test_|^class TC_", tree + "/tests/test_webcam_attach.py"],
                         capture_output=True, text=True).stdout
    cls, ids = None, []
    for line in out.splitlines():
        if line.startswith("class "):
            cls = re.match(r"class (\w+)", line).group(1)
        else:
            ids.append("test_webcam_attach.%s.%s" % (cls, re.search(r"def (\w+)", line).group(1)))
    return ids


def per_test(tree, label):
    print("# %s: one test per private /run/qubes namespace" % label)
    for test in tests_of(REPO):
        code, out = run_tests(tree, test, timeout=60)
        verdict = "ok" if code == 0 else "FAIL"
        reason = ""
        if code:
            lines = [ln for ln in out.splitlines() if re.match(r"(\w+Error|\w+Exception|Assertion)", ln)]
            reason = " -> " + (lines[-1][:110] if lines else out.strip().splitlines()[-1][:110])
        print("%-5s %s%s" % (verdict, test.replace("test_webcam_attach.", ""), reason))


def base_arm():
    tree = tempfile.mkdtemp(prefix="arm-base-", dir=W)
    shutil.rmtree(tree)
    archive("origin/main", tree)
    src = open(REPO + "/tests/test_webcam_attach.py").read()
    # scratch-only tweaks so that base fails for the right reasons (see the header)
    src = src.replace("import tempfile\n", "import tempfile\nimport types\n")
    src = src.replace('        import qvc\n', '        import qvc\n        from qubes.vm.qubesvm import QubesVM\n')
    src = src.replace('run_dir = self.enterContext(tempfile.TemporaryDirectory())', 'run_dir = "/run/qubes"')
    src = src.replace('mock.patch.object(self.webcam, "PIDFILE_DIR", run_dir)',
                      'mock.patch.object(self.webcam, "PIDFILE_DIR", run_dir, create=True)')
    src = src.replace('policies = self.enterContext(tempfile.TemporaryDirectory())',
                      'policies = "/run/qubes/policy.d"\n        os.makedirs(policies, exist_ok=True)')
    src = src.replace('mock.patch.object(qvc, "RUNTIME_POLICY_DIR", policies)',
                      'mock.patch.object(qvc, "RUNTIME_POLICY_DIR", policies, create=True)')
    src = src.replace('mock.patch.object(qvc, "ATTACH_TIMEOUT", 0.05)',
                      'mock.patch.object(qvc, "ATTACH_TIMEOUT", 0.05, create=True)')
    for name in ("self.front", "other"):
        src = src.replace('        %s.name = "' % name,
                          '        %s.run_service_for_stdio = types.MethodType(\n'
                          '            QubesVM.run_service_for_stdio, %s)\n        %s.name = "' % (name, name, name))
    open(tree + "/tests/test_webcam_attach.py", "w").write(src)
    print("# tests of the final tree against base production code %s" % subprocess.run(
        ["git", "rev-parse", "--short", "origin/main"], cwd=REPO, capture_output=True, text=True).stdout.strip())
    print("# scratch-only tweaks so base fails for the right reasons: /run/qubes and /run/qubes/policy.d are used as the "
          "directories (base hardcodes them), the constants and ATTACH_TIMEOUT are patched with create=True (base has "
          "none), and the fake qubes get the real QubesVM.run_service_for_stdio (base calls it)")
    per_test(tree, "base")
    shutil.rmtree(tree)


def r1_arm():
    tree = tempfile.mkdtemp(prefix="arm-r1-", dir=W)
    shutil.rmtree(tree)
    archive(ROUND1, tree)
    shutil.copy(REPO + "/tests/test_webcam_attach.py", tree + "/tests/test_webcam_attach.py")
    print("# tests of the final tree against the round-1 production code %s" % ROUND1[:7])
    per_test(tree, "round 1")
    shutil.rmtree(tree)


SENDER, SERVICE, DOM0 = "sender/webcam.py", "sender/service.py", "core3ext/qvc/__init__.py"
MUTANTS = [
    ("M01", "no flock", SENDER, [("                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)\n", "                pass\n")]),
    ("M02", "no check that the locked file is still the pidfile", SENDER,
     [("if os.path.samestat(os.fstat(fd), os.stat(self.pidfile)):", "if True:")]),
    ("M03", "truncate on open", SENDER, [("os.O_CREAT | os.O_RDWR, 0o644", "os.O_CREAT | os.O_RDWR | os.O_TRUNC, 0o644")]),
    ("M04", "state recorded after the tray icon", SERVICE,
     [("        # exits if the device is busy, so do it before showing anything\n        self.record_connect_state(remote_domain)\n", ""),
      ("        self._tray_icon = tray_icon.TrayIcon(app, icon, msg)\n",
       "        self._tray_icon = tray_icon.TrayIcon(app, icon, msg)\n\n        self.record_connect_state(remote_domain)\n")]),
    ("M05", "no ftruncate of a stale longer pidfile", SENDER, [("        os.ftruncate(fd, 0)\n", "")]),
    ("M06", "lock released right after start", SENDER,
     [('        os.write(fd, f"{os.getpid()}\\n".encode("ascii"))\n',
       '        os.write(fd, f"{os.getpid()}\\n".encode("ascii"))\n        fcntl.flock(fd, fcntl.LOCK_UN)\n')]),
    ("M07", "no SIGTERM handler before the state is published", SENDER,
     [("        signal.signal(signal.SIGTERM, lambda *_args: sys.exit(0))\n", "")]),
    ("M08", "lock fd not closed when the camera is busy", SENDER, [("                os.close(fd)\n                sys.exit(1)", "                sys.exit(1)")]),
    ("M09", "lock fd not closed after the cleanup", SENDER, [("            os.close(self.pidfile_fd)\n", "")]),
    ("M10", "cleanup registered after the state is published", SENDER,
     [("        atexit.register(self._cleanup_connect_state)\n        os.ftruncate(fd, 0)", "        os.ftruncate(fd, 0)"),
      ('        qdb.write("/webcam-devices", "")\n\n\nif __name__', '        qdb.write("/webcam-devices", "")\n        atexit.register(self._cleanup_connect_state)\n\n\nif __name__')]),
    ("M11", "no attach timeout", DOM0, [("                    ATTACH_TIMEOUT,\n", "                    None,\n")]),
    ("M12", "a cancelled call is not killed", DOM0,
     [("        except asyncio.CancelledError:\n            self.kill()\n", "        except asyncio.CancelledError:\n")]),
    ("M13", "abort does not kill the call", DOM0, [("        self.revoke()\n        self.kill()\n", "        self.revoke()\n")]),
    ("M14", "abort does not remove the policy", DOM0, [("        self.aborted = True\n        self.revoke()\n", "        self.aborted = True\n")]),
    ("M15", "abort does not mark the attach aborted", DOM0, [("        self.aborted = True\n        self.revoke()\n", "        self.revoke()\n")]),
    ("M16", "abort during the start of the call is not noticed", DOM0,
     [("        if self.aborted:\n            # the abort came while the call was starting\n            self.kill()\n", "")]),
    ("M17", "detach does not abort", DOM0, [("        if pending and pending.frontend == vm.name:\n            pending.abort()\n", "")]),
    ("M18", "shutdown does not abort", DOM0,
     [("            if vm.name in (backend, pending.frontend):\n                pending.abort()\n", "            pass\n")]),
    ("M19", "device cache not reset after a failed attach", DOM0,
     [("                if cache.get(device.port_id) == vm:\n                    cache[device.port_id] = None\n", "")]),
    ("M20", "started stream not stopped after a failed attach", DOM0,
     [("if not pending.aborted and device.attachment == vm:", "if False:")]),
    ("M21", "stream stopped again after an abort", DOM0,
     [("if not pending.aborted and device.attachment == vm:", "if device.attachment == vm:")]),
    ("M22", "pending entry not removed", DOM0, [("            del self.pending_attaches[key]\n", "")]),
    ("M23", "exit code 127 not mapped", DOM0,
     [('        if self.process.returncode == 127:\n            raise QVCNotInstalled(\n                "qubes-video-companion not installed in the VM"\n            )\n', "")]),
    ("M24", "timeout reported as TimeoutError", DOM0,
     [('        except asyncio.TimeoutError:\n            raise QubesException("Device attach timed out")\n', "        except asyncio.TimeoutError:\n            raise\n")]),
    ("M25", "a second attach of the camera is allowed", DOM0, [("        if key in self.pending_attaches:\n", "        if False:\n")]),
    ("M26", "detach aborts the attach of any qube", DOM0, [("if pending and pending.frontend == vm.name:", "if pending:")]),
    ("M27", "policy not removed when the attach ends", DOM0,
     [("    try:\n        yield revoke\n    finally:\n        revoke()\n", "    try:\n        yield revoke\n    finally:\n        pass\n")]),
]


def mutate(mutant):
    ident, text, path, edits = mutant
    tree = tempfile.mkdtemp(prefix="mut-%s-" % ident, dir=W)
    shutil.rmtree(tree)
    archive("HEAD", tree)
    src = open(os.path.join(tree, path)).read()
    for old, new in edits:
        assert src.count(old) == 1, (ident, old)
        src = src.replace(old, new)
    open(os.path.join(tree, path), "w").write(src)
    code, out = run_tests(tree)
    shutil.rmtree(tree)
    names = ["%s.%s" % (cls.replace("TC_", "TC"), name[:8]) for name, cls in failed(out)]
    return ident, text, code, names


def mutations():
    tree = tempfile.mkdtemp(prefix="mut-M00-", dir=W)
    shutil.rmtree(tree)
    archive("HEAD", tree)
    code, out = run_tests(tree)
    shutil.rmtree(tree)
    print("M00 unmodified final tree: %s (exit %d)" % ("OK, no test failed" if code == 0 else "FAILED", code))
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for ident, text, code, names in pool.map(mutate, MUTANTS):
            verdict = "caught" if code and names else ("NOT CAUGHT" if code == 0 else "timed out")
            print("%s %-52s %-10s %s" % (ident, text + ":", verdict, ", ".join(names)))


if __name__ == "__main__":
    {"base": base_arm, "r1": r1_arm, "mutations": mutations}[sys.argv[1]]()
