#!/usr/bin/env python3
import ast, re, shutil, sys
from pathlib import Path

W = Path("/srv/lanes/EXP-U51")
OUT = W / "out" / "proof-for-publish"
LOGS = W / "lab" / "logs"
SCRIPTS = W / "lab" / "scripts"

FOLDERS = {
    "QubesOS__qubes-doc__gui-domain-admin-rights": ("finding-01", ["20-guiA.log", "20-guiA-highstate-full.log", "21-guiBC.log", "22-gui-arms.log"], ["20-guiA", "21-guiBC", "22-gui-arms"]),
    "QubesOS__qubes-doc__usb-controller-address": ("finding-02", ["31-usb-bdf.log", "32-usb-arms.log", "37-usb-flow.log", "incident-com1-excerpt.txt"], ["31-usb-bdf", "32-usb-arms", "37-usb-flow"]),
    "QubesOS__qubes-mgmt-salt-dom0-virtual-machines__highstate-input-policy": ("finding-03", ["21-guiBC.log", "21-guiB-highstate.log"], ["21-guiBC"]),
    "QubesOS__qubes-doc__templates-updates-proxy": ("finding-04", ["50-template-proxy.log"], ["50-template-proxy"]),
    "forum__11786__arkenfox-autoconfig": ("finding-05", ["111-arkenfox.log"], ["111-arkenfox"]),
    "QubesOS__qubes-doc__vm-update-restart": ("finding-06", ["60-vmupdate-src.log", "80-vmupdate.log", "84-vmupdate-isolated.log", "87-vmupdate-restart-clean.log", "87b-vmupdate-restart-clean.log"], ["80-vmupdate", "84-vmupdate-isolated", "87-vmupdate-restart-clean", "87b-vmupdate-restart-clean"]),
    "forum__38868__live-mode-persistence-claim": ("finding-07", [], []),
    "forum__19071__kali-archive-key": ("finding-08", ["kali-key-check.log"], ["kali-key-check"]),
    "QubesOS__qubes-doc__vm-kernels-pvgrub": ("finding-09", ["103-pvgrub.log", "pvgrub-repo-check.log"], ["103-pvgrub"]),
    "QubesOS__qubes-doc__vm-kernels-in-vm-options": ("finding-10", ["85-kernel-clone.log", "86-kernel-cmdline.log", "88-kernel-cmdline-patched.log"], ["85-kernel-clone", "86-kernel-cmdline", "88-kernel-cmdline-patched"]),
}

SUBS = [
    (r"nested lab u51 on aws4, KSM on at L0", "nested Qubes OS 4.3.2 lab, KSM on at L0"),
    (r"private nested Qubes OS 4\.3\.2 lab `u51` on aws4", "private nested Qubes OS 4.3.2 lab"),
    (r"lab on the aws main host", "lab on a second KVM host"),
    (r"the private lab `u51` on aws4", "the private nested lab"),
    (r"u51grub\(by\)\?opt", "testgrub(by)?opt"),
    (r"a Linux host \(aws2, ", "a Linux host ("),
    (r"the lab dom0 \(`u51`, ", "the lab dom0 ("),
    (r"## Live run \(lab `u51`, ", "## Live run (private nested lab, "),
    (r"/root/e2e-exp-u51/?", "<workdir>/"),
    (r"/root/completion-20261212/EXP-U51/?", "<workdir>/"),
    (r"/srv/lanes/EXP-U51/?", "<workdir>/"),
    (r"/root/u51-", "/root/test-"),
    (r"/srv/e2e/u51/[^\s'\"]*", "<lab>"),
    (r"qubes-lab-aws2", "linux-host"),
    (r"\baws4\b", "the KVM host"),
    (r"\baws2\b", "a Linux host"),
    (r"e2e-exp-u51-", "test-"),
    (r"e2e-exp-u51\b", "test"),
    (r"\bu51-lab-stick\b", "lab-stick"),
    (r"98-u51-lab\.rules", "98-lab.rules"),
    (r"/run/u51-", "/run/test-"),
    (r"/tmp/u51-", "/tmp/test-"),
    (r"\bu51\.(demo|service)\b", r"test.\1"),
    (r"\bu51(marker|data|dom0opt|grubopt|grubbyopt)\b", r"test\1"),
    (r"u51-vg", "test-vg"),
    (r"U51STICK", "TESTSTICK"),
    (r"U51SECONDDISK", "SECONDDISK"),
    (r"=== EXP-U51 ", "=== "),
    (r"\bEXP-U51\b", "this audit"),
    (r"EXP-U25 finding 03", "an earlier finding"),
    (r"\bEXP-U(23|28|30|48)\b", "an earlier audit pass"),
    (r"\bu51-(usb-controller-address|gui-domain-admin-rights|templates-proxy|vm-update-restart|vm-kernels-pvgrub|vm-kernels-cmdline)\b", r"\1"),
    (r"\b(j2-pdf|l1b-[a-z0-9]+|qdb-test|qrx-[a-z0-9]+)\b", "other-lab-qube"),
]
NOTE = ("\n\n---\n\nLab host names, internal paths and test-qube names in this folder were replaced with neutral ones "
        "(`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.\n")
LAB_IP = re.compile(r"\b(?!10\.137\.|10\.138\.|10\.139\.|127\.|0\.0\.|192\.0\.2\.|198\.51\.100\.|203\.0\.113\.)(\d{1,3}\.){3}\d{1,3}\b")

BASE_IMAGE_NAMES = re.compile(r"\b(j2-pdf|l1b-[a-z0-9]+|qdb-test|qrx-[a-z0-9]+|qperf[a-z0-9-]*|<local-dispvm>)\b")
KEEP_QUBE = re.compile(r"^(sys-|default-|test-|fedora-|debian-|whonix-|anon-whonix$|personal$|work$|untrusted$|vault$)")

def filter_name_lists(text):
    out = []
    for line in text.splitlines(keepends=True):
        s = line.strip()
        if s.startswith("['") and s.endswith("']"):
            try:
                names = ast.literal_eval(s)
            except (ValueError, SyntaxError):
                out.append(line)
                continue
            kept = [n for n in names if KEEP_QUBE.match(n)]
            out.append(f"{kept}  (list filtered to the stock qubes; {len(names) - len(kept)} other lab qubes left out)\n")
        else:
            out.append(line)
    return "".join(out)

def scrub(text):
    for a, b in SUBS:
        text = re.sub(a, b, text)
    return filter_name_lists(text)

def fill_poc(finding, logs, scripts):
    """Lane copy (not scrubbed): raw logs and the scripts that produced them, next to report.md."""
    poc = W / "out" / finding / "poc"
    if poc.exists():
        shutil.rmtree(poc)
    poc.mkdir()
    for f in logs:
        if (LOGS / f).exists():
            shutil.copy2(LOGS / f, poc / f)
    for s in scripts:
        src = next((c for c in (SCRIPTS / f"{s}.body.sh", SCRIPTS / f"{s}.sh") if c.exists()), None)
        if src is not None:
            shutil.copy2(src, poc / f"{s}.sh")
    if not logs:
        (poc / "README.md").write_text("No lab run for this finding: it rests on reading the sources named in ../report.md.\n")


def main():
    problems = []
    for name, (finding, logs, scripts) in FOLDERS.items():
        fill_poc(finding, logs, scripts)
        dst = OUT / name
        if dst.exists():
            shutil.rmtree(dst)
        dst.mkdir(parents=True)
        if logs:
            (dst / "logs").mkdir()
        report = (W / "out" / finding / "report.md").read_text()
        (dst / "README.md").write_text(scrub(report).rstrip() + NOTE)
        for f in logs:
            src = LOGS / f
            if not src.exists():
                problems.append(f"{name}: missing log {f}")
                continue
            if src.suffix == ".png":
                shutil.copy2(src, dst / "logs" / f)
            else:
                (dst / "logs" / f).write_text(scrub(src.read_text(errors="replace")))
        if scripts:
            (dst / "scripts").mkdir()
        for s in scripts:
            cands = [SCRIPTS / f"{s}.body.sh", SCRIPTS / f"{s}.sh"]
            src = next((c for c in cands if c.exists()), None)
            if src is None:
                problems.append(f"{name}: missing script {s}")
                continue
            (dst / "scripts" / f"{s}.sh").write_text(scrub(src.read_text(errors="replace")))
        pdir = W / "out" / finding / "patch"
        if pdir.exists():
            (dst / "patch").mkdir()
            for p in pdir.glob("*.patch"):
                (dst / "patch" / p.name).write_text(scrub(p.read_text()))
        for f in dst.rglob("*"):
            if f.is_file() and f.suffix != ".png":
                t = f.read_text(errors="replace")
                for m in LAB_IP.finditer(t):
                    problems.append(f"{f.relative_to(OUT)}: address {m.group(0)}")
                for m in BASE_IMAGE_NAMES.finditer(t):
                    problems.append(f"{f.relative_to(OUT)}: lab qube name {m.group(0)}")
                for bad in ("aws", "EXP-U", "u51", "/srv/lanes", "/srv/qubes-lab", "/srv/e2e", "/root/completion", "completion-2026"):
                    if bad in t:
                        problems.append(f"{f.relative_to(OUT)}: contains {bad!r}")
    print("\n".join(sorted(set(problems))) or "no problems")

main()
