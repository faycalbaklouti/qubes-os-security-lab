#!/usr/bin/env python3
import ipaddress
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

W = Path("/srv/lanes/EXP-U53/work")
OUT = W / "proof" / "qubes-app-split-browser__bookmark-principal"
RES = [W / "results", W / "results-gaps"]

LOGS = [
    "stock-ascii.log", "stock-ascii-open.log", "principal-esr-stock.log", "principal-tb-stock.log",
    "gap-stock-utf8.log", "patched-ascii.log", "patched-utf8.log", "gap-esr-patched-clean.log",
    "gap-tb-patched-clean.log", "gap-patched-utf8.log", "revert-utf8.log", "gap-revert-utf8.log",
]
TABS = [
    "tabs-stock-ascii-B-after-open.json", "tabs-principal-esr-stock-sbjs-newtab.json",
    "tabs-principal-esr-stock-engine-null.json", "tabs-principal-tb-stock-sbjs-newtab.json",
    "tabs-principal-tb-stock-engine-null.json", "tabs-patched-ascii-B-after-open.json",
    "tabs-patched-regression-end.json", "tabs-patched-utf8-after-open-space-url.json",
    "tabs-gap-esr-patched-clean.json", "tabs-gap-tb-patched-clean.json", "tabs-revert-after-open.json",
]
SHOTS = [
    "stock-ascii-chooser.png", "stock-ascii-browser-after-open.png", "stock-utf8-fresh-chooser.png",
    "stock-bad-login-rofi.png", "principal-esr-stock-sbjs-newtab.png", "principal-tb-stock-sbjs-newtab.png",
    "patched-ascii-chooser.png", "patched-ascii-browser-after-open.png", "patched-ctrl-shift-s-filecopy-prompt.png",
    "patched-utf8-fresh-chooser.png", "patched-login-chooser.png", "patched-login-submitted.png",
    "gap-esr-patched-clean.png", "gap-tb-patched-clean.png", "revert-about-config-tab.png",
    "revert-file-passwd-tab.png", "revert-utf8-fresh-chooser.png",
]
ROFI_SHOTS = {
    "stock-ascii-chooser.png", "stock-utf8-fresh-chooser.png", "stock-bad-login-rofi.png", "patched-ascii-chooser.png",
    "patched-utf8-fresh-chooser.png", "patched-login-chooser.png", "patched-login-submitted.png",
    "revert-utf8-fresh-chooser.png",
}
SCRUB = [
    (re.compile(r"lab=u53 \(aws3, nested Qubes OS 4\.3\.2, KSM on at L0\)"),
     "system: Qubes OS 4.3.2 as a KVM guest, KSM on at the KVM host"),
    (re.compile(r"e2e-exp-u53-persist2"), "persist2"),
    (re.compile(r"e2e-exp-u53-persist"), "persist"),
    (re.compile(r"e2e-exp-u53-esr-dvm"), "debian-esr-dvm"),
    (re.compile(r"e2e-exp-u53-tb-dvm"), "whonix-dvm"),
    (re.compile(r"e2e-exp-u53-dvm"), "fedora-dvm"),
    (re.compile(r"/srv/e2e/u53/"), "./"),
    (re.compile(r"/root/e2e-u53/"), "/root/test/"),
    (re.compile(r"\baws3\b"), "kvm-host"),
]
LEAKS = [
    re.compile(r"\be2e-[a-z0-9]+-[\w-]+"), re.compile(r"\b(?:aws\d?|e2e\d|perf\dbm|<local-dispvm>|qdb-test|qperf)\b", re.I),
    re.compile(r"/srv/(?:e2e|qubes-lab|lanes)|/tmp/opencode|/root/e2e"), re.compile(r"\bEXP-U\d+"),
    re.compile(r"\bi-0[0-9a-f]{8,17}\b"),
]


def find(name):
    for d in RES:
        p = d / name
        if p.exists():
            return p
    return None


def scrub_text(text):
    for pat, rep in SCRUB:
        text = pat.sub(rep, text)
    return text


def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    for sub in ("logs", "tabs", "screenshots", "patch", "harness"):
        (OUT / sub).mkdir(parents=True)
    missing = []
    for group, names in (("logs", LOGS), ("tabs", TABS)):
        for name in names:
            src = find(name)
            if not src:
                missing.append(name)
                continue
            (OUT / group / name).write_text(scrub_text(src.read_text(encoding="utf-8", errors="replace")),
                                            encoding="utf-8")
    sys.path.insert(0, str(W))
    import redact_titlebar
    for name in SHOTS:
        src = find(name)
        if not src:
            missing.append(name)
            continue
        dst = OUT / "screenshots" / name
        if name in ROFI_SHOTS:
            print("redacted", name, redact_titlebar.redact(str(src), str(dst)))
        else:
            shutil.copy2(src, dst)
    for p in sorted((W / "series-v2").iterdir()):
        shutil.copy2(p, OUT / "patch" / p.name)
    shutil.copy2(W / "test_split_browser_unit.py", OUT / "harness" / "test_split_browser_unit.py")
    for arm in ("stock", "patched", "reverted"):
        r = subprocess.run([sys.executable, str(W / "test_split_browser_unit.py"), str(W / f"repo-{arm}")],
                           capture_output=True, text=True)
        tree = subprocess.run(["git", "-C", str(W / f"repo-{arm}"), "rev-parse", "--short", "HEAD^{tree}"],
                              capture_output=True, text=True).stdout.strip()
        (OUT / "harness" / f"arm-{arm}.log").write_text(
            f"$ python3 test_split_browser_unit.py <checkout, tree {tree}>\n{r.stdout}exit status {r.returncode}\n",
            encoding="utf-8")
    sc = subprocess.run("./scripts/run-shellcheck", cwd=W / "repo-patched", shell=True, capture_output=True, text=True)
    (OUT / "harness" / "shellcheck-patched.log").write_text(
        f"$ ./scripts/run-shellcheck\n{sc.stdout}{sc.stderr}exit status {sc.returncode}\n", encoding="utf-8")
    for helper in ("mn.py", "inspect_tabs.js"):
        (OUT / "harness" / helper).write_text(scrub_text((W / helper).read_text(encoding="utf-8")), encoding="utf-8")
    deny = []
    dl = Path(os.path.expanduser("~/.config/qubes-style-denylist"))
    if dl.exists():
        deny = [ln.strip().lower() for ln in dl.read_text().splitlines() if ln.strip() and not ln.startswith("#")]
    problems = []
    for p in OUT.rglob("*"):
        if p.is_file() and p.suffix != ".png":
            text = p.read_text(encoding="utf-8", errors="replace")
            for pat in LEAKS:
                for m in pat.finditer(text):
                    problems.append(f"{p.relative_to(OUT)}: {m.group(0)}")
            low = text.lower()
            for entry in deny:
                if entry in low:
                    problems.append(f"{p.relative_to(OUT)}: denylist entry #{deny.index(entry) + 1}")
            for m in re.finditer(r"(?<![\w.])(\d{1,3}(?:\.\d{1,3}){3})(?![\w.])", text):
                try:
                    ip = ipaddress.ip_address(m.group(1))
                except ValueError:
                    continue
                if not (ip.is_loopback or ip.is_private or ip.is_link_local or ip.is_unspecified):
                    problems.append(f"{p.relative_to(OUT)}: public IP {ip}")
    print("MISSING:", missing or "none")
    print("LEAK CHECK:", "clean" if not problems else f"{len(problems)} findings")
    for line in sorted(set(problems))[:40]:
        print("  ", line)
    total = sum(f.stat().st_size for f in OUT.rglob("*") if f.is_file())
    print("FILES:", sum(1 for f in OUT.rglob("*") if f.is_file()), "BYTES:", total)


if __name__ == "__main__":
    main()
