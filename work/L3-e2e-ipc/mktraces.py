#!/usr/bin/python3
"""Build traces.md for each proof dir: collapsed <details> blocks with the exact
commands and verbatim output (before, after, regression), for pasting under the PR summary."""
import pathlib
import re
import sys

P = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/L3-e2e-ipc/proof")


_blocks = []


def block(summary, body, lang=""):
    body = body.rstrip("\n")
    _blocks.append((summary, body))
    return f"<details><summary>{summary}</summary>\n\n```{lang}\n{body}\n```\n\n</details>\n"


def section(text, start, end=None):
    """Lines from the first line matching start up to (not incl.) the next line matching end."""
    out, on = [], False
    for line in text.splitlines():
        if not on and re.search(start, line):
            on = True
        elif on and end and re.search(end, line):
            break
        if on:
            out.append(line)
    return "\n".join(out)


def grep(text, pat):
    return "\n".join(l for l in text.splitlines() if re.search(pat, l))


def write(d, parts):
    import json, shutil
    ci = P / d / "ci.txt"
    if ci.exists():
        parts.append(block("Unit tests / CI on the PR head (GitHub checks)", ci.read_text()))
    (P / d / "traces.md").write_text("\n".join(parts))
    td = P / d / "traces"
    shutil.rmtree(td, ignore_errors=True); td.mkdir()
    meta = []
    for i, (summary, body) in enumerate(_blocks, 1):
        slug = re.sub(r"[^a-z0-9]+", "-", summary.lower()).strip("-")[:40]
        fn = f"{i:02d}-{slug}.txt"
        (td / fn).write_text(body + "\n")
        meta.append({"summary": summary, "path": f"traces/{fn}"})
    (P / d / "blocks.json").write_text(json.dumps(meta, indent=1))
    _blocks.clear()
    print("wrote", d, len(meta), "blocks")


specs = {}

def pr259():
    d = "QubesOS__qubes-core-qrexec__259"; log = (P / d / "run.log").read_text()
    write(d, [
        block("Test script (dom0, bare-metal Qubes OS 4.3.2)", (P / d / "t259.sh").read_text(), "sh"),
        block("Before and after: idle agent context switches (stock 4.3.15 qube vs this change)", section(log, r"^== idle", r"^== 200")),
        block("Regression: 200 qvm-run calls, SIGTERM restarts, shutdown", section(log, r"^== 200")),
        block("Versions", section(log, r"^== 20", r"^== idle")),
    ])

def pr257():
    d = "QubesOS__qubes-core-qrexec__257"; log = (P / d / "run.log").read_text()
    write(d, [
        block("Test script (dom0)", (P / d / "t257.sh").read_text(), "sh"),
        block("Before: stock 4.3.15 caller", section(log, r"=== caller e2e-l3-cstock", r"=== caller e2e-l3-c257")),
        block("After: caller with this change", section(log, r"=== caller e2e-l3-c257", r"=== regression")),
        block("Regression: default-size and normal 1 MiB calls", section(log, r"=== regression")),
    ])

def pr43():
    d = "QubesOS__qubes-app-linux-split-gpg2__43"; log = (P / d / "run.log").read_text(errors="replace")
    log = "\n".join(l if l.isprintable() else re.sub(r"[^\x20-\x7e]", "?", l) for l in log.splitlines())
    write(d, [
        block("Test scripts (dom0 driver, server setup, client-side Assuan probe)",
              (P / d / "t43.sh").read_text() + "\n# ---- sg2_vault_setup.sh\n" + (P / d / "sg2_vault_setup.sh").read_text()
              + "\n# ---- sg2_probe.py\n" + (P / d / "sg2_probe.py").read_text()),
        block("Before: server with main (c72f19ce)", section(log, r"######## server e2e-l3-gvs", r"--- normal use")),
        block("After: server with this change (e1983c03)", section(log, r"######## server e2e-l3-gvp", r"--- normal use")),
        block("Regression: real gpg through split-gpg2-client, both servers", grep(log, r"######## server|^--- normal|^decrypt|^sign with|Good signature|zenity|PKSIGN allowed")),
    ])

def pr156():
    d = "QubesOS__qubes-linux-utils__156"; log = (P / d / "run.log").read_text()
    log = "\n".join(l for l in log.splitlines() if not l.startswith("In order to avoid typing") and l.strip())
    write(d, [
        block("Test script (dom0)", (P / d / "t156.sh").read_text(), "sh"),
        block("Versions and test files", section(log, r"^== 20", r"^== 512")),
        block("Before and after: 512 MiB copies (stock/stock, PR/PR, mixed)", section(log, r"^== 512", r"^== regression")),
        block("Regression: directory tree, qvm-move, interrupted copy", section(log, r"^== regression")),
    ])


def pr49():
    d = "QubesOS__qubes-core-vchan-xen__49"; log = (P / d / "run.log").read_text()
    write(d, [
        block("Test script (dom0)", (P / d / "t49.sh").read_text(), "sh"),
        block("Kernel patch used for the test kernel (xen-evtchn module)", (P / d / "xen-evtchn-add-IOCTL_EVTCHN_STATUS.patch").read_text(), "diff"),
        block("Before: stock libvchan (v49-1 today's default; v49-2 restricted privcmd)",
              section(log, r"^== 20", r"=== e2e-l3-v49-3") + "\n\nconsole of v49-2:\n" + (P / d / "v49-2-console-excerpt.txt").read_text()),
        block("After: this change with the ioctl kernel and restricted privcmd (v49-3)", section(log, r"=== e2e-l3-v49-3", r"=== e2e-l3-v49-4")),
        block("Fallbacks and regression: no ioctl (v49-4, v49-5), ioctl with unrestricted privcmd (v49-6)", section(log, r"=== e2e-l3-v49-4")),
        block("Rerun with the second kernel variant (stricter ioctl patch)", (P / d / "run-kernel-variant2.log").read_text() + "\n\nconsole of v49-2:\n" + (P / d / "v49-2-console-excerpt-variant2.txt").read_text()),
    ])

def pr261():
    d = "QubesOS__qubes-core-qrexec__261"; log = (P / d / "run.log").read_text()
    write(d, [
        block("Test script (dom0)", (P / d / "t261.sh").read_text() + "\n# ---- swap-start.sh (dom0 package swap while the PR-daemon qubes start)\n" + (P / d / "swap-start.sh").read_text(), "sh"),
        block("dom0 package swap: PR qrexec-daemon for x261p, x261m, y261p; stock restored", (P / d / "swaplog-qrexec-261.log").read_text()),
        block("Regression first: normal calls (stock, PR, mixed)", section(log, r"^== 20", r"^== A:")),
        block("Before and after: long command line and long service argument", section(log, r"^== A:", r"^== after")),
        block("After the long calls; extra stock run with 8-60 KB command lines", section(log, r"^== after") + "\n\n" + (P / d / "run-extra.log").read_text()),
    ])

def pr262():
    d = "QubesOS__qubes-core-qrexec__262"; log = (P / d / "run.log").read_text()
    real = [b for b in log.split("== ") if "mode=real" in b]
    write(d, [
        block("Test script (dom0)", (P / d / "t262.sh").read_text(), "sh"),
        block("Before: real policy.RegisterArgument call with the stock 4.3.15 package", "== " + real[0]),
        block("After: real call with the PR package installed in dom0", "== " + real[1] + "\n" + (P / d / "lock-session.log").read_text()),
        block("Before and after: malformed tokens, stock and PR scripts via real qrexec calls (scratch policy dir)", section(log, r"mode=sandbox", r"mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262")),
    ])

def pr256():
    d = "QubesOS__qubes-core-qrexec__256"; log = (P / d / "run.log").read_text()
    write(d, [
        block("Test script (dom0)", (P / d / "t256.sh").read_text(), "sh"),
        block("dom0 package swap: PR qrexec-daemon for e2e-l3-s256p; stock restored", (P / d / "swaplog-qrexec-256.log").read_text()),
        block("Before and after: SIGKILL of the policy handler while the call waits for ask", section(log, r"^== 20", r"^== B:")),
        block("Before and after: unmatched MSG_SERVICE_CONNECT from a local client", section(log, r"^== B:")),
    ])

def qube_lines(text, q):
    out, on = [], False
    for line in text.splitlines():
        if line.startswith(q + ":"):
            on = True; out.append(line)
        elif line.startswith("  ") and on:
            out.append(line)
        else:
            on = False
            if line.startswith("=="):
                out.append(line)
    return "\n".join(out)


def prqdb(d, q):
    log = (P / d / "run.log").read_text()
    head = section(log, r"^== 20", r"^== regression")
    write(d, [
        block("Test script (dom0) and the in-qube flood script", (P / d / "tqdb.sh").read_text() + "\n# ---- swap-start.sh\n" + (P / d / "swap-start.sh").read_text(), "sh"),
        block("dom0 package swaps: base build for e2e-l3-q0, PR build for " + q + "; stock restored", (P / d / "swaplog.log").read_text()),
        block("Versions and daemon hashes", head),
        block("Before: base build (main ec6e8299), qube e2e-l3-q0", qube_lines(section(log, r"^== regression"), "e2e-l3-q0")),
        block("After: this PR, qube " + q, qube_lines(section(log, r"^== regression"), q)),
    ])

def pr88():
    prqdb("QubesOS__qubes-core-qubesdb__88", "e2e-l3-q88")

def pr89():
    prqdb("QubesOS__qubes-core-qubesdb__89", "e2e-l3-q89")

def pr224():
    d = "QubesOS__qubes-vmm-xen__224"; log = (P / d / "run.log").read_text()
    log = re.sub(r"#{10,}", "", log)
    write(d, [
        block("Before: stock xen-libs 4.19.6-7 (nested lab)", section(log, r"^== 20", r"^xen-libs-2001")),
        block("After: xen-libs with this patch", section(log, r"^-- PR xen-libs")),
        block("Bare-metal attempt (stock part only; the PR library was not installed there)", (P / d / "run-baremetal-attempt.log").read_text()),
    ])


if __name__ == "__main__":
    for name in sys.argv[1:]:
        globals()["pr" + name]()
