#!/usr/bin/env python3
import hashlib
import re
import shutil
from pathlib import Path

LANE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U25-ver")
LOGS, BIN, PAT, BUILD, OUT, PROOF = (LANE / d for d in ("logs", "bin", "patches", "build", "out", "proof"))

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07]*\x07|\x1b[()][A-Z0-9]")
PROGRESS = re.compile(
    r"^\s*(\[ *\d+/ *\d+\]|"
    r"(Installing|Upgrading|Running scriptlet|Verifying|Cleanup|Removing|Downgrading|Obsoleting|Reinstalling|"
    r"Replacing|Preparing|Erasing|Reinstalled|Upgraded|Installed|Removed)\s*:)")


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def filtered_copy(src, dst):
    raw = src.read_bytes().decode("utf-8", "replace")
    kept, progress = [], 0
    for seg in re.split(r"[\r\n]", raw):
        seg = ANSI.sub("", seg).rstrip()
        if not seg.strip():
            if kept and kept[-1] != "":
                kept.append("")
            continue
        if PROGRESS.match(seg):
            progress += 1
        else:
            kept.append(seg)
    head = (f"# Filtered copy of the upgrade tool's output: terminal control codes removed, {progress} dnf download and "
            f"transaction progress lines dropped, runs of empty lines collapsed; {sum(1 for k in kept if k)} lines kept.\n")
    dst.write_text(head + "\n".join(kept) + "\n")
    return progress, sum(1 for k in kept if k), dst.stat().st_size


def part(name, start, end=None):
    text = (LOGS / name).read_text(errors="replace")
    i = text.index(start)
    j = text.index(end, i + len(start)) if end else len(text)
    return text[i:j].rstrip("\n")


def block(summary, body):
    return f"<details><summary>{summary}</summary>\n\n```\n{body.strip(chr(10))}\n```\n</details>\n"


def new_folder(name):
    folder = PROOF / name
    if folder.exists():
        shutil.rmtree(folder)
    (folder / "scripts").mkdir(parents=True)
    return folder


def put(folder, logs=(), scripts=(), patches=(), build=()):
    for name in logs:
        shutil.copy2(LOGS / name, folder / name)
    for name in scripts:
        shutil.copy2(BIN / name, folder / "scripts" / name)
    for name in patches:
        shutil.copy2(PAT / name, folder / name)
    for name in build:
        shutil.copy2(BUILD / name, folder / name)


def readme(folder, src, subst=None):
    text = (OUT / src).read_text()
    for key, value in (subst or {}).items():
        assert "{{%s}}" % key in text, key
        text = text.replace("{{%s}}" % key, value)
    assert "{{" not in text, re.findall(r"\{\{[A-Z_0-9]+\}\}", text)
    (folder / "README.md").write_text(text)
    missing = []
    for ref in sorted(set(re.findall(r"`((?:\.\./[\w.+-]+/)?(?:scripts/)?[\w.+-]+\.(?:txt|patch|diff|py|md|sh))`", text))):
        if "*" in ref:
            continue
        if not (folder / ref).exists():
            missing.append(ref)
    assert not missing, (src, missing)
    return text


for arm in ("a1", "a2"):
    stats = filtered_copy(LOGS / f"u25vu-{arm}-s23.txt", LOGS / f"u25vu-{arm}-s23-filtered.txt")
    print(f"u25vu-{arm}-s23-filtered.txt: dropped {stats[0]} progress lines, kept {stats[1]}, {stats[2]} bytes")

SHA = {
    "SHA_OFF": sha(BUILD / "official/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm"),
    "SHA_OURS": sha(BUILD / "patched/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm"),
    "SHA_P246": sha(BUILD / "patched/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm"),
    "SHA_P246D": sha(BUILD / "patched/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm"),
    "SHA_P246E": sha(BUILD / "patched/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm"),
    "SHA_DU_PATCHED": sha(BUILD / "patched/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm"),
}
for name in ("u25vb-vb02v2.txt", "u25vb-vb05-pr246.txt", "u25vb-vb08.txt", "u25vb-vb10.txt"):
    text = (LOGS / name).read_text()
    for key in ("SHA_OFF", "SHA_OURS", "SHA_P246", "SHA_P246D", "SHA_P246E"):
        if SHA[key] in text:
            print(f"  {key} seen in {name}")

P1 = new_folder("QubesOS__qubes-dist-upgrade__r43-lvm-devices-file")
put(P1,
    logs=["00-iso-dl-verify.txt", "20-u25vu-install-start.txt", "06-mkpatch-build.txt", "07-extract-stage5.txt",
          "09-repo-versions.txt", "14-patch-checks.txt", "15-host-ksm.txt", "u25vu-vu01.txt", "u25vu-r42-control.txt",
          "u25vu-a1-post-s3.txt", "u25vu-a1-s23-filtered.txt", "u25vu-a1-s456-reduced.txt", "u25vu-a1-s456-full.txt",
          "u25vu-a1-post-reboot.txt", "u25vu-a1-vu08.txt", "u25vu-a1-vu09.txt", "u25vu-a1-vu13.txt",
          "u25vu-a1-vu14.txt", "u25vu-a1-vu12-facts.txt",
          "u25vu-a2-post-s3.txt", "u25vu-a2-s23-filtered.txt", "u25vu-a2-s456-reduced.txt", "u25vu-a2-s456-full.txt",
          "u25vu-a2-post-reboot.txt", "u25vu-a2-vu10.txt", "u25vu-a2-vu11.txt", "u25vu-a2-vu09.txt",
          "u25vu-a2-vu12-facts.txt", "u25vb-vb06-stage5-btrfs.txt", "u25vb-vb09.txt",
          "rpmbuild-qubes-dist-upgrade-1.1.u25ver.log", "shellcheck-dist-upgrade-stock.txt",
          "shellcheck-dist-upgrade-patched.txt", "shellcheck-new-lines.txt"],
    scripts=["vu-01-prep-r42.sh", "vu-02-observe-lvm.sh", "vu-03-dupl-vg-test.sh", "vu-04-regressions-and-keys.sh",
             "vu-06-import-cases.sh", "vu-07-secpool-collision.sh", "vu-08-stock-normal-use.sh", "vu-09-a1.sh",
             "vu-09-a2.sh", "vu-10-arm4-patched-again.sh", "vu-11-regress.sh", "vu-12-facts.sh",
             "vu-13-default-volume-control.sh", "vu-14-check-and-remove.sh", "vu-stage23-a1.sh", "vu-stage23-a2.sh",
             "vu-stage456-a1.sh", "vu-stage456-a2.sh", "vu-arm3-revert.sh", "vu-post-a1.sh", "vu-post-a2.sh",
             "stage5-stock.sh", "stage5-patched.sh", "vb-06-stage5-code-on-btrfs.sh", "vb-09-settle-and-opens.sh",
             "mkpatch-build.sh", "inner-build.sh", "edit-dist-upgrade.py", "msg-dist-upgrade.txt"],
    patches=["qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch"])
revert = part("u25vu-a2-post-reboot.txt", "================ 5. ARM 3 REVERT", "VU-POST-A2 DONE")
rl = revert.splitlines()
i0 = next(i for i, l in enumerate(rl) if "(STAGE 5) Cleaning up salt" in l)
i1 = next(i for i, l in enumerate(rl) if "(STAGE 5) Adjusting default kernel" in l)
assert 0 < i0 < i1
revert = "\n".join(rl[:i0 + 1] + [f"[... {i1 - i0 - 1} lines of salt output left out here; the full log is u25vu-a2-post-reboot.txt ...]"] + rl[i1:])
def join(*texts):
    return "\n\n".join(t.strip("\n") for t in texts)


traces1 = [
    ("Before, official 4.2.5: first R4.3 boot, stages 4 to 6, then what sys-net can do",
     join((LOGS / "u25vu-a1-s456-reduced.txt").read_text(), (LOGS / "u25vu-a1-vu08.txt").read_text())),
    ("After, with this change: end of stage 3, first R4.3 boot, stages 4 to 6, then the same writes by sys-net",
     join(part("u25vu-a2-post-s3.txt", "=== u25vu-a2 POST-STAGE-3 FILTERED LOG ===", "=== TAIL OF"),
          (LOGS / "u25vu-a2-s456-reduced.txt").read_text(), (LOGS / "u25vu-a2-vu09.txt").read_text())),
    ("Official --finalize run again on the system upgraded with this change", revert),
    ("Regression checks: this change again on that system, a reboot, then normal use",
     join((LOGS / "u25vu-a2-vu10.txt").read_text(), (LOGS / "u25vu-a2-vu11.txt").read_text())),
]
(P1 / "traces.md").write_text("\n".join(block(s, b) for s, b in traces1))
(P1 / "tested-paragraph.md").write_text(
    "Tested in a nested lab (KSM on at the host): R4.2.4 from the official ISO with `ephemeral_volatile=True` and a "
    "script in sys-net that writes an LVM header onto its own `/dev/xvdc`, upgraded in place once with the official "
    "4.2.5 packages and once with this change (afterwards Xen 4.19.6, lvm2 2.03.25-4.fc41, qubes-core-dom0 4.3.53). "
    "Official: stage 5 lists sys-net's volatile volume in the devices file, and sys-net can then make `qvm-start` "
    "and `qvm-create` fail on the default pool. With the change only the LUKS PV is listed and the same writes do "
    "nothing; the official `--finalize` run again on that system lists the volume again. Creating, starting, "
    "resizing, cloning, backing up and removing a qube, starting a disposable and adding a second LVM disk still "
    "work. Not tested: stage 1, a user-set `global_filter` through a whole upgrade, an R4.2 install on Btrfs, UEFI, "
    "real hardware. Full record: <PROOF_URL>\n")
r1 = readme(P1, "proof1-README.md", {"SHA_DU_PATCHED": SHA["SHA_DU_PATCHED"]})

P2 = new_folder("QubesOS__qubes-core-admin-linux__7000-stale-loop-export")
put(P2,
    logs=["00-iso-dl-verify.txt", "06-mkpatch-build.txt", "08-build-al-pr246.txt", "09-repo-versions.txt", "15-host-ksm.txt",
          "u25vb-vb01.txt", "u25vb-vb02v2.txt", "u25vb-vb05-pr246.txt", "u25vb-vb07.txt", "u25vb-vb08.txt",
          "u25vb-vb09.txt", "u25vb-vb10.txt"],
    scripts=["vb-01-baseline.sh", "vb-02-fix7000-3arm-v2.sh", "vb-05-pr246-arm.sh", "vb-07-last-checks.sh",
             "vb-08-final.sh", "vb-09-settle-and-opens.sh", "vb-10-partitions-follow-parent.sh",
             "rebuild-al-v2.sh", "inner-build-al-v2.sh", "build-al-pr246.sh", "build-al-pr246d.sh", "build-al-pr246e.sh"],
    patches=["qubes-core-admin-linux-0001-udev-detached-loop.patch", "qubes-core-admin-linux-pr246-crass.patch",
             "qubes-core-admin-linux-pr246-with-disk-check.diff", "qubes-core-admin-linux-pr246-partitions-follow-parent.diff",
             "qubes-core-admin-linux-pr246-suggestion-on-top.diff", "devices_block_pr805.py"])
shutil.copy2(BUILD / "09-build-al-pr246d.txt", P2 / "09-build-al-pr246d.txt")
shutil.copy2(BUILD / "10-build-al-pr246e.txt", P2 / "10-build-al-pr246e.txt")
tests4 = part("u25vb-vb08.txt", "################ part B:", "################ part C:")
settle = part("u25vb-vb09.txt", "################ part 1:", "################ part 2:")
traces2 = [
    ("Official 4.3.26-1, the audit's 3-line rule, official again, and normal-use checks", (LOGS / "u25vb-vb02v2.txt").read_text()),
    ("Draft #246, unchanged: the same steps and the partition cases", (LOGS / "u25vb-vb05-pr246.txt").read_text()),
    ("The dom0 list tests of #805 for four builds", tests4),
    ("test_003 with and without udevadm settle after losetup -d", settle),
    ("Draft #246 with ATTRS and the whole-device check: steps, partition cases, tests", (LOGS / "u25vb-vb10.txt").read_text()),
]
(P2 / "traces.md").write_text("\n".join(block(s, b) for s, b in traces2))
r2 = readme(P2, "proof2-README.md", {k: SHA[k] for k in ("SHA_OFF", "SHA_OURS", "SHA_P246", "SHA_P246D", "SHA_P246E")})

P3 = new_folder("QubesOS__qubes-issues__btrfs-lvm-devices-file")
put(P3,
    logs=["00-iso-dl-verify.txt", "15-host-ksm.txt", "16-issue-9421.txt", "u25vb-vb01.txt", "u25vb-vb03v2.txt", "u25vb-vb03b.txt", "u25vb-vb07.txt",
          "u25vb-vb08.txt", "u25vb-vb08-leftover-cleanup.txt", "u25vb-vb06-stage5-btrfs.txt"],
    scripts=["vb-01-baseline.sh", "vb-03-btrfs-lvm-and-blkid-v2.sh", "vb-03b-clean.sh", "vb-06-stage5-code-on-btrfs.sh",
             "vb-07-last-checks.sh", "vb-08-final.sh", "stage5-stock.sh", "stage5-patched.sh"])
arm1 = part("u25vb-vb03b.txt", "=== 1. EXP-U25-03 ARM 1", "=== 2. EXP-U25-04")
ctrl = part("u25vb-vb03v2.txt", "=== EXP-U25-03 CONTROL B", "=== EXP-U25-04 CHECK").rstrip("=\n")
extra = part("u25vb-vb08.txt", "################ part D:", "################ part E:")
repair = part("u25vb-vb07.txt", "################ part 1:", "################ part 2:")
traces3 = [
    ("A qube shows a volume group during pvcreate, then one named like the user's", arm1),
    ("No volume group visible; an empty devices file made first; the file removed again", ctrl),
    ("lvmdevices --adddev next to pvcreate, in both orders; an attached disk that already carries a volume group", extra),
    ("Repair of a system that already has the pool and no devices file", repair),
]
(P3 / "traces.md").write_text("\n".join(block(s, b) for s, b in traces3))
r3 = readme(P3, "proof3-README.md")

P4 = new_folder("QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes")
put(P4,
    logs=["15-host-ksm.txt", "u25vb-vb11.txt", "u25vb-vb09.txt", "u25vb-vb08.txt", "u25vb-vb07.txt", "u25vb-vb03b.txt",
          "u25vu-a1-post-reboot.txt", "u25vu-a2-post-reboot.txt"],
    scripts=["vb-11-opens-clean.sh", "vb-09-settle-and-opens.sh", "vb-08-final.sh", "vb-07-last-checks.sh",
             "vb-03b-clean.sh", "vu-post-a1.sh", "vu-post-a2.sh", "vu-04-regressions-and-keys.sh"])
r4 = readme(P4, "proof4-README.md")

bad = re.compile(r"\b(claude|gemini|fable|opus|gpt|neon|<local-dispvm>|perf[23]bm|aws[234]?)\b", re.I)
for folder in (P1, P2, P3, P4):
    files = sorted(p for p in folder.rglob("*") if p.is_file())
    size = sum(p.stat().st_size for p in files)
    hits = []
    for p in files:
        try:
            text = p.read_text()
        except UnicodeDecodeError:
            hits.append(f"{p.name}: not utf-8")
            continue
        for m in bad.finditer(text):
            hits.append(f"{p.name}: {m.group(0)}")
    print(f"{folder.name}: {len(files)} files, {size} bytes, traces.md {(folder / 'traces.md').stat().st_size if (folder / 'traces.md').exists() else 0} bytes")
    for h in sorted(set(hits))[:12]:
        print("   word check:", h)
print("ASSEMBLED")
