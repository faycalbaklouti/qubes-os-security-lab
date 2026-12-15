import re
import shutil
from pathlib import Path

W = Path("/srv/lanes/EXP-U14-VER-R2/work")
LAB = W / "labout"
SHOTS = W / "shots"
OUT = W / "out" / "proof-for-publish"
LAB_SCRIPTS = ["chain.sh", "setup-lab2.sh", "install-rpm.sh", "asg.py"]
HOST_SCRIPTS = [W / "lab/host/shotd-lab2.sh", W / "ctr-run/prep-src.sh", W / "ctr-run/rpm-build.sh",
                W / "ctr-run/unit.sh", W / "ctr-run/run-all.sh", W / "ctr-run/rpmcheck.sh",
                W / "ctr-run/mergecheck.sh"]


def lines_from(text, start, end=None):
    lines = text.splitlines()
    out, on = [], False
    for line in lines:
        if line.startswith(start):
            on = True
        elif on and end is not None and line.startswith(end):
            break
        if on:
            out.append(line)
    return "\n".join(out) + "\n"


def packages_log(name):
    parts = [("setup (lab state before the run)", LAB / "setup.log")]
    for tag, label in (("stock1", "official packages, first run"), ("pr", "the PR build"),
                       ("stock2", "official packages again"), ("final", "after the run")):
        if tag == "pr":
            parts.append(("install of the PR builds", LAB / "re/install-pr.log"))
        if tag == "stock2":
            parts.append(("install of the official packages", LAB / "re/install-stock2.log"))
        if tag == "final":
            parts.append(("install of the official 4.3.26 again after the 4.3.24 check", LAB / "re/install-final.log"))
        parts.append((f"package state, {label}", LAB / f"re/{tag}-packages.log"))
    rpmcheck = (W / "logs/rpmcheck.log").read_text()
    key = "== qm:" if name == "qm" else "== dlm:"
    other = "== dlm:" if name == "qm" else "== qubesmanager/resources.py"
    text = ""
    for title, path in parts:
        text += f"######## {title} ({path.name})\n{path.read_text()}\n"
    text += "######## payload of the test build against the official package (rpmcheck.sh, on the build host)\n"
    text += rpmcheck.splitlines()[0] + "\n" + lines_from(rpmcheck, key, other)
    if name == "qm":
        text += lines_from(rpmcheck, "== qubesmanager/resources.py", "RPMCHECK_DONE")
    sha = (LAB / "swap-lines.log").read_text()
    text += f"######## /root/e2e/SWAP.log lines of this run\n{sha}\n"
    return text


def unit_log(repo):
    ctr = (W / "logs/ctr-run.log").read_text()
    head = "\n".join(l for l in ctr.splitlines()[:1]) + "\n"
    deps = lines_from(ctr, "core-admin-client main", "=== RPM builds")
    r43 = (W / "logs/unit-release43.log").read_text()
    r43_part = r43.splitlines()[0] + "\n" + lines_from(r43, f"=== {repo}:", "=== qubes-desktop-linux-manager:" if repo == "qubes-manager" else "R43_DONE")
    return head + deps + lines_from(ctr, f"=== {repo}:", "=== qubes-desktop-linux-manager:" if repo == "qubes-manager" else "ALL_DONE") + "\n" + r43_part


def merge_log(repo):
    m = (W / "logs/merge-check.log").read_text()
    m = "\n".join(l for l in m.splitlines() if not re.match(r"^(fatal|Use '--'|'git <command)", l)) + "\n"
    end = "== qubes-desktop-linux-manager" if repo == "qubes-manager" else "MERGECHECK_DONE"
    return m.splitlines()[0] + "\n" + lines_from(m, f"== {repo} ", end)


def build(folder, name, repo, tlog, shots, patch_dir, scripts):
    d = OUT / folder
    if d.exists():
        shutil.rmtree(d)
    for sub in ("logs", "shots", "patches", "scripts"):
        (d / sub).mkdir(parents=True)
    for n, tag in ((1, "stock1"), (2, "pr"), (3, "stock2")):
        label = {1: "official", 2: "with-the-commit", 3: "official-again"}[n]
        shutil.copy(LAB / f"re/{tag}-{tlog}.log", d / f"logs/{n}-{label}.log")
        for dst, src in shots.items():
            shutil.copy(SHOTS / f"{tag}-{src}.png", d / f"shots/{n}-{label}-{dst}.png")
    (d / "logs/packages.log").write_text(packages_log(name))
    (d / "logs/unit-tests.log").write_text(unit_log(repo))
    (d / "logs/merge-check.log").write_text(merge_log(repo))
    for p in (W / "out/patches" / patch_dir).glob("*.patch"):
        shutil.copy(p, d / "patches" / p.name)
    for s in scripts + LAB_SCRIPTS:
        shutil.copy(W / "lab/dom0" / s, d / "scripts" / s)
    for s in HOST_SCRIPTS:
        shutil.copy(s, d / "scripts" / s.name)
    print(folder, sorted(str(p.relative_to(d)) for p in d.rglob("*") if p.is_file()))


build("QubesOS__qubes-manager__settings-pci-strict-reset-5554", "qm", "qubes-manager", "t02",
      {"dialog": "strict-off-strict-reset-dialog-1"}, "qubes-manager-5554", ["t02.py", "run-t02.sh"])
build("QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753", "dlm",
      "qubes-desktop-linux-manager", "t04",
      {"update-proxy": "updatevm-1-after-apply", "exceptions": "none-checker-exceptions-1-after-apply",
       "memory": "mem-1-after-first-apply"},
      "qubes-desktop-linux-manager-8753", ["t04.py", "run-t04.sh"])
