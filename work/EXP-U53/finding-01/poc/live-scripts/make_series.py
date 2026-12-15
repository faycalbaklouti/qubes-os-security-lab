#!/usr/bin/env python3
import shutil
import subprocess
from pathlib import Path

W = Path("/srv/lanes/EXP-U53/work")
STOCK = W / "repo-stock"
PATCHED = W / "repo-patched"
SERIES = W / "repo-series"
OUT = W / "series"

SB = "vm/qubes-split-browser/usr/bin/split-browser"
SBJS = "vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js"
BM = "vm/qubes-split-browser/usr/bin/split-browser-bookmark"
LOGIN = "vm/qubes-split-browser/usr/bin/split-browser-login"

AUTHOR = ["-c", "user.name=faycalbaklouti", "-c", "user.email=133955468+faycalbaklouti@users.noreply.github.com"]


def git(*args):
    subprocess.run(["git", "-C", str(SERIES), *AUTHOR, *args], check=True)


def take(rel):
    shutil.copy2(PATCHED / rel, SERIES / rel)


def commit(files, subject, body):
    git("add", *files)
    git("commit", "-q", "-m", subject, "-m", body)


if SERIES.exists():
    shutil.rmtree(SERIES)
subprocess.run(["git", "clone", "-q", str(STOCK), str(SERIES)], check=True)
if OUT.exists():
    shutil.rmtree(OUT)

take(SBJS)
commit(
    [SBJS],
    "sb.js: Open URLs from the persistent qube with a null principal",
    "URLs sent by the persistent qube (bookmarks, command line arguments) were\n"
    "opened with the system principal, which lets them load privileged pages\n"
    "such as about:config, about:preferences and file:// URLs. A bookmark can\n"
    "have been saved by an earlier, compromised disposable, so treat these\n"
    "URLs like any other untrusted link. http(s) URLs still load normally.",
)

take(BM)
take(LOGIN)
commit(
    [BM, LOGIN],
    "split-browser-bookmark, split-browser-login: Accept only http(s) URLs",
    "A compromised disposable can send bookmark and login requests for any\n"
    "URL, and they were saved without a check. Accept only http and https\n"
    "URLs (spaces in the path are allowed, as decoded UTF-8 URLs contain\n"
    "them), and also skip other URLs that are already in bookmarks.tsv when\n"
    "the user opens a bookmark.",
)

stock_sb = (STOCK / SB).read_text()
patched_sb = (PATCHED / SB).read_text()
old_fn = stock_sb[stock_sb.index("sanitize_utf-8() {"): stock_sb.index("}\n", stock_sb.index("sanitize_utf-8() {")) + 2]
new_fn = patched_sb[patched_sb.index("sanitize_utf-8() {"): patched_sb.index("\n}\n", patched_sb.index("sanitize_utf-8() {")) + 3]
(SERIES / SB).write_text(stock_sb.replace(old_fn, new_fn))
commit(
    [SB],
    "split-browser: Replace control and bidi characters in UTF-8 mode",
    "With SB_CHARSET=utf-8, only NUL was replaced, so carriage returns,\n"
    "escape sequences, C1 controls, line separators and bidi overrides from\n"
    "the disposable reached bookmarks.tsv, rofi and notifications. A bidi\n"
    "override in a title can make the rest of a bookmark line, including its\n"
    "URL, display in reverse. Replace them with _ like sanitize_ascii does.",
)

take(SB)
commit(
    [SB],
    "split-browser: Add bookmarks one at a time",
    "Each bookmark request from the disposable started its own background\n"
    "process, so a disposable could start any number of them at once in the\n"
    "persistent qube. Adding a bookmark is quick and needs no user input, so\n"
    "handle these requests in order. Opening bookmarks and logins still runs\n"
    "in the background because it waits for the user.",
)

assert subprocess.run(["git", "-C", str(SERIES), "diff", "--quiet", "HEAD", str(PATCHED / ".git").replace("/.git", "") and "HEAD"], check=False).returncode in (0, 1)
tree_series = subprocess.check_output(["git", "-C", str(SERIES), "rev-parse", "HEAD^{tree}"], text=True).strip()
tree_patched = subprocess.check_output(["git", "-C", str(PATCHED), "rev-parse", "HEAD^{tree}"], text=True).strip()
print("series tree == patched tree:", tree_series == tree_patched)
OUT.mkdir()
subprocess.run(["git", "-C", str(SERIES), "format-patch", "-q", "-o", str(OUT), "origin/HEAD..HEAD"], check=True)
for p in sorted(OUT.iterdir()):
    print(p.name)
