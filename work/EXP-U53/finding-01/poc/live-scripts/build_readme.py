#!/usr/bin/env python3
import json
import re
from pathlib import Path

OUT = Path("/srv/lanes/EXP-U53/work/proof/qubes-app-split-browser__bookmark-principal")
VISIBLE = Path("/srv/lanes/EXP-U53/work/proof-README.visible.md")
FOOTER = Path("/srv/lanes/EXP-U53/work/proof-README.footer.md")
DEFAULT_TABS = ("about:home", "https://www.mozilla.org/privacy/firefox/", "about:tor")
PWNED = [r"disposable\$ ls -la /tmp/SB_PWNED", r"cannot access '/tmp/SB_PWNED"]


def tab_lines(name, skip_defaults=True):
    d = json.loads((OUT / "tabs" / name).read_text(encoding="utf-8"))
    lines = [f"# tabs/{name} ({d.get('app')})"]
    for t in d["tabs"]:
        if skip_defaults and (t["uri"] in DEFAULT_TABS or t["title"] == "New Tab"):
            continue
        principal = re.sub(r"\{[0-9a-f-]{36}\}", "{...}", t["principal"])
        title = "data:text/html,..." if t["title"].startswith("data:") else t["title"][:44]
        lines.append(f"{title:<44} | {t['uri'][:44]:<44} | {principal[:40]:<40} | {t['process']}")
    return lines, d.get("securityConsoleMessages", [])


def log_lines(name, patterns, limit=None):
    out = []
    for ln in (OUT / "logs" / name).read_text(encoding="utf-8").splitlines():
        if any(re.search(p, ln) for p in patterns):
            out.append(ln[:220])
    return out[:limit] if limit else out


def fold(summary, lines):
    body = "\n".join(lines)
    return f"<details><summary>{summary}</summary>\n\n```\n{body}\n```\n\n</details>\n"


def main():
    head = "title | loaded URI | principal | process"
    parts = []

    a = [head]
    for name in ("tabs-stock-ascii-B-after-open.json", "tabs-principal-esr-stock-sbjs-newtab.json",
                 "tabs-principal-tb-stock-sbjs-newtab.json"):
        lines, _ = tab_lines(name)
        a += [""] + lines
    a += [""] + log_lines("stock-ascii-open.log", PWNED)
    parts.append(fold("0.17.5: what the planted bookmarks loaded in a fresh disposable (Firefox 162.0, ESR, Tor Browser)", a))

    b = [head]
    for name in ("tabs-patched-ascii-B-after-open.json", "tabs-gap-esr-patched-clean.json", "tabs-gap-tb-patched-clean.json"):
        lines, msgs = tab_lines(name)
        b += [""] + lines + [re.sub(r"\{[0-9a-f-]{36}\}", "{...}", m)[:160] for m in msgs[:2]]
    b += [""] + log_lines("patched-ascii.log", PWNED)
    parts.append(fold("With the patch: the same URLs sent to the disposable, past the bookmark filter, in all three browsers", b))

    c = [head]
    lines, _ = tab_lines("tabs-revert-after-open.json")
    c += lines + [""] + log_lines("revert-utf8.log", [r"qubes-split-browser-0\.17\.5", r"^215:"] + PWNED)
    parts.append(fold("0.17.5 reinstalled after the patched run (Firefox 162.0)", c))

    d = []
    for name, label in (("gap-stock-utf8.log", "0.17.5"), ("gap-patched-utf8.log", "with the patch"),
                        ("gap-revert-utf8.log", "0.17.5 reinstalled")):
        d.append(f"# {label}: logs/{name}")
        d += log_lines(name, [r"qubes-split-browser-0\.17\.5-\d", r"STORE_MATCH", r"RAW_BYTES", r"MATCH_COUNT"])
        d.append("")
    d += ["# login request for a javascript: URL"]
    d += log_lines("gap-stock-utf8.log", [r"Name a login database entry"])
    d += log_lines("gap-patched-utf8.log", [r"BAD_LOGIN_NO_ROFI", r"no rofi window appeared"])
    parts.append(fold("UTF-8 mode: bytes stored in bookmarks.tsv, and the login prompt for a javascript: URL", d))

    e = log_lines("patched-ascii.log", [r"bookmarks\.tsv contains 'patched-ctrl-d'", r"disposable\$ ls -la ~/Downloads",
                                        r"^[0-9a-f]{64}\s+/home/user/Downloads", r"^[0-9a-f]{64}$", r"PRINT_OK", r"%PDF",
                                        r"fresh disposable after a real Ctrl-Shift-U"])
    e.append("# Ctrl-Shift-s: screenshots/patched-ctrl-shift-s-filecopy-prompt.png shows the dom0 copy prompt")
    e += log_lines("patched-utf8.log", [r"bookmarks\.tsv contains 'my page'", r"window title contains 'Caf'"])
    e += log_lines("gap-patched-utf8.log", [r"rofi visible .*Log into", r"/submit\?u="])
    parts.append(fold("Regression with the patch (Firefox 162.0)", e))

    f = []
    for arm, label in (("stock", "0.17.5"), ("patched", "with the patch"), ("reverted", "patch reverted")):
        f += [f"# {label}"] + (OUT / "harness" / f"arm-{arm}.log").read_text(encoding="utf-8").splitlines() + [""]
    parts.append(fold("Script tests on the stock, patched and reverted trees", f))

    text = VISIBLE.read_text(encoding="utf-8").rstrip() + "\n\n" + "\n".join(parts) + "\n" + FOOTER.read_text(encoding="utf-8")
    (OUT / "README.md").write_text(text, encoding="utf-8")
    print("README bytes", len(text.encode()))


if __name__ == "__main__":
    main()
