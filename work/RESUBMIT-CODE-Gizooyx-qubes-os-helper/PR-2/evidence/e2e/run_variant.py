#!/usr/bin/python3
# Runs in dom0 as the desktop user, once per core.py variant. Each case
# calls the function the tab calls, with the arguments the tab passes, and
# runs the generated script with "bash -c" the way CommandRunner does.
# Scratch folders stand in for ~ and /srv/salt.
import hashlib
import importlib.util
import os
import subprocess
import sys

variant, core_path, qube, scratch = sys.argv[1:5]
spec = importlib.util.spec_from_file_location(f"core_{variant}", core_path)
core = importlib.util.module_from_spec(spec)
spec.loader.exec_module(core)
home, salt, outside = (os.path.join(scratch, d) for d in ("home", "salt", "outside"))


def say(text):
    print(f"[{variant}] {text}", flush=True)


def run(script):
    r = subprocess.run(["bash", "-c", script], capture_output=True, text=True)
    return r.returncode, " | ".join(x for x in (r.stdout + r.stderr).splitlines() if x)


def fetch(src_dir, name, dest, sudo=False):
    return run(core.build_safe_remote_tar_extract_script(qube, src_dir, name, dest, use_sudo=sudo))


def first_line(path):
    if not os.path.lexists(path):
        return "absent"
    if os.path.islink(path):
        return "symlink -> " + os.readlink(path)
    with open(path) as fh:
        return repr(fh.readline().rstrip("\n"))


def sha_tree(root):
    out = {}
    for dp, _, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            with open(p, "rb") as fh:
                out[os.path.relpath(p, root)] = hashlib.sha256(fh.read()).hexdigest()
    return out


def qube_sha(path):
    cmd = f"cd {core._shquote(path)} && find . -type f -exec sha256sum {{}} +"
    r = subprocess.run(["qvm-run", "-p", qube, cmd], capture_output=True, text=True, check=True)
    return {line.split(None, 1)[1][2:]: line.split()[0] for line in r.stdout.splitlines()}


inner = core.formula_scan_snippet(core._shquote("/home/user/formulas"))
names, err = core.detect_formulas([], ["bash", "-c", f"qvm-run -p {core._shquote(qube)} {core._shquote(inner)}"])
say(f"TEST 1 Salt tab Detect over qvm-run -> names={names} err={err}")

rc, log = fetch("/home/user/crafted/extra_home", "payload", home)
say(f"TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc={rc}; ~/.bashrc: {first_line(home + '/.bashrc')}; "
    f"~/payload/notes.txt: {first_line(home + '/payload/notes.txt')}")

rc, log = fetch("/home/user/crafted/extra_salt", "myformula", salt, sudo=True)
st = os.lstat(salt + "/_modules/qube_module.py").st_uid if os.path.lexists(salt + "/_modules/qube_module.py") else None
say(f"TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc={rc}; "
    f"top.sls: {first_line(salt + '/top.sls')}; _modules/qube_module.py: {first_line(salt + '/_modules/qube_module.py')}"
    f"{'' if st is None else f' (uid {st})'}; myformula/init.sls: {first_line(salt + '/myformula/init.sls')}")

rc, log = fetch("/home/user/crafted/cut1", "payload", home)
say(f"TEST 4a Fetch 'payload', truncated archive with a symlink -> rc={rc}; ~/payload/link: {first_line(home + '/payload/link')}")
rc, log = fetch("/home/user/crafted/cut2", "payload", home)
say(f"TEST 4b Fetch 'payload' again, archive has payload/link/planted.txt -> rc={rc}; "
    f"outside/planted.txt: {first_line(outside + '/planted.txt')}; ~/payload/link/planted.txt: "
    f"{'inside ~ as a plain file' if not os.path.islink(home + '/payload/link') and os.path.isfile(home + '/payload/link/planted.txt') else 'via the symlink' if os.path.lexists(home + '/payload/link/planted.txt') else 'absent'}")

for i in (1, 2, 3):
    target = os.path.join(scratch, f"long{i}")
    os.makedirs(target)
    rc, log = fetch("/home/user/crafted/long", "payload", target)
    say(f"TEST 5.{i} Fetch 'payload', symlink then 100,000 entries -> rc={rc}; payload/a_link: "
        f"{first_line(target + '/payload/a_link')}; {log[:160] if rc else ''}")
    subprocess.run(["rm", "-rf", target], check=True)

for label, name in (("plain folder", "plain"), ("folder with a space", "with space"), ("hardlinked files", "hl")):
    rc, log = fetch("/home/user/xfers", name, home)
    got, want = sha_tree(os.path.join(home, name)), qube_sha(f"/home/user/xfers/{name}")
    extra = f"; links of one.txt={os.stat(os.path.join(home, name, 'one.txt')).st_nlink}" if name == "hl" else ""
    say(f"REGRESSION Fetch {label} -> rc={rc}; sha256 match {sum(got.get(k) == v for k, v in want.items())}/{len(want)}"
        f"{'' if set(got) == set(want) else ' EXTRA ' + str(sorted(set(got) - set(want)))}{extra}")

rc, log = fetch("/home/user/formulas", "my-valid-formula", salt, sudo=True)
want = qube_sha("/home/user/formulas/my-valid-formula")
got = sha_tree(os.path.join(salt, "my-valid-formula"))
say(f"REGRESSION Copy formula 'my-valid-formula' -> rc={rc}; sha256 match {sum(got.get(k) == v for k, v in want.items())}/{len(want)}; "
    f"owner uid {os.stat(os.path.join(salt, 'my-valid-formula', 'init.sls')).st_uid}")
