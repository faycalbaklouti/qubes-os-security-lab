#!/usr/bin/env python3
# Builds the two suggested corrections for core-admin#1016 as git branches in the lane clone
# and exports them as diffs. Nothing is pushed anywhere.
import pathlib, subprocess
L = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/C1-review-fable")
R = L / "src/qubes-core-admin"
S = L / "suggested"; S.mkdir(exist_ok=True)
def git(*a):
    return subprocess.run(["git", "-C", str(R), *a], check=True, capture_output=True, text=True).stdout
def edit(path, pairs):
    p = R / path; t = p.read_text()
    for old, new in pairs:
        assert t.count(old) == 1, (path, old[:60], t.count(old))
        t = t.replace(old, new)
    p.write_text(t)

# ---- (a) small correction on top of the PR head: separate budget for waiting on other callers
git("checkout", "-q", "-B", "c1-1016-ontop", "pr-1016")
edit("qubes-rpc/qubes.GetDate", [
    ('CLOCKVM_TIMEOUT = 10.0\n',
     'CLOCKVM_TIMEOUT = 10.0\n'
     '# Waiting for requests of other qubes is not the clockvm being slow: every\n'
     '# running qube asks at the same time after resume from suspend.\n'
     'LOCK_TIMEOUT = 60.0\n'),
    ('def _passthrough_clockvm(clockvm, arg, deadline):\n'
     '    with _single_flight_lock(LOCKFILE, deadline):\n',
     'def _passthrough_clockvm(clockvm, arg):\n'
     '    with _single_flight_lock(LOCKFILE, time.monotonic() + LOCK_TIMEOUT):\n'
     '        deadline = time.monotonic() + CLOCKVM_TIMEOUT\n'),
    ('    deadline = time.monotonic() + CLOCKVM_TIMEOUT\n'
     '    try:\n'
     '        return _passthrough_clockvm(clockvm, arg, deadline)\n',
     '    try:\n'
     '        return _passthrough_clockvm(clockvm, arg)\n'),
])
edit("qubes/tests/rpc_import.py", [
    ('    def test_00_getdate_hung_clockvm_single_flight_and_timeout(self):\n'
     '        self.getdate.CLOCKVM_TIMEOUT = 0.35\n',
     '    def test_00_getdate_hung_clockvm_single_flight_and_timeout(self):\n'
     '        self.getdate.CLOCKVM_TIMEOUT = 0.35\n'
     '        self.getdate.LOCK_TIMEOUT = 0.35\n'),
])
(S / "core-admin-1016-on-top-of-pr-head.diff").write_text(git("diff", "pr-1016"))
git("commit", "-q", "-am", "c1 review: separate lock wait budget (suggestion, not for upstream as is)")

# ---- (b) the same behaviour as a small patch against the PR base, no reformatting
git("checkout", "-q", "-B", "c1-1016-minimal", "gh-main")
edit("qubes-rpc/qubes.GetDate", [
    ('import qubesadmin\nimport os\nimport subprocess\nimport sys\n',
     'import fcntl\nimport qubesadmin\nimport os\nimport signal\nimport subprocess\nimport sys\n'
     '\n'
     '# Requests are passed to the clockvm one at a time and with a timeout: each one\n'
     '# keeps a qrexec-client (33 grant pages) in dom0 until the clockvm answers.\n'
     'LOCK_PATH = "/run/qubes/qubes.GetDate.lock"\n'
     '# how long the clockvm may take to answer one request\n'
     'CLOCKVM_TIMEOUT = 10\n'
     '# how long to wait for requests of other qubes; every running qube asks at the\n'
     '# same time after resume from suspend\n'
     'LOCK_TIMEOUT = 60\n'),
    ('        p = clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)\n'
     '        p.wait()\n',
     '        signal.alarm(LOCK_TIMEOUT)\n'
     '        with open(LOCK_PATH, "w") as lock:\n'
     '            fcntl.flock(lock, fcntl.LOCK_EX)\n'
     '            signal.alarm(0)\n'
     '            p = clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)\n'
     '            try:\n'
     '                p.wait(timeout=CLOCKVM_TIMEOUT)\n'
     '            except subprocess.TimeoutExpired:\n'
     '                p.kill()\n'
     '                p.wait()\n'
     '                sys.exit(1)\n'),
])
edit("qvm-tools/qvm-sync-clock", [
    ('import subprocess\nfrom qubesadmin import Qubes\n',
     'import subprocess\nimport threading\nfrom qubesadmin import Qubes\n\nCLOCKVM_TIMEOUT = 10\n'),
    ("    with clockvm.run_service('qubes.GetDate+nanoseconds') as p:\n"
     "        untrusted_date_out = p.stdout.read(36)\n",
     "    p = clockvm.run_service('qubes.GetDate+nanoseconds')\n"
     "    # do not wait forever for the clockvm\n"
     "    timer = threading.Timer(CLOCKVM_TIMEOUT, p.kill)\n"
     "    timer.start()\n"
     "    try:\n"
     "        with p:\n"
     "            untrusted_date_out = p.stdout.read(36)\n"
     "    finally:\n"
     "        timer.cancel()\n"),
])
(S / "core-admin-1016-minimal-alternative-against-base.diff").write_text(git("diff", "gh-main"))
git("commit", "-q", "-am", "c1 review: minimal alternative (suggestion, not for upstream as is)")
print(git("diff", "--stat", "gh-main", "c1-1016-minimal"))
print(git("diff", "--stat", "pr-1016", "c1-1016-ontop"))
print(git("diff", "--stat", "gh-main", "pr-1016"))
git("checkout", "-q", "pr-1016")
