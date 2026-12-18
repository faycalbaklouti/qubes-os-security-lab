#!/usr/bin/env python3
"""Copy the EXP-U35 records into the tracker's proof folders with one scrub map.

Raw files keep their bytes apart from the replacements in SCRUB. Fuzzer inputs become
xxd hex dumps with a SHA256SUMS file of the original bytes. The script stops on a
leftover lab identifier."""
import hashlib
import os
import re
import subprocess
import sys

TRACKER = "/srv/lanes/FINDINGS-EXP-U35-A2/tracker"
FINDER = "/srv/lanes/EXP-U35/out"
VERIFIER = "/srv/lanes/EXP-U35-XFAM/tmp/review/ver"
CHECKS = "/srv/lanes/FINDINGS-EXP-U35-A2/work/checks"
DOM0_SCRIPT = "/srv/lanes/FINDINGS-EXP-U35-A2/work/dom0-run-three-arm-bare-metal.sh"
ENV_SH = "/srv/lanes/EXP-U35/env.sh"

SCRUB = [
    (r"/srv/lanes/EXP-U35-ver/tmp/work-virgl", "<work>/virgl"),
    (r"/srv/lanes/EXP-U35-ver/tmp/u35-aws", "<work>/u35"),
    (r"/srv/lanes/EXP-U35-ver/tmp/repos", "<work>/repos"),
    (r"/srv/lanes/EXP-U35-ver/tmp", "<work>"),
    (r"/srv/lanes/EXP-U35-ver", "<work>"),
    (r"/srv/lanes/EXP-U35/rust/cargo", "<cargo>"),
    (r"/srv/lanes/EXP-U35/out", "<work>"),
    (r"/srv/lanes/EXP-U35", "<work>"),
    (r"/srv/lanes(?:/[A-Za-z0-9_.-]*)?$", "<work>"),
    (r"/tmp/exp-u35-ver-rust", "<work>/rust"),
    (r"/root/e2e/EXP-U35-ver", "/root/e2e/<run>"),
    (r"/root/e2e-exp-u35-", "/root/e2e-"),
    (r"\be2e-exp-u35-gnt-a\b", "granter"),
    (r"\be2e-exp-u35-gnt-b\b", "mapper"),
    (r"\be2e-exp-u35-ver-a\b", "granter"),
    (r"\be2e-exp-u35-ver-b\b", "mapper"),
    (r"\be2e-exp-u35(?:-gnt|-ver)?\b", "test-qube"),
    (r"\bEXP-U35-ver\b", "verifier"),
    (r"\bEXP-U35\b", "audit"),
    (r"\bexp-u35-ver\b", "exp-u35-verifier"),
    (r"\bEXP-U34 R4\.4 development lab\b", "R4.4 development lab of another audit"),
    (r"\baws[34]-lab-dom0\b", "nested dom0"),
    (r"\baws4-lab1\b", "nested"),
    (r"\bqubes-lab-aws\d+\b", "lab host"),
    (r"\bperf3bm\b", "bare-metal host 2"),
    (r"\bperf2bm\b", "bare-metal host"),
    (r"\b(?:e2e1|aws[234])\b", "lab host"),
]
SCRUB = [(re.compile(a, re.M), b) for a, b in SCRUB]
LEFTOVER = re.compile(
    r"/srv/lanes|/srv/qubes-lab|\bperf[23]bm\b|\baws\d\b|\bqubes-lab-aws|\be2e1\b|\blanes4\b|\bip-1[07]2?-\d+"
    r"|\bi-0[0-9a-f]{8,17}\b|\b(?:\d{1,3}\.){3}\d{1,3}\b|EXP-U\d|e2e-exp|FINDINGS-EXP|XFAM")


def scrub(text):
    for rx, rep in SCRUB:
        text = rx.sub(rep, text)
    return text


def leftovers(rel, text):
    found = []
    for n, line in enumerate(text.splitlines(), 1):
        for m in LEFTOVER.finditer(line):
            token = m.group(0)
            if re.fullmatch(r"(?:\d{1,3}\.){3}\d{1,3}", token) and not looks_like_ip(line, m):
                continue
            found.append(f"{rel}:{n}: {token}")
    return found


def looks_like_ip(line, m):
    parts = [int(p) for p in m.group(0).split(".")]
    if any(p > 255 for p in parts):
        return False
    context = line[max(0, m.start() - 12):m.end() + 12]
    return not re.search(r"v\d|version|rustc|cargo|clang|gcc|libc|\.so|fc4\d|-\d", context)


def copy(src, dst, report):
    data = open(src, "rb").read()
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        sys.exit(f"not text: {src}")
    new = scrub(text)
    rel = os.path.relpath(dst, TRACKER)
    report.extend(leftovers(rel, new))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w") as fh:
        fh.write(new)
    if new != text:
        changed = sum(1 for a, b in zip(text.splitlines(), new.splitlines()) if a != b)
        print(f"  scrubbed {changed:3d} lines in {rel}")


def hexdump(src, dst, sums):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    out = subprocess.run(["xxd", src], capture_output=True, check=True).stdout
    with open(dst, "wb") as fh:
        fh.write(out)
    sums.append(f"{hashlib.sha256(open(src, 'rb').read()).hexdigest()}  {os.path.basename(src)}")
    back = subprocess.run(["xxd", "-r", dst], capture_output=True, check=True).stdout
    if back != open(src, "rb").read():
        sys.exit(f"hex dump does not restore {src}")


def folder(name, files, report):
    base = os.path.join(TRACKER, "proofs", name)
    print(f"== proofs/{name}")
    for dst, src in files:
        copy(src, os.path.join(base, dst), report)


def main():
    report = []
    ev = f"{FINDER}/evidence"
    vl = f"{VERIFIER}/logs"
    f01 = f"{FINDER}/finding-01"
    folder("QubesOS__qubes-virtgpu-host__xen-grant-lifetime", [
        ("logs/live-two-domain-bare-metal.log", f"{vl}/04-f01-live-baremetal-3arm.log"),
        ("logs/build-and-unit-tests.log", f"{vl}/03-f01-build-and-unit-tests.log"),
        ("logs/cleanup-check.log", f"{vl}/05-cleanup-verification.log"),
        ("logs/live-two-domain-nested.log", f"{ev}/live-xen-gntdev-two-domain-aws4-lab1.log"),
        ("logs/live-single-qube-first-attempt.log", f"{ev}/live-xen-gntdev-aws4-lab1.log"),
        ("logs/harness-stock-plain.log", f"{ev}/stock.log"),
        ("logs/harness-stock-reuse.log", f"{ev}/stock-reuse.log"),
        ("logs/harness-stock-unref.log", f"{ev}/stock-unref.log"),
        ("logs/harness-fixed-plain.log", f"{ev}/fixed-plain.log"),
        ("logs/harness-fixed-reuse.log", f"{ev}/fixed-reuse.log"),
        ("logs/harness-fixed-unref.log", f"{ev}/fixed-unref.log"),
        ("logs/fix-reverted.log", f"{ev}/third-arm-revert.log"),
        ("poc/dom0-run-bare-metal.sh", DOM0_SCRIPT),
        *[(f"poc/{n}", f"{f01}/poc/{n}") for n in sorted(os.listdir(f"{f01}/poc"))],
        ("prototype-fix/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch",
         f"{f01}/patch/0001-renderer-keep-guest-memory-mapped-while-rutabaga-use.patch"),
    ], report)
    folder("magma-gpu__rutabaga_gfx__cross-domain-guest-commands", [
        ("logs/stock-vs-fixed.log", f"{ev}/xdomain-pinned-stock-vs-fixed.log"),
        ("logs/rutabaga-0.1.90.log", f"{ev}/xdomain-stock-rutabaga-0.1.90.log"),
        ("logs/fix-reverted.log", f"{ev}/third-arm-revert.log"),
        ("logs/empty-ring-fuzzer-replay.log", f"{ev}/t1-empty-ring-replay.log"),
        ("logs/verification-run.log", f"{vl}/02-rutabaga-independent-3arm.log"),
        ("logs/upstream-state-2026-12-18.log", f"{CHECKS}/code-state-check.log"),
        ("code-state-check.sh", f"{CHECKS}/code-state-check.sh"),
        ("poc/xdomain.rs", f"{FINDER}/finding-02/poc/xdomain.rs"),
        ("poc/Cargo.toml.stock", f"{FINDER}/finding-02/poc/Cargo.toml.stock"),
        ("poc/Cargo.toml.fixed", f"{FINDER}/finding-02/poc/Cargo.toml.fixed"),
        ("poc/verify_xdomain.rs", f"{VERIFIER}/proof-for-publish/rutabaga-cross-domain-guest-commands-ver/poc/verify_xdomain.rs"),
        ("prototype-fix/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch",
         f"{FINDER}/finding-02/patch/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch"),
        ("prototype-fix/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch",
         f"{FINDER}/finding-03/patch/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch"),
        ("prototype-fix/0003-cross_domain-initialize-a-context-only-once.patch",
         f"{FINDER}/finding-04/patch/0003-cross_domain-initialize-a-context-only-once.patch"),
    ], report)
    folder("virgl__virglrenderer__amdgpu-shmem-null-deref", [
        ("logs/first-run.log", f"{ev}/f05-f07-three-arms.log"),
        ("logs/verification-run.log", f"{vl}/01-virgl-independent-3arm.log"),
        ("logs/fix-reverted.log", f"{ev}/third-arm-revert.log"),
        ("logs/upstream-state-2026-12-18.log", f"{CHECKS}/code-state-check.log"),
        ("code-state-check.sh", f"{CHECKS}/code-state-check.sh"),
        ("poc/verify_virgl.c", f"{VERIFIER}/proof-for-publish/virglrenderer-amdgpu-blob-size-unmap-ver/poc/verify_virgl.c"),
        ("poc/poc_blob_size_unmap.c", f"{FINDER}/finding-07/poc/poc_blob_size_unmap.c"),
        ("prototype-fix/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch",
         f"{FINDER}/finding-05/patch/0001-drm-amdgpu-don-t-touch-shmem-before-the-guest-create.patch"),
    ], report)
    folder("virgl__virglrenderer__1.3.0-missing-drm-fixes", [
        ("logs/munmap-length.log", f"{ev}/t2-130-drm-munmap-three-arms.log"),
        ("logs/verification-run.log", f"{vl}/01-virgl-independent-3arm.log"),
        ("logs/drm-commits-since-1.3.0.log", f"{CHECKS}/drm-commits-since-1.3.0.log"),
        ("drm-commits-since-1.3.0.sh", f"{CHECKS}/drm-commits-since-1.3.0.sh"),
    ], report)
    fz = f"{FINDER}/fuzzing"
    folder("QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14", [
        *[(f"target1/{n}", f"{fz}/target1/{n}") for n in sorted(os.listdir(f"{fz}/target1"))],
        ("target1/env.sh", ENV_SH),
        *[(f"target2/{n}", f"{fz}/target2/{n}") for n in sorted(os.listdir(f"{fz}/target2"))],
        *[(f"builds/{n}", f"{fz}/{n}") for n in sorted(os.listdir(fz)) if n.endswith(".diff")],
        *[(f"triage/{n}", f"{fz}/{n}") for n in ("campaigns.json", "A1-buckets.txt", "A1-hangs.txt", "A2-buckets.txt",
                                                 "A2-hangs.txt", "B1-hangs-on-hard.json", "B1-hangs-on-hard2.json")],
        ("logs/build-env.txt", f"{ev}/build-env.txt"),
        ("logs/replay-stock-vs-fixed.log", f"{ev}/replay-stock-vs-fixed.log"),
        ("logs/final-campaign-replays.log", f"{ev}/final-long-campaign-replays.log"),
        ("logs/empty-ring-replay.log", f"{ev}/t1-empty-ring-replay.log"),
        ("logs/mock-sigbus-triage.log", f"{ev}/t2-c1-sigbus-mock-artifact.log"),
    ], report)
    sums = []
    rdir = os.path.join(TRACKER, "proofs", "QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14", "reproducers")
    for n in sorted(os.listdir(f"{fz}/reproducers")):
        hexdump(f"{fz}/reproducers/{n}", os.path.join(rdir, n + ".hex"), sums)
    with open(os.path.join(rdir, "SHA256SUMS"), "w") as fh:
        fh.write("\n".join(sums) + "\n")
    print(f"  {len(sums)} hex dumps, all restore to their bytes")
    folder("QubesOS__qubes-virtgpu-host__no-preview-packages", [
        ("logs/preview-packages-check.log", f"{ev}/preview-packages-check.log"),
        ("logs/repo-check.log", f"{CHECKS}/repo-check.log"),
        ("logs/heads-first.txt", f"{ev}/heads-ls-remote.txt"),
        ("logs/heads-second.txt", f"{ev}/heads-ls-remote-2.txt"),
        ("logs/heads-end-of-audit.txt", f"{ev}/heads-ls-remote-final.txt"),
        ("logs/heads-at-publication.log", f"{CHECKS}/heads-at-publication.log"),
        ("repo-check.sh", f"{CHECKS}/repo-check.sh"),
        ("heads-check.sh", f"{CHECKS}/heads-check.sh"),
    ], report)
    folder("virgl__virglrenderer__amdgpu-blob-size-exposure-checks", [
        (n, f"{CHECKS}/{n}") for n in (
            "package-check.log", "run-package-check.sh", "check-in-container.sh",
            "library-check-one-line.log", "library-check-one-line.sh",
            "map-function-origin.log", "map-function-origin.sh",
            "vmm-option-check.log", "vmm-option-check.sh",
            "upstream-fix-state.log", "upstream-fix-state.sh",
            "mr-diff-check.log", "mr-diff-check.py")
    ], report)
    if report:
        print("LEFTOVERS:")
        print("\n".join(report))
        sys.exit(1)
    print("no leftover identifier")


if __name__ == "__main__":
    main()
