#!/usr/bin/env python3
"""Put the key verbatim harness output into each kit (cover letter, or below --- for a single patch)."""
import glob, re
L = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc"
MAP = {"usbip": ["harness-usbip-stub.log", "harness-vhci-unlink.log"],
       "xen-netfront": ["harness-netfront-rx.log"],
       "xen-netback": ["harness-netback-ctrl.log"],
       "xen": ["harness-x86xen-discontig.log", "harness-gntalloc.log"]}
for kit, logs in MAP.items():
    block = ["Key output of the userspace tests (excerpt, sanitizer addresses trimmed;", "base = c7e6e95444f8, harness ring size 64):", ""]
    for lg in logs:
        t = open(f"{L}/logs/{lg}").read()
        block.append(f"  {lg}:")
        block += ["    " + x for x in t.split("==== SUMMARY\n")[1].strip().splitlines()]
        for ln in re.findall(r"^---- \[base\] .*FAIL.*$", t, re.M):
            ln = re.sub(r" at pc 0x\S+ bp 0x\S+ sp 0x\S+", "", ln)
            ln = re.sub(r"logs/\S+/real_funcs.inc", "real_funcs.inc", ln)
            block.append("    " + ln[:220])
        block.append("")
    text = "\n".join(block).rstrip() + "\n"
    cover = glob.glob(f"{L}/kits/{kit}/0000-cover-letter.patch")
    if cover:
        p = cover[0]
        t = open(p).read()
        marker = "\nNo Signed-off-by:"
        assert marker in t and "Key output" not in t
        t = t.replace(marker, "\n" + text + marker, 1)
    else:
        p = glob.glob(f"{L}/kits/{kit}/0001-*.patch")[0]
        t = open(p).read()
        head, sep, tail = t.partition("\n---\n")
        diffstat = tail.index("\n drivers/")
        assert "Key output" not in t
        t = head + sep + tail[:diffstat] + "\n" + text + tail[diffstat:]
    open(p, "w").write(t)
    print("updated", p)
