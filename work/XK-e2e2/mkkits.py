#!/usr/bin/env python3
"""Build the finalized xen-devel RFC mail kits for lane XK-e2e2 (run on aws)."""
import os
import re
import shutil
import subprocess

R = "/srv/qubes-lab/runs/completion-20261212"
WT = R + "/XK-e2e/wt-xen"
OUT = R + "/XK-e2e2/kits"
NOTES = R + "/XK-e2e2/notes"
BASE = "fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4"

X86 = ['Jan Beulich <jbeulich@suse.com>', 'Andrew Cooper <andrew.cooper3@citrix.com>',
       '"Roger Pau Monné" <roger.pau@amd.com>', 'Teddy Astie <teddy.astie@vates.tech>']
SEC = 'security@xenproject.org'
KITS = [
    # kit, branch, note, cc, security
    ("01-vpic-poll-lock", "xk/vpic", "vpic.txt", X86, True),
    ("02-vcpu-time-remote-update", "xk/vcpu-time", "time.txt", X86, True),
    ("03-gnttab-eperm", "xk/gnttab", "gnttab.txt",
     ['Andrew Cooper <andrew.cooper3@citrix.com>', 'Anthony PERARD <anthony.perard@vates.tech>',
      'Michal Orzel <michal.orzel@amd.com>', 'Jan Beulich <jbeulich@suse.com>',
      'Julien Grall <julien@xen.org>', '"Roger Pau Monné" <roger.pau@amd.com>',
      'Stefano Stabellini <sstabellini@kernel.org>'], False),
    ("xen-hvm-mtrr-save", "xk/mtrr", "mtrr.txt", X86, False),
    ("xen-hypfs-path-buffer", "xk/hypfs", "hypfs.txt", ['Juergen Gross <jgross@suse.com>'], False),
    ("xen-libxl-qmp-early-reply", "xk/qmp", "qmp.txt",
     ['Anthony PERARD <anthony.perard@vates.tech>', 'Juergen Gross <jgross@suse.com>'], False),
    ("xen-vchan-socket-proxy-eagain", "xk/vchan", "vchan.txt",
     ['Anthony PERARD <anthony.perard@vates.tech>',
      'Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>'], False),
]
VTD = ("xen-vtd-fault-regs-rmrr", "xk/vtd", X86)


def git(*a):
    return subprocess.run(["git", "-C", WT] + list(a), check=True, capture_output=True, text=True).stdout


def note(name):
    common = open(os.path.join(NOTES, "common.txt")).read().strip()
    body = open(os.path.join(NOTES, name)).read().strip()
    return common + "\n\n" + body + "\n"


def insert_note(path, text):
    s = open(path).read()
    i = s.index("\n---\n") + len("\n---\n")
    s = s[:i] + text + "\n" + s[i:]
    open(path, "w").write(s)


def send_sh(kit, files, cc):
    args = ["--to xen-devel@lists.xenproject.org"] + ["--cc %s" % shq(c) for c in cc]
    return ("#!/bin/sh\n# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).\n"
            "set -e\ncd \"$(dirname \"$0\")\"\n"
            "python3 /home/user/perf2/mail/hsend.py \\\n    " + " \\\n    ".join(args) +
            " \\\n    " + " ".join(files) + " \"$@\"\n")


def shq(s):
    return "'" + s.replace("'", "'\\''") + "'"


def main():
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    for kit, br, nfile, cc, sec in KITS:
        d = os.path.join(OUT, kit)
        os.makedirs(d)
        out = git("format-patch", "--subject-prefix=RFC PATCH", "--no-signature", "-o", d, BASE + ".." + br)
        files = [os.path.basename(p) for p in out.split()]
        assert len(files) == 1, (kit, files)
        insert_note(os.path.join(d, files[0]), note(nfile))
        ccl = cc + ([SEC] if sec else [])
        open(os.path.join(d, "recipients.txt"), "w").write(
            "To: xen-devel@lists.xenproject.org\n" + "".join("Cc: %s\n" % c for c in ccl))
        open(os.path.join(d, "send.sh"), "w").write(send_sh(kit, files, ccl))
        os.chmod(os.path.join(d, "send.sh"), 0o755)
    kit, br, cc = VTD
    d = os.path.join(OUT, kit)
    os.makedirs(d)
    out = git("format-patch", "--subject-prefix=RFC PATCH", "--no-signature", "--cover-letter",
              "-o", d, BASE + ".." + br)
    files = [os.path.basename(p) for p in out.split()]
    assert len(files) == 3, files
    cov = os.path.join(d, files[0])
    s = open(cov).read()
    s = re.sub(r"^From: .*$", "From: faycalbaklouti <uugzozefng@proton.me>", s, count=1, flags=re.M)
    s = s.replace("*** SUBJECT HERE ***",
                  "VT-d: walk all fault registers and stop RMRR scope walks at the end")
    s = s.replace("*** BLURB HERE ***", open(os.path.join(NOTES, "vtd-cover.txt")).read().strip())
    open(cov, "w").write(s)
    for f in files[1:]:
        insert_note(os.path.join(d, f), "RFC without Signed-off-by, prepared with an AI coding assistant;\n"
                    "see the cover letter for why and for the test results.\n")
    open(os.path.join(d, "recipients.txt"), "w").write(
        "To: xen-devel@lists.xenproject.org\n" + "".join("Cc: %s\n" % c for c in cc))
    open(os.path.join(d, "send.sh"), "w").write(send_sh(kit, files, cc))
    os.chmod(os.path.join(d, "send.sh"), 0o755)
    # checks
    for root, _, fs in os.walk(OUT):
        for f in fs:
            if not f.endswith(".patch"):
                continue
            t = open(os.path.join(root, f)).read()
            assert not re.search(r"^\s*Signed-off-by:", t, re.M), f
            assert "sisyphus" not in t.lower(), f
            for h in re.findall(r"^Fixes: ([0-9a-f]{12}) ", t, re.M):
                git("cat-file", "-e", h + "^{commit}")
            for m in re.findall(r"^From: (.*)$", t, re.M):
                assert m == "faycalbaklouti <uugzozefng@proton.me>", (f, m)
    print("kits written to", OUT)


if __name__ == "__main__":
    main()
