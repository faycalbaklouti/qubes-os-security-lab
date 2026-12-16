#!/usr/bin/python3
# Runs in dom0 as the desktop user, once per core.py variant. Each case
# calls the function the tab calls, with the arguments the tab passes, and
# runs the generated script with "bash -c" the way CommandRunner does.
# Scratch folders stand in for ~ and /srv/salt.
import hashlib
import importlib.util
import inspect
import os
import subprocess
import sys

variant, core_path, qube, scratch = sys.argv[1:5]
spec = importlib.util.spec_from_file_location(f"core_{variant}", core_path)
core = importlib.util.module_from_spec(spec)
spec.loader.exec_module(core)
home, salt, outside, alias_home = (os.path.join(scratch, d) for d in ("home", "salt", "outside", "alias-home"))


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


# Each version's Salt tab calls detect_formulas() with the arguments its own code passes.
remote_kw = {"untrusted": True} if "untrusted" in inspect.signature(core.detect_formulas).parameters else {}
inner = core.formula_scan_snippet(core._shquote("/home/user/formulas"))
names, err = core.detect_formulas([], ["bash", "-c", f"qvm-run -p {core._shquote(qube)} {core._shquote(inner)}"], **remote_kw)
say(f"TEST 1 Salt tab Detect over qvm-run -> names={names} err={err}")

names, err = core.detect_formulas(["sudo", "bash", "-c"], [core.formula_scan_snippet(core._shquote(salt))])
say(f"REGRESSION Salt tab local list of /srv/salt -> names={names} err={err}")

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

rc, log = fetch("/home/user/crafted/hl_alias", "payload", alias_home)
notes = os.path.join(alias_home, "payload", "notes.txt")
same = os.path.exists(notes) and os.path.samefile(notes, os.path.join(alias_home, ".bash_history"))
say(f"TEST 6a Fetch 'payload', notes.txt is a hard link to .bash_history -> rc={rc}; ~/payload/notes.txt: "
    f"{first_line(notes)}{' (same file as ~/.bash_history)' if same else ''}; {log[:160] if rc else ''}")
if os.path.isdir(os.path.join(alias_home, "payload")):
    send = (
        f"tar czf - -C {core._shquote(alias_home)} {core._shquote('payload')} | "
        f"qvm-run --pass-io {core._shquote(qube)} "
        f"'mkdir -p {core._shquote('/home/user/received-' + variant)} && tar xzf - -C {core._shquote('/home/user/received-' + variant)}'"
    )
    rc, log = run(send)
    r = subprocess.run(["qvm-run", "-p", qube, f"cat /home/user/received-{variant}/payload/notes.txt"], capture_output=True, text=True)
    say(f"TEST 6b File transfer tab sends ~/payload to the qube -> rc={rc}; the qube reads payload/notes.txt: {r.stdout.strip()!r}")
else:
    say("TEST 6b File transfer tab sends ~/payload to the qube -> skipped, ~/payload doesn't exist")

target = os.path.join(scratch, "dash")
os.makedirs(target)
rc, log = fetch("/home/user/crafted/dashname", "--to-command=touch PWNED", target)
say(f"TEST 7 Fetch a folder named '--to-command=touch PWNED' -> rc={rc}; PWNED created in dom0: "
    f"{os.path.exists(os.path.join(target, 'PWNED')) or os.path.exists('PWNED')}; "
    f"folder extracted: {os.path.isfile(os.path.join(target, '--to-command=touch PWNED', 'x.txt'))}")

for label, name in (("plain folder", "plain"), ("folder with a space", "with space")):
    rc, log = fetch("/home/user/xfers", name, home)
    got, want = sha_tree(os.path.join(home, name)), qube_sha(f"/home/user/xfers/{name}")
    say(f"REGRESSION Fetch {label} -> rc={rc}; sha256 match {sum(got.get(k) == v for k, v in want.items())}/{len(want)}"
        f"{'' if set(got) == set(want) else ' EXTRA ' + str(sorted(set(got) - set(want)))}")

rc, log = fetch("/home/user/xfers", "hl", home)
if rc == 0:
    got, want = sha_tree(os.path.join(home, "hl")), qube_sha("/home/user/xfers/hl")
    detail = f"sha256 match {sum(got.get(k) == v for k, v in want.items())}/{len(want)}; links of one.txt={os.stat(os.path.join(home, 'hl', 'one.txt')).st_nlink}"
else:
    detail = f"refused, ~/hl exists: {os.path.exists(os.path.join(home, 'hl'))}; {log[:160]}"
say(f"CHANGED Fetch a folder holding two names for one file -> rc={rc}; {detail}")

rc, log = fetch("/home/user/xfers", "single.txt", home)
want = qube_sha("/home/user/xfers")["single.txt"]
got = sha_tree(home).get("single.txt")
say(f"REGRESSION Fetch a single file -> rc={rc}; sha256 match {int(got == want)}/1")

rc, log = fetch("/home/user/formulas", "my-valid-formula", salt, sudo=True)
want = qube_sha("/home/user/formulas/my-valid-formula")
got = sha_tree(os.path.join(salt, "my-valid-formula"))
say(f"REGRESSION Copy formula 'my-valid-formula' -> rc={rc}; sha256 match {sum(got.get(k) == v for k, v in want.items())}/{len(want)}; "
    f"owner uid {os.stat(os.path.join(salt, 'my-valid-formula', 'init.sls')).st_uid}")
