#!/usr/bin/env python3
"""Checks for securedrop-workstation-keyring.

usage: harness.py REPO_DIR [GROUP]

Prints "PASS <case>" or "FAIL <case>" for every case of the group (all
groups without GROUP). Groups: upgrade, makefile, expiry, workflow.
"""
import datetime
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import http.server

REPO = pathlib.Path(sys.argv[1]).resolve()
GROUPS = sys.argv[2:] or ["upgrade", "makefile", "expiry", "workflow"]
RESULTS = []


def case(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    RESULTS.append(ok)


def run(*args, **kwargs):
    kwargs.setdefault("capture_output", True)
    kwargs.setdefault("text", True)
    return subprocess.run(args, **kwargs)


# ---------------------------------------------------------------- upgrade

def build_rpm(tmp, same_key_name=False):
    spec_text = (
        (REPO / "rpm_spec/securedrop-workstation-keyring.spec.in")
        .read_text()
        .replace("@VERSION@", "0.3.0")
        .replace("@REL@", "1")
        .replace("@CHANGELOG@", "* Thu Dec 31 2026 Audit - 0.3.0-1\n- audit")
    )
    if same_key_name:
        # a key expiry bump keeps the name of the key
        spec_text = spec_text.replace(
            "%define previous_gpg_key gpg-pubkey-00000000-00000000",
            "%define previous_gpg_key gpg-pubkey-7b22e6a3-609966ad",
        )
    for d in ("BUILD", "RPMS", "SOURCES", "SPECS", "SRPMS"):
        (tmp / d).mkdir()
    (tmp / "SPECS/k.spec").write_text(spec_text)
    src = tmp / "securedrop-workstation-keyring-0.3.0"
    shutil.copytree(REPO, src, ignore=shutil.ignore_patterns(".git"))
    run("tar", "-czf", str(tmp / "SOURCES/securedrop-workstation-keyring-0.3.0.tar.gz"),
        "-C", str(tmp), src.name, check=True)
    run("rpmbuild", "--nodeps", "--define", f"_topdir {tmp}", "-bb",
        str(tmp / "SPECS/k.spec"), check=True)
    return next((tmp / "RPMS").rglob("*.rpm"))


def scriptlet(rpm, tag):
    return run("rpm", "-qp", "--qf", "%{" + tag + "}", str(rpm), check=True).stdout


def run_scriptlet(tmp, body, arg):
    """Run an rpm scriptlet with stubs for systemd-run and rpm.

    systemd-run starts its command in the background, like a timer does. The
    stub rpm keeps the keys in a file: -e needs a second, --import adds the
    key. Returns the keys left in the file and the number of timers.
    """
    bindir = tmp / "bin"
    bindir.mkdir()
    db = tmp / "keys"
    db.write_text("gpg-pubkey-7b22e6a3-609966ad\n")
    (bindir / "systemd-run").write_text(
        "#!/bin/sh\n"
        f"echo timer >> {tmp}/timers\n"
        "while [ \"$1\" != timeout ]; do shift; done\n"
        f"( \"$@\"; echo done >> {tmp}/done ) &\n"
    )
    (bindir / "rpm").write_text(
        "#!/bin/sh\n"
        f"db={db}\n"
        "case \"$1\" in\n"
        "-q) grep -qx \"$2\" $db ;;\n"
        "-e) sleep 1; grep -vx \"$2\" $db > $db.new; mv $db.new $db ;;\n"
        "--import) echo gpg-pubkey-7b22e6a3-609966ad >> $db; sort -u -o $db $db ;;\n"
        "esac\n"
    )
    for tool in ("systemd-run", "rpm"):
        (bindir / tool).chmod(0o755)
    script = tmp / "scriptlet.sh"
    script.write_text(body)
    env = dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")
    run("sh", str(script), arg, env=env, check=True)
    timers = (tmp / "timers").read_text().split() if (tmp / "timers").exists() else []
    # every timer command writes a line to done when it ends
    for _ in range(600):
        done = (tmp / "done").read_text().split() if (tmp / "done").exists() else []
        if len(done) == len(timers):
            break
        threading.Event().wait(0.05)
    return db.read_text().split(), len(timers)


def group_upgrade():
    with tempfile.TemporaryDirectory(prefix="kr-up-") as td:
        td = pathlib.Path(td)
        (td / "b").mkdir()
        rpm = build_rpm(td / "b", same_key_name=True)
        posttrans = scriptlet(rpm, "POSTTRANS")
        postun = scriptlet(rpm, "POSTUN")
        (td / "r1").mkdir()
        keys, timers = run_scriptlet(td / "r1", posttrans, "2")
        case("upgrade: one timer runs the purge and the import", timers == 1)
        case("upgrade: the key is installed afterwards", keys == ["gpg-pubkey-7b22e6a3-609966ad"])
        (td / "r2").mkdir()
        keys, timers = run_scriptlet(td / "r2", posttrans, "1")
        case("new install: the key is imported by one timer", timers == 1 and keys == ["gpg-pubkey-7b22e6a3-609966ad"])
        (td / "r3").mkdir()
        keys, timers = run_scriptlet(td / "r3", postun, "0")
        case("uninstall: the key is purged by one timer", timers == 1 and keys == [])
        (td / "r4").mkdir()
        keys, timers = run_scriptlet(td / "r4", postun, "1")
        case("upgrade: %postun of the old package leaves the key", timers == 0 and keys == ["gpg-pubkey-7b22e6a3-609966ad"])


# --------------------------------------------------------------- makefile

def group_makefile():
    recipe = run("make", "-n", "-C", str(REPO), "prepare").stdout
    wget = next(l for l in recipe.splitlines() if l.startswith("wget"))
    with tempfile.TemporaryDirectory(prefix="kr-make-") as td:
        td = pathlib.Path(td)
        (td / "www/keys").mkdir(parents=True)
        (td / "work").mkdir()
        handler = lambda *a, **k: http.server.SimpleHTTPRequestHandler(*a, directory=str(td / "www"), **k)
        handler.log_message = lambda *a: None
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        cmd = wget.replace("https://keys.qubes-os.org", f"http://127.0.0.1:{server.server_port}")
        for content in ("stale\n", "fresh\n"):
            (td / "www/keys/qubes-developers-keys.asc").write_text(content)
            run("sh", "-c", cmd, cwd=td / "work", check=True)
        server.shutdown()
        got = (td / "work/qubes-developers-keys.asc").read_text()
        case("make prepare: the second download replaces the keys file", got == "fresh\n")
        case("make prepare: no numbered copy is left", sorted(p.name for p in (td / "work").iterdir()) == ["qubes-developers-keys.asc"])


# ----------------------------------------------------------------- expiry

def gpg(home, *args, **kwargs):
    env = dict(os.environ, GNUPGHOME=str(home), LC_ALL="C")
    return run("gpg", "--batch", "--yes", "--pinentry-mode", "loopback",
               "--passphrase", "", *args, env=env, **kwargs)


def fingerprint(home):
    return next(l.split(":")[9] for l in gpg(home, "--with-colons", "--list-keys").stdout.splitlines() if l.startswith("fpr:"))


def make_key(home, *, subkey_expiry="2099-01-01", revoke=None, past=False, rotated=False):
    """Create a key. revoke is None, 'key' or 'subkey'. Returns the armored key.

    With past the key is made in 2020, so a short subkey expiry is over. With
    rotated the key is made in 2020 and has two old signing subkeys, one
    expired and one revoked, before the signing subkey of subkey_expiry.
    """
    clock = ["--faked-system-time", "20200101T000000"] if past or rotated else []
    gpg(home, *clock, "--quick-generate-key", "Test <test@example.invalid>", "ed25519", "cert", "2099-01-01", check=True)
    fpr = fingerprint(home)
    if rotated:
        gpg(home, *clock, "--quick-add-key", fpr, "ed25519", "sign", "1d", check=True)
        gpg(home, *clock, "--quick-add-key", fpr, "ed25519", "sign", "2099-01-01", check=True)
        gpg(home, "--command-fd", "0", "--edit-key", fpr, input="key 2\nrevkey\ny\n0\n\ny\nsave\n", check=True)
        gpg(home, "--quick-add-key", fpr, "ed25519", "sign", subkey_expiry, check=True)
    else:
        gpg(home, *clock, "--quick-add-key", fpr, "ed25519", "sign", subkey_expiry, check=True)
    if revoke == "subkey":
        gpg(home, "--command-fd", "0", "--edit-key", fpr, input="key 1\nrevkey\ny\n0\n\ny\nsave\n", check=True)
    if revoke == "key":
        # gpg stores a revocation certificate for every key it generates,
        # with a colon in front of the armor header to keep it from being used
        rev = (home / "openpgp-revocs.d" / f"{fpr}.rev").read_text()
        gpg(home, "--import", input=rev.replace("\n:-----", "\n-----"), check=True)
    return gpg(home, "--export", "--armor", fpr, check=True).stdout


FAKE_SQ = """#!/bin/sh
cat <<'EOF'
OpenPGP Certificate.

      Fingerprint: 2359 E653 8C06 13E6 5295 5E6C 188E DD3B 7B22 E6A3
  Public-key algo: RSA
  Public-key size: 4096 bits
    Creation time: 2021-05-10 17:00:29 UTC
  Expiration time: 2027-10-01 00:00:00 UTC

           UserID: SecureDrop Release Signing Key <securedrop-release-key-2021@freedom.press>
EOF
"""

# the script reads its clock from datetime.datetime.utcnow(): stop it at a day
RUNNER = """
import datetime, runpy
class Day(datetime.datetime):
    @classmethod
    def utcnow(cls):
        return cls(2026, 12, 31)
datetime.datetime = Day
runpy.run_path("scripts/check-signing-key-expiry.py", run_name="__main__")
"""


def check_expiry_script(td, armored):
    work = td / "w"
    (work / "files").mkdir(parents=True)
    (work / "scripts").mkdir()
    shutil.copy(REPO / "scripts/check-signing-key-expiry.py", work / "scripts")
    (work / "files/securedrop-release-signing-pubkey-2021.asc").write_text(armored)
    (td / "bin").mkdir(exist_ok=True)
    (td / "bin/sq").write_text(FAKE_SQ)
    (td / "bin/sq").chmod(0o755)
    env = dict(os.environ, PATH=f"{td}/bin:{os.environ['PATH']}", GNUPGHOME=str(td / "empty"))
    (td / "empty").mkdir(mode=0o700, exist_ok=True)
    p = run("python3", "-W", "ignore", "-c", RUNNER, cwd=work, env=env)
    shutil.rmtree(work)
    return p


def group_expiry():
    cases = [
        ("valid key", {}, True),
        ("subkey that expires within 180 days", {"subkey_expiry": "2027-02-01"}, False),
        ("revoked key", {"revoke": "key"}, False),
        ("revoked subkey", {"revoke": "subkey"}, False),
        ("expired subkey", {"subkey_expiry": "1d", "past": True}, False),
        ("valid signing subkey after an expired and a revoked one", {"rotated": True}, True),
        ("rotated key whose valid signing subkey expires within 180 days", {"rotated": True, "subkey_expiry": "2027-02-01"}, False),
    ]
    for label, kw, should_pass in cases:
        with tempfile.TemporaryDirectory(prefix="kr-exp-") as td:
            td = pathlib.Path(td)
            home = td / "gnupg"
            home.mkdir(mode=0o700)
            armored = make_key(home, **kw)
            p = check_expiry_script(td, armored)
            run("gpgconf", "--kill", "gpg-agent", env=dict(os.environ, GNUPGHOME=str(home)))
            case(f"check-signing-key-expiry.py: {label} is {'accepted' if should_pass else 'rejected'}",
                 (p.returncode == 0) == should_pass)


# --------------------------------------------------------------- workflow

def workflow_step():
    text = (REPO / ".github/workflows/keys.yml").read_text()
    match = re.search(r"- name: Check that all public keys.*?\n        run: \|\n((?:          .*\n?)+)", text, re.S)
    return "\n".join(l[10:] for l in match.group(1).splitlines())


def group_workflow():
    step = workflow_step()
    cases = [
        ("a valid key", {}, None, True),
        ("an expired key", {"expired": True}, None, False),
        ("a revoked key", {"revoke": "key"}, None, False),
        ("a revoked subkey", {"revoke": "subkey"}, None, False),
        ("an expired subkey", {"subkey_expiry": "1d", "past": True}, None, False),
        ("a valid signing subkey after an expired and a revoked one", {"rotated": True}, None, True),
    ]
    for label, kw, _, should_pass in cases:
        with tempfile.TemporaryDirectory(prefix="kr-wf-") as td:
            td = pathlib.Path(td)
            home = td / "gnupg"
            home.mkdir(mode=0o700)
            (td / "sd-qubes-builder").mkdir()
            if kw.get("expired"):
                # a key made in 2020 that expired after a day
                gpg(home, "--faked-system-time", "20200101T000000", "--quick-generate-key",
                    "Old <old@example.invalid>", "ed25519", "cert", "1d", check=True)
                armored = gpg(home, "--export", "--armor", check=True).stdout
            else:
                armored = make_key(home, **kw)
            (td / "sd-qubes-builder/key.asc").write_text(armored)
            run("gpgconf", "--kill", "gpg-agent", env=dict(os.environ, GNUPGHOME=str(home)))
            fresh = td / "fresh"
            fresh.mkdir(mode=0o700)
            env = dict(os.environ, GNUPGHOME=str(fresh), LC_ALL="C")
            p = run("sh", "-c", step, cwd=td, env=env)
            run("gpgconf", "--kill", "gpg-agent", env=env)
            case(f"keys.yml: {label} is {'accepted' if should_pass else 'rejected'}",
                 (p.returncode == 0) == should_pass)


for group in GROUPS:
    globals()["group_" + group]()
sys.exit(0 if all(RESULTS) else 1)
