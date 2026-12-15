#!/usr/bin/env python3
"""Assemble the two proof folders in the lane dir on aws from raw/ and scripts/,
generate traces.md, and check that the lines quoted in the READMEs are in the logs."""
import pathlib
import re
import shutil
import subprocess
import sys

LANE = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
RAW, SCR, OUT = LANE / "raw", LANE / "scripts", LANE / "out"
A, B = RAW / "lab/lab-a", RAW / "lab/lab-b"
MAIN = LANE / "proof/QubesOS__qubes-core-qrexec__remotevm-transport-target"
VERD = LANE / "proof/advisory-20-remotevm-dispvm-live-verdicts"
for d in (MAIN, VERD):
    if d.exists():
        shutil.rmtree(d)


def cp(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)


def text(p):
    return pathlib.Path(p).read_text(errors="replace")


for arm, names in {
    "arm1-stock": ["arm1-stock-G1-filecopy-named-remotevm.txt", "arm1-stock-G2-filecopy-default-target.txt",
                   "arm1-stock-G3-filecopy-two-systems.txt", "arm1-stock-G4-local-ask.txt",
                   "remotevm-cases.txt", "two-systems-cases.txt", "must-keep-working.txt"],
    "arm1b-stock-rebuild": ["install.txt", "regression-test.txt"],
    "arm2-fixed": ["install.txt", "arm2-fixed-G1-filecopy-named-remotevm.txt", "arm2-fixed-G2-filecopy-default-target.txt",
                   "arm2-fixed-G3-filecopy-two-systems.txt", "arm2-fixed-G4-local-ask.txt",
                   "remotevm-cases.txt", "two-systems-cases.txt", "must-keep-working.txt"],
    "arm3-reverted": ["install.txt", "arm3-reverted-G1-filecopy-named-remotevm.txt", "remotevm-cases.txt", "two-systems-cases.txt"],
}.items():
    for n in names:
        cp(A / "logs" / arm / n, MAIN / "logs" / arm / n)
    bdir = B / "logs" / arm
    if bdir.exists():
        for f in sorted(bdir.iterdir()):
            cp(f, MAIN / "logs" / arm / f.name)
for f in sorted((A / "logs/three-arm-sequence").iterdir()):
    cp(f, MAIN / "logs/three-arm-sequence" / f.name)
cp(A / "logs/limits-official/limits.txt", MAIN / "logs/limits-official/limits.txt")
for f in sorted((B / "logs/kit").iterdir()):
    if f.name != "progress":
        cp(f, MAIN / "logs/rerun-kit-on-second-system" / f.name)
for f in sorted((RAW / "build/unit").iterdir()):
    cp(f, MAIN / "logs/unit" / f.name)
for f in sorted((RAW / "build/build").iterdir()):
    cp(f, MAIN / "logs/rpm-build" / f.name)
cp(A / "logs/environment/versions.txt", MAIN / "logs/environment/versions-calling-system.txt")
cp(B / "logs/environment/versions.txt", MAIN / "logs/environment/versions-second-system.txt")
cp(RAW / "lab/host/RPM-SHA256SUMS", MAIN / "logs/environment/rpm-sha256sums-as-installed.txt")
(MAIN / "logs/environment/lab-host.txt").write_text(
    "KSM at the lab host (/sys/kernel/mm/ksm/run): " + text(RAW / "lab/host/ksm-run.txt").strip() + "\n")
for s in ["arm1-stock-G1-filecopy-named-remotevm", "arm2-fixed-G1-filecopy-named-remotevm",
          "arm3-reverted-G1-filecopy-named-remotevm", "arm1-stock-G3-filecopy-two-systems",
          "arm2-fixed-G3-filecopy-two-systems"]:
    cp(RAW / "lab/shots" / f"{s}.png", MAIN / "screenshots" / f"{s}.png")
for n in ["repro-setup.sh", "repro-run.sh", "repro-cleanup.sh", "test.Relay"]:
    cp(SCR / n, MAIN / "rerun-kit" / n)
for n in ["test.Relay", "qubesair.SSHProxy", "rendezvous.py", "qtype.py", "poc-lib.sh", "poc-h0201-noninteractive.sh",
          "poc-regression.sh", "poc-air.sh", "poc-limits.sh", "swap-rpm.sh", "run-arm.sh", "three-arm-sequence.sh",
          "kit-three-arms.sh", "gui-evidence.sh", "gui-evidence-b.sh", "build-all.sh", "rpm-inner.sh", "ci-inner.sh",
          "ci-f41.sh", "setup-a-ssh.sh", "setup-b-ssh-1.sh", "setup-b-ssh-2.sh", "env-dump.sh"]:
    cp(SCR / n, MAIN / "setup" / n)
cp(A / "files/30-adv20.policy.installed", MAIN / "setup/policy-calling-system.policy")
cp(SCR / "30-adv20-b.policy", MAIN / "setup/policy-second-system.policy")
cp(A / "setup-a.log", MAIN / "setup/setup-calling-system.log")
cp(B / "setup-b.log", MAIN / "setup/setup-second-system.log")
cp(OUT / "LAB-SETUP.md", MAIN / "setup/LAB-SETUP.md")
for n in ["remotevm-transport-target-main.patch", "remotevm-transport-target-r43.patch"]:
    cp(LANE / "patches" / n, MAIN / "patches" / n)
cp(OUT / "proof-main-README.md", MAIN / "README.md")

cp(A / "logs/arm1-stock/remotevm-cases.txt", VERD / "logs/remotevm-cases-official.txt")
cp(A / "logs/other-findings/part-b-impact.txt", VERD / "logs/part-b-impact.txt")
raw = (A / "logs/other-findings/part-b-updatevm.txt").read_bytes()
clean = "".join(ch if (ch == "\n" or 32 <= ord(ch) < 127) else "^@" if ch == "\x00" else "?" for ch in raw.decode("latin-1"))
(VERD / "logs").mkdir(parents=True, exist_ok=True)
(VERD / "logs/part-b-updatevm.txt").write_text(
    clean + "\n(note: non-printable bytes written by the unpacker are shown as ^@ and ?)\n")
cp(A / "logs/other-findings/dom0-qrexec-log-for-relay.tail.txt", VERD / "logs/dom0-qrexec-log-for-relay.tail.txt")
cp(A / "logs/other-findings/dispvm-token-cases.txt", VERD / "logs/dispvm-token-cases.txt")
cp(A / "logs/other-findings/other-findings-ask-offers-denied-dispvm-template.txt", VERD / "logs/ask-offers-denied-dispvm-template.txt")
cp(A / "logs/other-findings/other-findings-ask-offers-denied-dom0.txt", VERD / "logs/ask-offers-denied-dom0.txt")
cp(RAW / "lab/shots/other-findings-ask-offers-denied-dispvm-template.png", VERD / "screenshots/ask-offers-denied-dispvm-template.png")
cp(RAW / "lab/shots/other-findings-ask-offers-denied-dom0.png", VERD / "screenshots/ask-offers-denied-dom0.png")
cp(LANE / "patches/remotevm-dom0-policy-source-main.patch", VERD / "patches/remotevm-dom0-policy-source-main.patch")
for n in ["poc-lib.sh", "poc-h0203-h0204.sh", "ask-targets.py", "poc-partb.sh", "partb-probe.py", "poc-partb-updatevm.sh",
          "poc-h0201-noninteractive.sh"]:
    cp(SCR / n, VERD / "setup" / n)
cp(A / "files/30-adv20.policy.installed", VERD / "setup/policy-calling-system.policy")
cp(A / "logs/environment/versions.txt", VERD / "logs/versions.txt")
cp(OUT / "proof-verdicts-README.md", VERD / "README.md")

def block(title, parts):
    body = []
    for label, path, flt in parts:
        t = text(path)
        if flt:
            t = flt(t)
        body.append(f"# {label}\n{t.rstrip()}\n")
    return f"<details><summary>{title}</summary>\n\n```\n" + "\n".join(body).rstrip() + "\n```\n\n</details>\n"


def from_marker(marker):
    return lambda t: t[t.index(marker):] if marker in t else t


L = MAIN / "logs"
t3 = L / "three-arm-sequence"
traces = [
    block("Before: official qubes-core-qrexec-4.3.15-1.fc41", [
        ("file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt", L / "arm1-stock/arm1-stock-G1-filecopy-named-remotevm.txt", None),
        ("qvm-copy with no target, RemoteVM entered in the prompt (qubes-issues#10914)", L / "arm1-stock/arm1-stock-G2-filecopy-default-target.txt", None),
        ("regression test (rerun-kit/repro-run.sh)", t3 / "1-official-regression-test.txt", None),
        ("two Qubes OS systems, qubesair.SSHProxy over SSH: calling system", L / "arm1-stock/arm1-stock-G3-filecopy-two-systems.txt", None),
        ("two Qubes OS systems: second system", L / "arm1-stock/arm1-stock-G3-filecopy-two-systems.b.txt", None),
    ]),
    block("After: 4.3.15 built with this change", [
        ("installing the packages", t3 / "2-install-fixed.txt", None),
        ("file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt", L / "arm2-fixed/arm2-fixed-G1-filecopy-named-remotevm.txt", None),
        ("qvm-copy with no target, RemoteVM entered in the prompt (qubes-issues#10914)", L / "arm2-fixed/arm2-fixed-G2-filecopy-default-target.txt", None),
        ("regression test (rerun-kit/repro-run.sh)", t3 / "2-fixed-regression-test.txt", None),
        ("two Qubes OS systems: calling system", L / "arm2-fixed/arm2-fixed-G3-filecopy-two-systems.txt", None),
        ("two Qubes OS systems: second system", L / "arm2-fixed/arm2-fixed-G3-filecopy-two-systems.b.txt", None),
    ]),
    block("Official packages installed again", [
        ("installing the packages", t3 / "3-install-official.txt", None),
        ("file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt", L / "arm3-reverted/arm3-reverted-G1-filecopy-named-remotevm.txt", None),
        ("regression test (rerun-kit/repro-run.sh)", t3 / "3-official-again-regression-test.txt", None),
    ]),
    block("Regression checks with this change (same results on the official package)", [
        ("local calls, dom0, @dispvm, direct RemoteVM calls", L / "arm2-fixed/must-keep-working.txt", None),
        ("ask rule with a local qube entered in the dom0 prompt", L / "arm2-fixed/arm2-fixed-G4-local-ask.txt", None),
    ]),
    block("Unit tests and lint", [
        ("./run-tests in a Fedora 41 container, main and this change", L / "unit/fedora41.log", from_marker("python Python")),
        ("project CI image (Fedora 45): policy tests, the three new tests in three arms, black, pylint",
         L / "unit/ci-image.log", lambda t: from_marker("python Python")(t).split("################ full ./run-tests")[0]),
    ]),
]
(MAIN / "traces.md").write_text("\n".join(traces))

def need(path, *subs):
    t = text(path)
    for s in subs:
        if s not in t:
            sys.exit(f"MISSING in {path.relative_to(LANE)}: {s!r}")


for arm, relay_arg, landed in (("arm1-stock", "a20-vault-remote", "a20-vault"), ("arm2-fixed", "a20-drop-remote", "a20-drop"),
                               ("arm3-reverted", "a20-vault-remote", "a20-vault")):
    p = L / arm / f"{arm}-G1-filecopy-named-remotevm.txt"
    need(p, "qubes.Filecopy+: a20-work -> a20-vault-remote: allowed to a20-drop-remote",
         f"executed: QUBESRPC test.Relay+{relay_arg}+qubes.Filecopy+ a20-work")
    t = text(p)
    sect = t[t.index("where the file landed"):]
    got = re.search(r"\[(a20-\w+)\]\$ find /home/user/QubesIncoming -type f\n\s+/home/user/QubesIncoming/", sect)
    assert got and got.group(1) == landed, (arm, got and got.group(1))
need(t3 / "1-official-regression-test.txt", "RESULT: FAIL", "qubes-core-qrexec-4.3.15-1.fc41.x86_64")
need(t3 / "2-fixed-regression-test.txt", "RESULT: PASS", "0adv20fix")
need(t3 / "3-official-again-regression-test.txt", "RESULT: FAIL", "qubes-core-qrexec-4.3.15-1.fc41.x86_64")
need(t3 / "3-install-official.txt", "rpm -V exit code 0", "15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e")
need(t3 / "1-official-uuid-target.txt", "Request refused", "test.Relay+uuid:")
need(t3 / "2-fixed-uuid-target.txt", "ran-in=a20-vault", "test.Relay+a20-vault-remote+test.Where+direct")
need(L / "arm1-stock/arm1-stock-G2-filecopy-default-target.txt", "test.Relay+@default+qubes.Filecopy+", "Request refused")
need(L / "arm2-fixed/arm2-fixed-G2-filecopy-default-target.txt", "test.Relay+a20-drop-remote+qubes.Filecopy+", "exit code 0")
need(L / "arm1-stock/arm1-stock-G3-filecopy-two-systems.txt", "qubesair.SSHProxy+air-vault+qubes.Filecopy+")
need(L / "arm2-fixed/arm2-fixed-G3-filecopy-two-systems.txt", "qubesair.SSHProxy+air-drop+qubes.Filecopy+")
tb = text(L / "arm1-stock/arm1-stock-G3-filecopy-two-systems.b.txt")
assert re.search(r"\[air-vault\]\$ find .*\n\s+/home/user/QubesIncoming/a20-work/adv20-note.txt", tb), "arm1 two systems"
tb = text(L / "arm2-fixed/arm2-fixed-G3-filecopy-two-systems.b.txt")
assert re.search(r"\[air-drop\]\$ find .*\n\s+/home/user/QubesIncoming/a20-work/adv20-note.txt", tb), "arm2 two systems"
need(L / "arm1-stock/two-systems-cases.txt", "Request refused")
need(L / "arm1-stock/arm1-stock-AIR.b.txt", "test.Where+airstrict: air-relay -> air-vault: denied")
need(L / "arm2-fixed/arm2-fixed-AIR.b.txt", "test.Where+airstrict: a20-work -> air-drop: allowed to air-drop")
need(L / "limits-official/limits.txt", "denied by policy", "Could not read remote qube for target 'air-other'",
     "Could not read remote qube for target 'a20-vault'")
need(L / "arm1b-stock-rebuild/regression-test.txt", "RESULT: FAIL", "0adv20stock")
need(L / "rerun-kit-on-second-system/1-stock.txt", "RESULT: FAIL")
need(L / "rerun-kit-on-second-system/2-fixed.txt", "RESULT: PASS")
need(L / "rerun-kit-on-second-system/3-official-again.txt", "RESULT: FAIL")
need(L / "rerun-kit-on-second-system/4-cleanup.txt", "cleanup done")
need(L / "unit/fedora41.log", "404 passed", "407 passed", "af105736920a03d5ad1baa4c0406c67578404d20",
     "96ed05148b42072ef10149eb2f5e29e8a523aab0")
need(L / "unit/ci-image.log", "131 passed", "134 passed", "3 failed, 106 deselected", "3 passed, 106 deselected",
     "black on the two changed files: exit code 0", "10.00/10", "47 failed, 357 passed", "47 failed, 360 passed",
     "same failing tests on main and fixed: 47")


def norm(t):
    t = re.sub(r"disp\d+", "dispN", t)
    t = "\n".join(l for l in t.splitlines() if not re.match(r"^(boot_id|qubes-core|[0-9a-f]{64}|    sent )", l)
                  and "qubes.GetDate+nanoseconds" not in l and "qubes.Notifications" not in l and "WindowIconUpdater" not in l)
    return t


a1, a2 = norm(text(L / "arm1-stock/must-keep-working.txt")), norm(text(L / "arm2-fixed/must-keep-working.txt"))
print("must-keep-working identical on official and fixed (disposable names, progress lines and background calls ignored):", a1 == a2)
if a1 != a2:
    import difflib
    print("\n".join(list(difflib.unified_diff(a1.splitlines(), a2.splitlines(), lineterm=""))[:40]))
t = text(L / "arm2-fixed/must-keep-working.txt")
for case, want in (("R1-local-allow", "ran-in=a20-vault"), ("R2-local-deny", "Request refused"), ("R3-local-redirect", "ran-in=a20-drop"),
                   ("R4-dom0-target", "ran-in=dom0"), ("R7-default-dispvm", "ran-in=disp"), ("R8-named-dispvm", "ran-in=disp"),
                   ("R9-remotevm-direct", "ran-in=a20-vault"), ("R10-remote-to-local", "ran-in=a20-vault source-seen=a20-work-remote")):
    seg = t[t.index("### " + case):]
    seg = seg[:seg.index("### ", 4)] if "### " in seg[4:] else seg
    assert want in seg, (case, want)
for case in ("R5-stock-default-target-to-dom0", "R6-stock-filecopy-local", "R11-stock-filecopy-to-remotevm"):
    seg = t[t.index("### " + case):]
    seg = seg[:seg.index("### ", 4)] if "### " in seg[4:] else seg
    assert "exit code 0" in seg, case
    if "filecopy" in case:
        assert re.search(r"\[a20-drop\]\$ find .*\n\s+/home/user/QubesIncoming/", seg), case
need(L / "arm2-fixed/arm2-fixed-G4-local-ask.txt", "ran-in=a20-drop source-seen=a20-work")

V = VERD / "logs"
need(V / "remotevm-cases-official.txt", "ran-in=dom0 source-seen=a20-relay", "ran-in=a20-vault source-seen=a20-work-remote")
need(V / "part-b-impact.txt", "fedora-44-xfce=[1]", "qubes.ReceiveUpdates", "qubes.NotifyUpdates")
assert len(re.findall(r"^  qubes\.\w+ \(call to", text(V / "part-b-impact.txt"), re.M)) == 9
need(V / "dom0-qrexec-log-for-relay.tail.txt", "Domain a20-relay not allowed to send dom0 updates", "qfile-dom0-unpacker")
need(V / "dispvm-token-cases.txt", "qubes-policy-lint exit code 0", "source-seen=disp584", "ran-in=disp2254",
     "test.Where+h0203allow: a20-disp1 -> @default: denied: no matching rule found")
need(V / "ask-offers-denied-dispvm-template.txt", "ran-in=disp2879", "allowed to @dispvm:a20-dvm")
need(V / "ask-offers-denied-dom0.txt", "ran-in=dom0 source-seen=a20-work", "allowed to dom0")

tree = subprocess.run(["git", "-C", str(LANE / "src/qubes-core-qrexec"), "rev-parse", "fix/remotevm-transport-target^{tree}",
                       "fix/remotevm-transport-target", "fix/remotevm-transport-target-r43^{tree}"], capture_output=True, text=True).stdout.split()
print("main fix tree/commit, r43 tree:", tree)
assert tree[0] == "750bede58f66cdd538d2f75e1253fad1f9c75e03" and tree[1] == "96ed05148b42072ef10149eb2f5e29e8a523aab0"
need(L / "rpm-build/SOURCE-r43fixed.txt", tree[2])

for readme in (MAIN / "README.md", VERD / "README.md"):
    for target in re.findall(r"\]\(([^)#]+)\)", text(readme)):
        if target.startswith("http"):
            continue
        p = (readme.parent / target).resolve()
        if not p.exists() and "advisories/" not in target:
            sys.exit(f"broken link in {readme.relative_to(LANE)}: {target}")
for d in (MAIN, VERD):
    files = [p for p in d.rglob("*") if p.is_file()]
    print(d.name, len(files), "files,", sum(p.stat().st_size for p in files), "bytes")
print("traces.md bytes:", (MAIN / "traces.md").stat().st_size)
print("ASSEMBLE_OK")
