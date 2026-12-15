import os, re, subprocess, json, shutil

L = "/srv/qubes-lab/runs/completion-20261212/H2-public-fixes"
X = L + "/xen"
BASE = "fd1959f8f6f5"

RFC_NOTE = (
    "RFC only because the author writes under a pseudonym and cannot\n"
    "certify the DCO, so there is no Signed-off-by and the patch cannot be\n"
    "committed as is. If the change is useful, please take it over under\n"
    "your own name. It was prepared with the help of an AI coding assistant.\n"
)

BUILD_X86 = (
    "Built on staging (fd1959f8f6f5) for x86_64 with defconfig, both\n"
    "CONFIG_DEBUG=y and CONFIG_DEBUG=n, gcc 13.3, no warnings. Not built\n"
    "for arm64 (no cross toolchain at hand). Not booted.\n"
)

KITS = [
    {
        "name": "xen-hvm-mtrr-save",
        "branch": "h2/mtrr",
        "notes": [
            RFC_NOTE + "\n" + BUILD_X86 + "\n"
            "Observed on a running Xen 4.19.6 host, which has the same code: for\n"
            "an HVM guest booted through hvmloader, xen-hvmctx prints var 0..7\n"
            "all as base 0x00000f0000000 mask 0x0fffff8000800 (valid bit set),\n"
            "i.e. eight copies of range 0. The fixed version was not run.\n"
        ],
    },
    {
        "name": "xen-vtd-fault-regs-rmrr",
        "branch": "h2/vtd",
        "cover": True,
        "cover_subject": "VT-d: two small register/array bound fixes",
        "cover_body": (
            "Two independent fixes in the VT-d driver, found by reading the code.\n"
            "Neither changes behaviour on a correctly working system beyond what\n"
            "the commit messages describe, and either can go in on its own.\n"
            "\n"
            "Patch 1: clear_fault_bits() stops after the first fault recording\n"
            "register on most hardware, so stale F bits in the others survive\n"
            "(re)initialisation.\n"
            "\n"
            "Patch 2: for_each_rmrr_device() reads one element past the device\n"
            "scope array before checking the index.\n"
            "\n"
            "Both are reached only at boot/resume or while walking ACPI-provided\n"
            "data, not from a guest.\n"
            "\n" + BUILD_X86 + "(Each patch built on its own and both together.)\n"
            "\n" + RFC_NOTE
        ),
        "notes": [RFC_NOTE, RFC_NOTE],
    },
    {
        "name": "xen-hypfs-path-buffer",
        "branch": "h2/hypfs",
        "notes": [
            RFC_NOTE + "\n" + BUILD_X86 +
            "The race itself was not reproduced; the patch follows from reading\n"
            "do_hypfs_op() and the lock it takes.\n"
        ],
    },
    {
        "name": "xen-libxl-qmp-early-reply",
        "branch": "h2/qmp",
        "notes": [
            RFC_NOTE + "\n"
            "Tested in user space against the real libxl on staging (fd1959f8f6f5,\n"
            "libxenlight.a built with ASan/UBSan, xc/xs and the slow lock stubbed,\n"
            "a fake QMP peer on a Unix socket):\n"
            "- greeting and capabilities reply sent together: before, the process\n"
            "  aborts on assert(!ev->tx_buf); after, ERROR_PROTOCOL_ERROR_QMP;\n"
            "- duplicate reply before the caller's command is sent: before, the\n"
            "  callback gets rc=0 with that data; after, ERROR_PROTOCOL_ERROR_QMP;\n"
            "- a normal greeting/capabilities/command exchange still succeeds.\n"
            "Not tried against a real QEMU or stub domain.\n"
        ],
    },
    {
        "name": "xen-vchan-socket-proxy-eagain",
        "branch": "h2/vchan",
        "notes": [
            RFC_NOTE + "\n"
            "Tested in user space with the real vchan-socket-proxy.c from staging\n"
            "and libxenvchan stubbed: select() is made to report the socket\n"
            "readable when no data is there, so read() fails with EAGAIN. Before,\n"
            "ASan reports a negative-size memmove() in vchan_wr(); after, insiz\n"
            "stays 0. Built with -Wall -Wextra -Werror. When EAGAIN happens on a\n"
            "real system was not investigated beyond the spurious-wakeup case.\n"
        ],
    },
]


def run(cmd, cwd=X):
    return subprocess.run(cmd, cwd=cwd, shell=True, check=True,
                          capture_output=True, text=True).stdout


def add_note(path, note):
    s = open(path).read()
    i = s.index("\n---\n") + len("\n---\n")
    s = s[:i] + note + "\n" + s[i:]
    open(path, "w").write(s)


summary = {}
for k in KITS:
    d = f"{L}/kits/{k['name']}"
    if os.path.isdir(d):
        shutil.rmtree(d)
    os.makedirs(d)
    args = f"--subject-prefix='RFC PATCH' -o {d} {BASE}..{k['branch']}"
    if k.get("cover"):
        args = "--cover-letter " + args
    files = run(f"git format-patch {args}").split()
    patches = [f for f in files if not f.endswith("0000-cover-letter.patch")]
    for f, note in zip(patches, k["notes"]):
        add_note(f, note)
    for f in files:
        if f.endswith("0000-cover-letter.patch"):
            s = open(f).read()
            s = s.replace("*** SUBJECT HERE ***", k["cover_subject"])
            s = s.replace("*** BLURB HERE ***", k["cover_body"].rstrip("\n"))
            open(f, "w").write(s)
    rec = run(f"./scripts/get_maintainer.pl --no-rolestats --no-git --no-git-fallback {' '.join(patches)}")
    rec = [r for r in rec.splitlines() if r.strip() and "konrad.wilk@oracle.com" not in r]
    with open(f"{d}/recipients.txt", "w") as fh:
        fh.write("# To:\nxen-devel@lists.xenproject.org\n# Cc (scripts/get_maintainer.pl --no-rolestats, konrad.wilk@oracle.com removed):\n")
        for r in rec:
            if "xen-devel@lists.xenproject.org" in r:
                continue
            fh.write(r + "\n")
    # check: applies with git am on a clean staging tree
    chk = subprocess.run(
        f"git checkout -q --detach {BASE} && git -c user.name=check -c user.email=check@invalid am -q {' '.join(patches)} && echo AM_OK; git am --abort 2>/dev/null; git checkout -q --detach {BASE}",
        cwd=X, shell=True, capture_output=True, text=True)
    summary[k["name"]] = {"files": [os.path.basename(f) for f in files],
                          "recipients": rec, "git_am": chk.stdout.strip() or chk.stderr.strip()}
print(json.dumps(summary, indent=1))
