#!/usr/bin/env python3
"""Checks of the utilities of qubes-secpack, and that no key file changed.

REPO_DIR is a checkout of qubes-secpack. Electrum and feedparser are replaced
by small stand-ins, and urllib.request.urlopen records its arguments, so
nothing here touches the network. Exit status 0 only when every check passes.
"""
import importlib.machinery
import importlib.util
import io
import os
import pathlib
import subprocess
import sys
import tempfile
import types

REPO = pathlib.Path(os.environ["REPO_DIR"]).resolve()
TMP = pathlib.Path(tempfile.mkdtemp(prefix="secpack-harness"))
FAILED = []


def check(name, ok, detail=""):
    detail = str(detail).replace(str(TMP), "<tmp>")
    print(("ok   " if ok else "FAIL ") + name + (" -- " + detail if detail and not ok else ""))
    if not ok:
        FAILED.append(name)


def combine_checks():
    print("# utils/multisigntx-combine")
    stub = TMP / "stub" / "electrum"
    stub.mkdir(parents=True)
    (stub / "__init__.py").write_text("")
    (stub / "transaction.py").write_text(
        "class Transaction:\n"
        "    def __init__(self, raw):\n"
        "        self.raw = raw\n"
        "    def update_signatures(self, other):\n"
        "        self.raw += '+' + other\n"
    )
    inputs = TMP / "txs.txt"
    inputs.write_text("aa\n\n# a comment\nbb\ncc\n")
    script = REPO / "utils/multisigntx-combine"
    env = dict(os.environ, PYTHONPATH=str(TMP / "stub"))
    shebang = script.read_text().splitlines()[0]
    check("the script asks for python3", shebang == "#!/usr/bin/python3", shebang)
    res = subprocess.run([sys.executable, str(script), str(inputs)], capture_output=True, text=True, env=env)
    check("the transactions are combined", res.returncode == 0 and res.stdout == "aa+bb+cc\n", f"{res.returncode} {res.stdout!r} {res.stderr[-200:]}")
    check("the progress goes to stderr", res.stderr.splitlines() == [f"Loading transaction no {n}" for n in (1, 2, 3)], res.stderr)
    res = subprocess.run([sys.executable, str(script), "-q", str(inputs)], capture_output=True, text=True, env=env)
    check("--quiet silences the progress", res.returncode == 0 and res.stderr == "", f"{res.returncode} {res.stderr!r}")


def freshness_checks():
    print("# utils/proof_of_freshness.py")
    calls = []
    feedparser = types.ModuleType("feedparser")
    feedparser.USER_AGENT = "feedparser-test/1.0"
    feeds = []

    def parse(data):
        feeds.append(data)
        return {"items": [{"title": f"news {i}"} for i in range(5)], "feed": {"title": "feed"}}

    feedparser.parse = parse
    sys.modules["feedparser"] = feedparser

    import urllib.request

    answers = {"getblockcount": b"100", "block-height": b'{"blocks": [{"hash": "abc"}]}'}

    def urlopen(target, data=None, timeout=object()):
        url = target if isinstance(target, str) else target.full_url
        headers = {} if isinstance(target, str) else dict(target.header_items())
        calls.append((url, timeout, headers))
        body = next((v for k, v in answers.items() if k in url), b"<rss/>")
        return io.BytesIO(body)

    original = urllib.request.urlopen
    urllib.request.urlopen = urlopen
    try:
        loader = importlib.machinery.SourceFileLoader("proof_of_freshness", str(REPO / "utils/proof_of_freshness.py"))
        spec = importlib.util.spec_from_loader("proof_of_freshness", loader)
        mod = importlib.util.module_from_spec(spec)
        loader.exec_module(mod)
        stdout = sys.stdout
        sys.stdout = io.StringIO()
        try:
            mod.news()
            mod.bitcoin()
        finally:
            sys.stdout = stdout
    finally:
        urllib.request.urlopen = original
    check("every request is made through urlopen", len(calls) == 5, [c[0] for c in calls])
    check("every request has a 30 second timeout", all(c[1] == 30 for c in calls), [c[1] for c in calls])
    rss = [c for c in calls if "blockchain" not in c[0]]
    check("the feeds are fetched with the user agent of feedparser",
          len(rss) == 3 and all(c[2].get("User-agent") == "feedparser-test/1.0" for c in rss), rss)
    check("feedparser parses the body that was fetched", feeds == [b"<rss/>"] * 3, feeds)


def keys_checks():
    print("# keys/")
    res = subprocess.run(["git", "-C", str(REPO), "diff", "--name-only", "--no-renames", os.environ["BASE_COMMIT"], "HEAD", "--", "keys"],
                         capture_output=True, text=True)
    changed = [p for p in res.stdout.split() if p != "keys/README.md"]
    check("no file of keys/ except its README changed", res.returncode == 0 and changed == [], changed)


def main():
    try:
        combine_checks()
        freshness_checks()
        keys_checks()
    finally:
        import shutil

        shutil.rmtree(TMP, ignore_errors=True)
    print("%d check(s) failed" % len(FAILED) if FAILED else "all checks passed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
