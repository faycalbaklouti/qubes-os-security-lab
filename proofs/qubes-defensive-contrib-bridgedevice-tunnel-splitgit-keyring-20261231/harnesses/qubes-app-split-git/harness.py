#!/usr/bin/env python3
"""Checks for qubes-app-split-git.

usage: harness.py REPO_DIR [GROUP]

Prints "PASS <case>" or "FAIL <case>" for every case of the group (all
groups without GROUP). Groups: trailer, service, tags.

The vault is a repository under a temporary HOME. The qrexec calls of
git-remote-qrexec run the scripts of qubes-rpc/ directly, as
qrexec-client-vm would on the vault qube.
"""
import asyncio
import hashlib
import importlib.machinery
import importlib.util
import os
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
GROUPS = sys.argv[2:] or ["trailer", "service", "tags"]
RESULTS = []


def case(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    RESULTS.append(ok)


def run(*args, **kwargs):
    kwargs.setdefault("capture_output", True)
    kwargs.setdefault("check", True)
    return subprocess.run(args, **kwargs)


class Vault:
    """A signed tag, a private branch and a staged file in ~/QubesGit/myrepo."""

    def __init__(self, td):
        self.home = td / "home"
        self.repo = self.home / "QubesGit" / "myrepo"
        self.repo.mkdir(parents=True)
        gnupg = td / "gnupg"
        gnupg.mkdir(mode=0o700)
        self.env = dict(
            os.environ,
            HOME=str(self.home),
            GNUPGHOME=str(gnupg),
            GIT_AUTHOR_NAME="Test", GIT_AUTHOR_EMAIL="test@example.invalid",
            GIT_COMMITTER_NAME="Test", GIT_COMMITTER_EMAIL="test@example.invalid",
        )
        for var in ("GIT_DIR", "GIT_WORK_TREE"):
            self.env.pop(var, None)
        run("gpg", "--batch", "--gen-key", env=self.env, input=(
            b"%no-protection\nKey-Type: eddsa\nKey-Curve: ed25519\n"
            b"Name-Real: Test\nName-Email: test@example.invalid\nExpire-Date: 0\n%commit\n"))
        self.keyring = td / "trusted.gpg"
        self.keyring.write_bytes(run("gpg", "--export", env=self.env).stdout)
        fpr = next(l.split(":")[9] for l in run("gpg", "--list-keys", "--with-colons", env=self.env).stdout.decode().splitlines() if l.startswith("fpr:"))
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.signingkey", fpr)
        (self.repo / "pub.txt").write_text("public\n")
        self.git("add", "pub.txt")
        self.git("commit", "-q", "-m", "init")
        self.git("tag", "-s", "-m", "Release 1.0", "v1.0")
        self.commit = self.git("rev-parse", "HEAD").strip()
        self.tag = self.git("rev-parse", "v1.0").strip()
        self.git("checkout", "-q", "-b", "private-branch")
        (self.repo / "private.txt").write_text("PRIVATE_BRANCH_DATA\n")
        self.git("add", "private.txt")
        self.git("commit", "-q", "-m", "private")
        self.other_commit = self.git("rev-parse", "HEAD").strip()
        self.git("checkout", "-q", "main")
        (self.repo / "staged.txt").write_text("STAGED_DATA\n")
        self.git("add", "staged.txt")

    def git(self, *args):
        return run("git", "-C", str(self.repo), *args, env=self.env).stdout.decode()

    def service(self, name, stdin=b""):
        return subprocess.run(
            [str(REPO / "qubes-rpc" / name)], input=stdin, capture_output=True,
            env=dict(self.env, QREXEC_SERVICE_ARGUMENT="myrepo"),
        )

    def tag_object(self, tagid=None):
        return self.git("cat-file", "tag", tagid or self.tag).encode()


def load_module():
    loader = importlib.machinery.SourceFileLoader("git_remote_qrexec", str(REPO / "git-remote-qrexec"))
    spec = importlib.util.spec_from_loader("git_remote_qrexec", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def git_object(module, kind, content):
    raw = f"{kind} {len(content)}\0".encode() + content
    return module.GitObject(hashlib.sha1(raw).hexdigest(), untrusted_data=raw)


async def verifies(module, vault, content):
    try:
        await module.TagVerifier(keyrings=[str(vault.keyring)]).verify_tag(git_object(module, "tag", content))
    except module.VerificationError:
        return False
    return True


# ---------------------------------------------------------------- trailer

def group_trailer(td):
    module = load_module()
    vault = Vault(td)
    tag = vault.tag_object()
    armor_end = tag.index(b"-----END PGP SIGNATURE-----") + len(b"-----END PGP SIGNATURE-----")
    signature = tag[tag.index(b"-----BEGIN PGP SIGNATURE-----"):armor_end]

    def check(label, content, accepted):
        case(f"verify_tag: {label} is {'accepted' if accepted else 'rejected'}",
             asyncio.run(verifies(module, vault, content)) == accepted)

    check("a signed tag", tag, True)
    check("a signed tag followed by blank lines", tag + b"\n\n", True)
    check("a signed tag followed by other data", tag + b"\nOTHER DATA\n", False)
    check("a signed tag followed by a second signature block", tag + signature + b"\n", False)
    check("a tag without the end of the signature", tag[:armor_end - len(b"-----END PGP SIGNATURE-----")], False)


# ---------------------------------------------------------------- service

def group_service(td):
    vault = Vault(td)

    def fetch(objid):
        return vault.service("git.Fetch", objid.encode() + b"\n")

    p = fetch(vault.tag)
    case("git.Fetch: the id of a tag gives the tag", p.returncode == 0 and p.stdout.startswith(b"tag ") and b"Release 1.0" in p.stdout)
    # git-remote-qrexec sends the id without a newline
    p = vault.service("git.Fetch", vault.tag.encode())
    case("git.Fetch: an id without a newline gives the tag", p.returncode == 0 and p.stdout.startswith(b"tag "))
    for label, objid in (
        ("a file of a private branch", "refs/heads/private-branch:private.txt"),
        ("a staged file", ":0:staged.txt"),
        ("a branch name", "private-branch"),
        ("an option", "--batch-all-objects"),
        ("an id in upper case", vault.tag.upper()),
        ("a short id", vault.tag[:39]),
        ("an id with a suffix", vault.tag + "~1"),
        ("an empty line", ""),
    ):
        p = fetch(objid)
        case(f"git.Fetch: {label} is refused", p.returncode != 0 and not p.stdout)
    # SHA-256 repository: the ids have 64 digits
    sha256 = td / "sha256"
    sha256.mkdir()
    run("git", "init", "-q", "--object-format=sha256", str(sha256), env=vault.env)
    (sha256 / "f").write_text("x\n")
    run("git", "-C", str(sha256), "add", "f", env=vault.env)
    blob = run("git", "-C", str(sha256), "rev-parse", ":f", env=vault.env).stdout.decode().strip()
    (vault.home / "QubesGit" / "sha256").symlink_to(sha256)
    p = subprocess.run([str(REPO / "qubes-rpc/git.Fetch")], input=blob.encode() + b"\n", capture_output=True,
                       env=dict(vault.env, QREXEC_SERVICE_ARGUMENT="sha256"))
    case("git.Fetch: a 64 digit id is served", len(blob) == 64 and p.returncode == 0 and p.stdout == b"blob 2\0x\n")


# ------------------------------------------------------------------- tags

def make_remote(module, vault, td, list_output=None, fetch_overrides=None):
    """A Remote whose qrexec calls run the vault's service scripts.

    list_output replaces the answer of git.ListHeadOnly, and fetch_overrides
    maps an object id to the bytes git.Fetch answers for it.
    """
    local = td / "local.git"
    run("git", "init", "-q", "--bare", str(local))
    os.environ["GIT_DIR"] = str(local)
    remote = module.Remote("origin", f"qrexec://vault/myrepo?keyring={vault.keyring}")

    async def qrexec(self, rpcname, input=None):
        if rpcname == "git.ListHeadOnly" and list_output is not None:
            return list_output
        if rpcname == "git.Fetch" and fetch_overrides and input.decode() in fetch_overrides:
            return fetch_overrides[input.decode()]
        p = vault.service(rpcname, input or b"")
        if p.returncode != 0:
            raise module.VerificationError()
        return p.stdout

    module.Remote._qrexec = qrexec
    return remote, local


def outcome(coro, module):
    try:
        return asyncio.run(coro)
    except module.VerificationError:
        return "refused"


def group_tags(td):
    module = load_module()
    vault = Vault(td)

    remote, _ = make_remote(module, vault, td / "a")
    got = outcome(remote.list(), module)
    case("list: a signed tag is listed with its commit", got == [[vault.commit, vault.tag, "v1.0"]])

    # the remote names another commit as the target of the tag
    spoofed = f"{vault.other_commit} {vault.tag} v1.0\n".encode()
    remote, _ = make_remote(module, vault, td / "b", list_output=spoofed)
    case("list: a commit that the tag does not name is refused", outcome(remote.list(), module) == "refused")

    remote, local = make_remote(module, vault, td / "c")
    tag = outcome(remote.fetch(vault.tag, "refs/tags/v1.0"), module)
    stored = subprocess.run(["git", "-C", str(local), "cat-file", "-t", vault.tag], capture_output=True).stdout.strip()
    stored_commit = subprocess.run(["git", "-C", str(local), "cat-file", "-t", vault.commit], capture_output=True).stdout.strip()
    case("fetch: a signed tag and its commit are stored", tag != "refused" and stored == b"tag" and stored_commit == b"commit")

    # a commit object whose content is the signed tag
    content = vault.tag_object()
    wrapped_raw = f"commit {len(content)}\0".encode() + content
    wrapped_id = hashlib.sha1(wrapped_raw).hexdigest()
    remote, local = make_remote(module, vault, td / "d", fetch_overrides={wrapped_id: wrapped_raw})
    result = outcome(remote.fetch(wrapped_id, "refs/tags/v1.0"), module)
    stored = subprocess.run(["git", "-C", str(local), "cat-file", "-e", wrapped_id], capture_output=True).returncode
    case("fetch: a commit that holds the content of a signed tag is refused", result == "refused" and stored != 0)


for group in GROUPS:
    with tempfile.TemporaryDirectory(prefix="sg-") as tmp:
        tmp = pathlib.Path(tmp)
        for sub in ("a", "b", "c", "d"):
            (tmp / sub).mkdir()
        globals()["group_" + group](tmp)
sys.exit(0 if all(RESULTS) else 1)
