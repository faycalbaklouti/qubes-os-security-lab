#!/usr/bin/env python3
"""Copy the audit's raw evidence into the tracker's proof folders with one scrub map.

Text files get the replacements in SUBS and nothing else. Fuzzer inputs become xxd hex dumps
(plain hex, xxd -p; the tracker keeps *.bin in Git LFS, which a text patch can't carry). Prints one line per file
and writes the counts to scrub-report.json.
"""
import hashlib
import json
import os
import re
import subprocess
import sys

LANE = "/srv/lanes/FINDINGS-EXP-U35"
SRC = LANE + "/src"
PROOFS = LANE + "/tracker/proofs"
FINDER, VER, FIX = SRC + "/EXP-U35", SRC + "/EXP-U35-ver", SRC + "/EXP-U35-F07-FABLE"
DISTRO = LANE + "/work/distro-check"
HEADS = LANE + "/work/heads-check"

FILE_RENAMES = [
    ("live-xen-gntdev-two-domain-aws4-lab1.log", "live-two-domain-nested.log"),
    ("live-xen-gntdev-aws4-lab1.log", "live-single-qube-first-attempt.log"),
]
SUBS = [
    ("audit work directory", re.compile(r"/srv/lanes/EXP-U35-ver"), "<work>"),
    ("audit work directory", re.compile(r"/srv/lanes/EXP-U35"), "<work>"),
    ("audit work directory, cut off by the log's line limit", re.compile(r"/srv/lanes(?:/[A-Z]{1,3})?(?![\w-])"), "<work>"),
    ("audit work directory, cut off by the log's line limit", re.compile(r"/srv/?$", re.M), "<work>"),
    ("copy of the finder's files", re.compile(r"\bu35-aws\b"), "finder-files"),
    ("test qube name prefix", re.compile(r"e2e-exp-u35"), "test"),
    ("audit working name", re.compile(r"EXP-U35-ver"), "virtgpu-audit-ver"),
    ("audit working name", re.compile(r"EXP-U35"), "virtgpu-audit"),
    ("audit working name", re.compile(r"exp-u35-ver"), "virtgpu-audit-ver"),
    ("audit working name", re.compile(r"exp-u35"), "virtgpu-audit"),
    ("audit working name", re.compile(r"EXP_U35"), "VIRTGPU_AUDIT"),
    ("audit working name", re.compile(r"exp_u35"), "virtgpu_audit"),
    ("other audit's working name", re.compile(r"EXP-U34"), "another-audit"),
    ("host name", re.compile(r"\bperf2bm\b"), "bare-metal host"),
    ("host name", re.compile(r"\bperf3bm\b"), "bare-metal host 2"),
    ("host name", re.compile(r"\b(?:e2e1-lab[23]-dom0|aws[34]-lab-dom0)\b"), "nested-lab dom0"),
    ("host name", re.compile(r"\b(?:e2e1|aws[234]|qubes-lab-aws\d+)\b"), "lab host"),
    ("host name", re.compile(r"\bip-172-(?:1[6-9]|2\d|3[01])-\d+-\d+\b"), "<lab-host>"),
    ("address", re.compile(r"\b172\.31\.\d{1,3}\.\d{1,3}\b"), "<lab-host-ip>"),
    ("instance", re.compile(r"\bi-0[0-9a-f]{8,17}\b"), "<instance>"),
]
LEFTOVER = re.compile(
    r"EXP[-_]U\d|(?<![a-z0-9])u35|/srv\b|qubes-lab-aws|\baws\d?\b|perf\dbm|e2e-|e2e1|ip-\d+-\d+-\d+-\d+|"
    r"(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?![\w.])|\bi-0[0-9a-f]{8,17}\b|completion-2026|/tmp/opencode|\.omo/|"
    r"senpi|opencode|\blanes?\b", re.I)
KERNEL_FLAVOUR = re.compile(r"\b\d+\.\d+\.\d+-\d+-aws\b")

report = []


def scrub(text):
    counts = {}
    for old, new in FILE_RENAMES:
        n = text.count(old)
        if n:
            text = text.replace(old, new)
            counts["file name"] = counts.get("file name", 0) + n
    for label, rx, rep in SUBS:
        text, n = rx.subn(rep, text)
        if n:
            counts[label] = counts.get(label, 0) + n
    return text, counts


def put(folder, rel, src):
    dest = os.path.join(PROOFS, folder, rel)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    data = open(src, "rb").read()
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        sys.exit("not UTF-8, refusing to copy as text: " + src)
    if "\0" in text:
        sys.exit("NUL byte, refusing to copy as text: " + src)
    text, counts = scrub(text)
    left = sorted(set(m.group(0) for m in LEFTOVER.finditer(KERNEL_FLAVOUR.sub("", text))))
    with open(dest, "w", encoding="utf-8", newline="") as fh:
        fh.write(text)
    os.chmod(dest, 0o755 if os.access(src, os.X_OK) and rel.endswith(".sh") else 0o644)
    report.append({"folder": folder, "file": rel, "source": os.path.relpath(src, LANE), "bytes": len(text.encode()),
                   "replaced": counts, "leftover": left})


def put_hex(folder, rel, src):
    dest = os.path.join(PROOFS, folder, rel)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    dump = subprocess.run(["xxd", "-p", src], capture_output=True, check=True).stdout
    open(dest, "wb").write(dump)
    back = subprocess.run(["xxd", "-r", "-p", dest], capture_output=True, check=True).stdout
    raw = open(src, "rb").read()
    if back != raw:
        sys.exit("hex dump does not restore " + src)
    report.append({"folder": folder, "file": rel, "source": os.path.relpath(src, LANE), "bytes": len(dump),
                   "replaced": {}, "leftover": [], "hex_of_bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest()})


def tree(folder, rel_root, src_root, skip=()):
    for root, dirs, files in os.walk(src_root):
        dirs.sort()
        for fn in sorted(files):
            sp = os.path.join(root, fn)
            rel = os.path.relpath(sp, src_root)
            if any(rel == s or rel.startswith(s + "/") for s in skip):
                continue
            put(folder, os.path.join(rel_root, rel) if rel_root else rel, sp)


A = "QubesOS__qubes-virtgpu-host__xen-grant-lifetime"
put(A, "logs/live-two-domain-bare-metal.log", VER + "/logs/04-f01-live-baremetal-3arm.log")
put(A, "logs/live-two-domain-nested.log", FINDER + "/evidence/live-xen-gntdev-two-domain-aws4-lab1.log")
put(A, "logs/live-single-qube-first-attempt.log", FINDER + "/evidence/live-xen-gntdev-aws4-lab1.log")
put(A, "logs/build-and-unit-tests.log", VER + "/logs/03-f01-build-and-unit-tests.log")
for mode, name in (("stock", "stock.log"), ("stock-reuse", "stock-reuse.log"), ("stock-unref", "stock-unref.log"),
                   ("fixed-plain", "fixed-plain.log"), ("fixed-reuse", "fixed-reuse.log"), ("fixed-unref", "fixed-unref.log")):
    put(A, "logs/harness-%s.log" % ("stock-plain" if mode == "stock" else mode), FINDER + "/evidence/" + name)
put(A, "logs/fix-reverted.log", FINDER + "/evidence/third-arm-revert.log")
tree(A, "poc", FINDER + "/finding-01/poc")
tree(A, "prototype-fix", FINDER + "/finding-01/patch")

B = "magma-gpu__rutabaga_gfx__cross-domain-guest-commands"
put(B, "logs/verification-run.log", VER + "/logs/02-rutabaga-independent-3arm.log")
put(B, "logs/stock-vs-fixed.log", FINDER + "/evidence/xdomain-pinned-stock-vs-fixed.log")
put(B, "logs/fix-reverted.log", FINDER + "/evidence/third-arm-revert.log")
put(B, "logs/rutabaga-0.1.90.log", FINDER + "/evidence/xdomain-stock-rutabaga-0.1.90.log")
put(B, "poc/xdomain.rs", FINDER + "/finding-02/poc/xdomain.rs")
put(B, "poc/verify_xdomain.rs", VER + "/proof-for-publish/rutabaga-cross-domain-guest-commands-ver/poc/verify_xdomain.rs")
put(B, "poc/Cargo.toml.stock", FINDER + "/finding-02/poc/Cargo.toml.stock")
put(B, "poc/Cargo.toml.fixed", FINDER + "/finding-02/poc/Cargo.toml.fixed")
for n in ("02/patch/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch",
          "03/patch/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch",
          "04/patch/0003-cross_domain-initialize-a-context-only-once.patch"):
    put(B, "prototype-fix/" + os.path.basename(n), FINDER + "/finding-" + n)

C = "virgl__virglrenderer__amdgpu-shmem-null-deref"
put(C, "logs/verification-run.log", VER + "/logs/01-virgl-independent-3arm.log")
put(C, "logs/first-run.log", FINDER + "/evidence/f05-f07-three-arms.log")
put(C, "logs/fix-reverted.log", FINDER + "/evidence/third-arm-revert.log")
put(C, "poc/verify_virgl.c", VER + "/proof-for-publish/virglrenderer-amdgpu-blob-size-unmap-ver/poc/verify_virgl.c")
tree(C, "prototype-fix", FINDER + "/finding-05/patch")

D = "virgl__virglrenderer__1.3.0-missing-drm-fixes"
put(D, "logs/verification-run.log", VER + "/logs/01-virgl-independent-3arm.log")
put(D, "logs/munmap-length.log", FINDER + "/evidence/t2-130-drm-munmap-three-arms.log")
put(D, "drm-commits-since-1.3.0.sh", LANE + "/work/drm-since-130/drm-commits-since-1.3.0.sh")
put(D, "logs/drm-commits-since-1.3.0.log", LANE + "/work/drm-since-130/drm-commits-since-1.3.0.log")

E = "virgl__virglrenderer__amdgpu-gem-blob-size"
fix_proof = FIX + "/proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size"
for sub in ("harness", "logs", "patch"):
    tree(E, sub, fix_proof + "/" + sub)
put(E, "logs/recipe-run.log", FIX + "/proof/recipe-test.out")

F = "QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14"
for n in ("campaigns.json", "A1-buckets.txt", "A1-hangs.txt", "A2-buckets.txt", "A2-hangs.txt",
          "B1-hangs-on-hard.json", "B1-hangs-on-hard2.json"):
    put(F, "triage/" + n, FINDER + "/fuzzing/" + n)
tree(F, "target1", FINDER + "/fuzzing/target1")
tree(F, "target2", FINDER + "/fuzzing/target2")
for n in ("stageB-hard-rutabaga-2-fixes.diff", "stageB-hard2-rutabaga-3-fixes.diff",
          "stageB-server-e4-plus-lifetime.diff", "stageC-virglrenderer-main-2-guards.diff"):
    put(F, "builds/" + n, FINDER + "/fuzzing/" + n)
sums = []
for fn in sorted(os.listdir(FINDER + "/fuzzing/reproducers")):
    put_hex(F, "reproducers/" + fn + ".hex", FINDER + "/fuzzing/reproducers/" + fn)
    sums.append("%s  %s\n" % (report[-1]["sha256"], fn))
open(os.path.join(PROOFS, F, "reproducers/SHA256SUMS"), "w").write("".join(sums))
put(F, "logs/replay-stock-vs-fixed.log", FINDER + "/evidence/replay-stock-vs-fixed.log")
put(F, "logs/final-campaign-replays.log", FINDER + "/evidence/final-long-campaign-replays.log")
put(F, "logs/empty-ring-replay.log", FINDER + "/evidence/t1-empty-ring-replay.log")
put(F, "logs/mock-sigbus-triage.log", FINDER + "/evidence/t2-c1-sigbus-mock-artifact.log")
put(F, "logs/build-env.txt", FINDER + "/evidence/build-env.txt")

G = "QubesOS__qubes-virtgpu-host__no-preview-packages"
put(G, "logs/preview-packages-check.log", FINDER + "/evidence/preview-packages-check.log")
put(G, "logs/heads-first.txt", FINDER + "/evidence/heads-ls-remote.txt")
put(G, "logs/heads-second.txt", FINDER + "/evidence/heads-ls-remote-2.txt")
put(G, "logs/heads-end-of-audit.txt", FINDER + "/evidence/heads-ls-remote-final.txt")
put(G, "repo-check.sh", LANE + "/work/repo-check/repo-check.sh")
put(G, "logs/repo-check.log", LANE + "/work/repo-check/repo-check.log")
if os.path.isdir(HEADS):
    put(G, "heads-check.sh", HEADS + "/heads-check.sh")
    put(G, "logs/heads-at-publication.log", HEADS + "/heads-at-publication.log")

H = "virgl__virglrenderer__amdgpu-blob-size-exposure-checks"
put(H, "check-in-container.sh", DISTRO + "/check-in-container.sh")
put(H, "run-package-check.sh", DISTRO + "/run-package-check.sh")
put(H, "package-check.log", DISTRO + "/package-check.log")
put(H, "vmm-option-check.sh", DISTRO + "/vmm-option-check.sh")
put(H, "vmm-option-check.log", DISTRO + "/vmm-option-check.log")
put(H, "map-function-origin.sh", DISTRO + "/map-function-origin.sh")
put(H, "map-function-origin.log", DISTRO + "/map-function-origin.log")
put(H, "library-check-one-line.sh", DISTRO + "/library-check-one-line.sh")
put(H, "library-check-one-line.log", DISTRO + "/library-check-one-line.log")
put(H, "upstream-merge-request-scan.log", FIX + "/proof/dupscan-r5.out")

PAGES = LANE + "/pages"
pages = 0
for root, dirs, files in os.walk(PAGES):
    for fn in sorted(files):
        sp = os.path.join(root, fn)
        dp = os.path.join(LANE, "tracker", os.path.relpath(sp, PAGES))
        os.makedirs(os.path.dirname(dp), exist_ok=True)
        open(dp, "wb").write(open(sp, "rb").read())
        pages += 1
print("pages copied:", pages)

json.dump(report, open(LANE + "/work/scrub-report.json", "w"), indent=1)
total = {}
for r in report:
    for k, v in r["replaced"].items():
        total[k] = total.get(k, 0) + v
print("files:", len(report), "replacements:", total)
bad = [r for r in report if r["leftover"]]
for r in bad:
    print("LEFTOVER", r["folder"], r["file"], r["leftover"])
print("leftover files:", len(bad))

# Every digest a README gives for one of its logs must match the published file.
DIGEST = re.compile(r"`(logs/[\w./-]+)`[^\n]*?sha256 `([0-9a-f]{8,64})")
wrong = 0
for folder in sorted(os.listdir(PROOFS)):
    readme = os.path.join(PROOFS, folder, "README.md")
    if folder not in (A, B, C, D, E, F, G, H) or not os.path.exists(readme):
        continue
    for rel, digest in DIGEST.findall(open(readme, encoding="utf-8").read()):
        actual = hashlib.sha256(open(os.path.join(PROOFS, folder, rel), "rb").read()).hexdigest()
        if not actual.startswith(digest):
            wrong += 1
            print("DIGEST MISMATCH", folder, rel, "README", digest, "file", actual)
print("digest mismatches:", wrong)
if wrong or bad:
    sys.exit("gate failed: fix the digests or the leftover identifiers above")
