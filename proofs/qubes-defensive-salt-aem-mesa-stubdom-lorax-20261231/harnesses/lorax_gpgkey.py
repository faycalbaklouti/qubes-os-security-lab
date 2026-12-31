import importlib.util
import os
import sys
import tempfile
import types

src = sys.argv[1]


class Repo:
    def __init__(self, name, conf):
        self.name = name
        self.gpgcheck = None
        self.gpgkey = None
        self.baseurl = None
        self.mirrorlist = None

    def enable(self):
        pass

    def load(self):
        pass


class Repos(list):
    def add(self, repo):
        self.append(repo)


class Base:
    last = None

    def __init__(self):
        self.conf = types.SimpleNamespace(prepend_installroot=lambda option: None)
        self.repos = Repos()
        Base.last = self

    def fill_sack(self, load_system_repo=False):
        pass

    def read_comps(self):
        pass


dnf = types.ModuleType("dnf")
dnf.Base = Base
dnf.repo = types.SimpleNamespace(Repo=Repo)
dnf.exceptions = types.SimpleNamespace(RepoError=Exception)
sys.modules["dnf"] = dnf
pylorax = types.ModuleType("pylorax")
pylorax.DEFAULT_PLATFORM_ID = "platform:f37"
pylorax.DEFAULT_RELEASEVER = "37"
sys.modules["pylorax"] = pylorax
sysutils = types.ModuleType("pylorax.sysutils")
sysutils.flatconfig = lambda path: {}
sys.modules["pylorax.sysutils"] = sysutils

spec = importlib.util.spec_from_file_location("dnfbase", os.path.join(src, "src/pylorax/dnfbase.py"))
dnfbase = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dnfbase)

KEY = "https://example.com/key.asc"


def repo_for(kind, url):
    with tempfile.TemporaryDirectory() as tmp:
        sources, mirrorlists = ([url], []) if kind == "source" else ([], [url])
        dnfbase.get_dnf_base_object(tmp, sources, mirrorlists=mirrorlists, tempdir=tmp)
    return Base.last.repos[0]


def location(repo, kind):
    return repo.baseurl[0] if kind == "source" else repo.mirrorlist


results = []


def check(what, fn):
    try:
        ok = fn()
    except Exception as e:
        print("   ", type(e).__name__, e)
        ok = False
    print(("PASS" if ok else "FAIL"), "lorax-gpgkey", what)
    results.append(ok)


for kind in ("source", "mirrorlist"):
    def with_key(kind=kind):
        repo = repo_for(kind, "https://example.com/repo(" + KEY + ")")
        return (location(repo, kind) == "https://example.com/repo" and repo.gpgkey == [KEY]
                and repo.gpgcheck is True)

    def parentheses_in_url(kind=kind):
        url = "https://example.com/repo(a)/x86_64"
        repo = repo_for(kind, url)
        return location(repo, kind) == url and repo.gpgkey is None and repo.gpgcheck is None

    def parentheses_in_url_and_key(kind=kind):
        repo = repo_for(kind, "https://example.com/repo(a)(" + KEY + ")")
        return (location(repo, kind) == "https://example.com/repo(a)" and repo.gpgkey == [KEY]
                and repo.gpgcheck is True)

    def plain_url_keeps_gpgcheck(kind=kind):
        repo = repo_for(kind, "https://example.com/repo")
        return location(repo, kind) == "https://example.com/repo" and repo.gpgcheck is None

    check(kind + ": a key in brackets is taken as the gpg key and turns gpgcheck on", with_key)
    check(kind + ": brackets inside the URL are part of the URL", parentheses_in_url)
    check(kind + ": only the last brackets are the key", parentheses_in_url_and_key)
    check(kind + ": a URL without a key keeps the repository gpgcheck default", plain_url_keeps_gpgcheck)

sys.exit(0 if all(results) else 1)
