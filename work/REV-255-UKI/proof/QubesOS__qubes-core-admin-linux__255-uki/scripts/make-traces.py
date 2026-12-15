#!/usr/bin/env python3
"""Build traces.md for the PR body from the assembled (scrubbed) proof folder."""
import pathlib, re
P = pathlib.Path("/srv/qubes-lab/runs/REV-255-UKI/proof/QubesOS__qubes-core-admin-linux__255-uki")
L = P / "logs"
FENCE = "`" * 3
def rd(p):
    return (L / p).read_text(errors="replace") if (L / p).exists() else f"(missing {p})"
def between(text, start, end=None):
    i = text.find(start)
    if i < 0:
        return f"(not found: {start})"
    j = text.find(end, i + len(start)) if end else -1
    return text[i:j if j > 0 else None].rstrip()
def dom0_step(prefix):
    parts = rd("arms-dom0.txt").split("### dom0: ")[1:]
    out = ["### dom0: " + p.rstrip() for p in parts if p.startswith(prefix)]
    return "\n".join(out) if out else f"(no step {prefix})"
def block(title, body):
    body = body.replace(FENCE, "'" * 3)
    return f"<details><summary>{title}</summary>\n\n{FENCE}\n{body.strip()}\n{FENCE}\n\n</details>\n"
B = []
B.append(block("dracut --print-cmdline on the lab dom0 with this PR",
    between(rd("45-s1-build-ukis.txt"), "=== dracut --print-cmdline with the patched module", "== UKI patched")))
for name, title in [("U1-noho-stock", "Before: initramfs from the stock unified image (4.3.26-1), option on the command line, second disk attached"),
                    ("U2-noho-patched", "After: initramfs from the unified image with this PR"),
                    ("U3-noho-revert", "Reverted: initramfs from the unified image with both commits reverted")]:
    B.append(block(title, rd(f"arm-{name}.txt")))
B.append(block("Placing each unified image's initramfs (byte-for-byte check against its .ramdisk section)", dom0_step("bash /root/r255/usenoho.sh")))
KEY = re.compile(r"^## arm |^RESULT|Init\. ramdisk|LVM uses only|Volume group|Cannot process|R255-TEST-ROOT|EXT4-fs \\(dm-0\\)|^/dev/mapper/qubes_dom0-root|qubes_dom0/root thin|Scanning devices")
def key_lines(name):
    t = rd(f"arm-{name}.txt").splitlines()
    c = rd(f"console/arm-{name}-com1.log").splitlines()
    ram = [l for l in c if "Init. ramdisk" in l][:1]
    keep = [l for l in t if KEY.search(l)]
    return "\n".join(keep[:1] + ram + keep[1:])
hb = []
for name in ["H1-hostonly-stock", "H2-hostonly-patched-noopt", "H3-hostonly-patched-opt", "H4-hostonly-revert"]:
    hb.append(key_lines(name))
B.append(block("Hostonly arms H1-H4 (stock, this PR without the option, this PR with it, reverted): the relevant lines; full logs in the proof folder", "\n\n".join(hb)))
def grep_steps(prefix, pat):
    out = []
    for s in dom0_step(prefix).split("### dom0: ")[1:]:
        lines = s.splitlines()
        out.append("### dom0: " + lines[0] + "\n" + "\n".join(l for l in lines[1:] if re.search(pat, l)))
    return "\n".join(out)
reg = "\n".join([rd("arms-summary.txt"), "",
                 grep_steps("bash /root/r255/qubetest.sh", r"QUBE_OK|rror"),
                 grep_steps("vgs", r"qubes_pool2|qubes_dom0 |QUBE_OK|pool2 "),
                 dom0_step("qvm-pool add"),
                 grep_steps("qvm-remove -f e2e-rev255-pool2vm", r"pool2:"),
                 grep_steps("bash /root/r255/setarg.sh on && bash /root/r255/usenoho.sh patched && cat", r"IDTYPE|rd\.qubes|print-cmdline"),
                 grep_steps("bash /root/r255/upgraded.sh on", r"lvm\.conf|IDTYPE|rd\.qubes|print-cmdline")])
B.append(block("Must keep working: every arm, qube starts, the added pool disk, the upgraded layout", reg))
B.append(block("Why the options carry no PVID: LVM 2.03.25 in dom0 with a devices file that has no hostname line", dom0_step("bash /root/r255/refreshcheck.sh")))
B.append(block("Fresh R4.3.2 Btrfs install (stage A: install this PR's build, rebuild the initramfs; stage B: boot it)", rd("64-btrfs-results.txt")))
B.append(block("Static checks and build", rd("shellcheck.txt") + "\n\n" + between(rd("21-build-rpms.txt"), "== qubes-core-dom0-linux-4.3.26-1.1.r255")))
out = "\n".join(B)
(P / "traces.md").write_text(out)
print("traces.md bytes:", len(out))
