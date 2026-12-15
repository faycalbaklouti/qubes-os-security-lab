#!/usr/bin/python3
# Builds traces.md (collapsed verbatim traces) per kit and composes pr.md / issue.md
# = <name>-summary.md (without the AI line) + traces + AI line.
import os, re, sys
L = "/srv/qubes-lab/runs/completion-20261212/K1a-e2e-qubes-kits"
OLD = "/srv/qubes-lab/runs/completion-20261212"
AI = "Written with AI assistance."

def rd(p):
    return open(p, encoding="utf-8", errors="replace").read().rstrip("\n")

def block(title, text, lang="text"):
    return f"<details><summary>{title}</summary>\n\n````{lang}\n{text}\n````\n</details>\n"

def sections(log):
    """split a log on '### ' headers -> list of (header, text including header)"""
    out, cur, head = [], [], None
    for line in rd(log).split("\n"):
        if line.startswith("### "):
            if cur: out.append((head, "\n".join(cur).strip("\n")))
            cur, head = [line], line[4:]
        else:
            cur.append(line)
    if cur: out.append((head, "\n".join(cur).strip("\n")))
    return out

def compose(kit, names, traces):
    d = f"{L}/kits/{kit}"
    open(f"{d}/traces.md", "w").write(traces)
    for n in names:
        s = rd(f"{d}/{n}-summary.md")
        if s.endswith(AI): s = s[: -len(AI)].rstrip()
        open(f"{d}/{n}.md", "w").write(s + "\n\n" + traces + "\n" + AI + "\n")

def i1():
    P = f"{L}/proof/i-1"
    secs = sections(f"{P}/run.log")
    get = lambda pat: "\n\n".join(t for h, t in secs if h and re.search(pat, h))
    t = "### Traces\n\nAll from one run on Qubes OS 4.3.2 on real hardware (`run.sh` below). Raw log: <PROOF_URL>/run.log\n\n"
    t += block("Environment and install of the shipped package (1.3.1-1.fc41)", get("environment|install pamtester"))
    t += block("Before: shipped yk-auth, all cases (Y = YubiKey, N = NitroKey3)", get("BEFORE") + "\n\n" + secs[[h for h, _ in secs].index("CLI transcript: shipped key file, no YubiKey")][1])
    after_idx = [i for i, (h, _) in enumerate(secs) if h and h.startswith("AFTER")][0]
    t += block("After: patched build, all cases (same table, includes the regression cases Y5, Y6, Y8, N3, N4)", get("install patched build") + "\n\n" + secs[after_idx][1] + "\n\n" + secs[after_idx + 1][1])
    t += block("dom0 restored afterwards", get("restore dom0"))
    t += block("Test script run in dom0 (run.sh)", rd(f"{P}/run.sh"), "bash")
    t += block("Token stand-ins installed in the throwaway USB-role qube", rd(f"{P}/usb-qube-standin-setup.sh"), "sh")
    t += block("Supporting: same cases in a Fedora 41 container, and shellcheck", rd(f"{OLD}/L1a-yubikey-remote-splitgpg/kits/i-1/logs/pam-before-after.log") + "\n\n$ shellcheck bin/yk-auth   (before / after)\n" + rd(f"{OLD}/L1a-yubikey-remote-splitgpg/kits/i-1/logs/shellcheck-base.txt") + "\n" + rd(f"{OLD}/L1a-yubikey-remote-splitgpg/kits/i-1/logs/shellcheck-work.txt"))
    compose("i-1", ["pr"], t)

def i4():
    P = f"{L}/proof/i-4"
    t = "### Traces\n\nBetween real qubes on Qubes OS 4.3.2 (real hardware). Scripts: `setup-once.sh`, `lib.sh`, `phase.sh`, `bypass.sh`. Raw logs: <PROOF_URL>\n\n"
    t += block("Before: qubes-gpg-split 2.0.87 as shipped in the fedora-44 template (reproduction, clean-up attempts, regression)", rd(f"{P}/phase-shipped.log"))
    t += block("Before: build of main 7cf7339 (2.0.89)", rd(f"{P}/phase-main.log"))
    t += block("After: build of the patch (reproduction and regression)", rd(f"{P}/phase-patched.log"))
    t += block("After: patched backend, client A uses an unpatched client binary", rd(f"{P}/phase-patched-bypass.log"))
    t += block("Scripts (lib.sh, phase.sh, bypass.sh, selfcheck.sh)", "\n\n".join(f"==> {f} <==\n" + rd(f"{P}/{f}") for f in ["setup-once.sh", "lib.sh", "phase.sh", "bypass.sh", "selfcheck.sh"]), "bash")
    t += block("Supporting: src/test_trust_options.py on main and with the patch (GnuPG 2.4.5 Fedora 41, 2.4.7 Debian 13)", "\n\n".join(rd(f"{OLD}/L1a-yubikey-remote-splitgpg/kits/i-4/logs/{f}") for f in ["f41-before-after.log", "trixie-before-after.log", "f41-final-commit.log"]))
    compose("i-4", ["issue", "pr"], t)


def codewhitesec__qubes_keepass():
    k = "codewhitesec__qubes-keepass"; P = f"{L}/proof/{k}"; O = f"{OLD}/L3c-community-13/kits/{k}/logs"
    secs = sections(f"{P}/kp-run.log")
    get = lambda pat: "\n\n".join(t for h, t in secs if h and re.search(pat, h))
    t = "### Traces\n\nOne run on Qubes OS 4.3.2 on real hardware, Xfce/xfwm4 (`kp-run.sh` below). Raw logs, whole-screen captures and the recording: <PROOF_URL>\n\n"
    t += block("Environment, vault check and the diff under test", get("environment|vault"))
    t += block("Before: upstream script (bash -x), then the app qube's clipboard", get("^stock"))
    t += block("After: patched script (bash -x), rofi, Return, clipboard, clear after timeout", get("^patched"))
    t += block("Test scripts (kp-run.sh, kp-shot.sh, vault-setup.sh)", "\n\n".join(f"==> {f} <==\n" + rd(f"{P}/{f}") for f in ["kp-run.sh", "kp-shot.sh", "vault-setup.sh"]), "bash")
    t += block("Supporting: real xfwm4 4.18.0 and i3 4.24 under Xvfb in a Fedora 41 container (qvm-run stubbed)", "\n\n".join(f"==> {f} <==\n" + rd(f"{O}/{f}") for f in ["pre-fix-xfwm4.log", "post-fix-xfwm4.log", "pre-fix-i3.log", "post-fix-i3.log", "shellcheck.log"]))
    compose(k, ["pr"], t)

def nil0x42__qubes_screenshooter():
    k = "nil0x42__qubes-screenshooter"; P = f"{L}/proof/{k}"; O = f"{OLD}/L3c-community-13/kits/{k}/logs"
    secs = sections(f"{P}/ss-run.log")
    get = lambda pat: "\n\n".join(t for h, t in secs if h and re.search(pat, h))
    t = "### Traces\n\nOne run in a real Qubes OS 4.3.2 dom0 (`ss-run.sh` and `shot.sh` below). Raw log, whole-screen captures and received files: <PROOF_URL>\n\n"
    t += block("Environment and state A (xwininfo + ImageMagick installed): upstream and patched", get("environment|state A|^A-all"))
    t += block("State B (no xwininfo): upstream and patched", get("state B|^B-no"))
    t += block("State C (no ImageMagick): upstream and patched", get("state C|^C-no"))
    t += block("dom0 restored", get("restore"))
    t += block("Test scripts (ss-run.sh, shot.sh)", "\n\n".join(f"==> {f} <==\n" + rd(f"{P}/{f}") for f in ["ss-run.sh", "shot.sh"]), "bash")
    t += block("Supporting: same cases under Xvfb with real xfwm4 in a Fedora 41 container", "\n\n".join(f"==> {f} <==\n" + rd(f"{O}/{f}") for f in sorted(os.listdir(O))))
    compose(k, ["pr"], t)

if __name__ == "__main__":
    for k in sys.argv[1:]:
        globals()[k.replace("-", "_").replace("i_", "i")]()
