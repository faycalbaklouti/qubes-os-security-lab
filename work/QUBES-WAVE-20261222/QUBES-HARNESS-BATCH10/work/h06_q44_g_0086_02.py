import sys
import os
import re
import string
import asyncio
import subprocess
import tempfile
import pathlib

TREES = {
    "r44": ("<lanes>/qubeswave/trees/r44/qubes-core-admin", "<lanes>/qubeswave/trees/r44/qubes-vmm-xen-stubdom-linux"),
    "r43": ("<lanes>/qubeswave/trees/r43/qubes-core-admin", "<lanes>/qubeswave/trees/r43/qubes-vmm-xen-stubdom-linux"),
}

def extract_ifname_block(init_path):
    lines = pathlib.Path(init_path).read_text().splitlines()
    start = next(i for i, l in enumerate(lines) if 'grep -cim1 "ifname="' in l)
    depth = 0
    end = start
    for i in range(start, len(lines)):
        s = lines[i].strip()
        if s.startswith("if "):
            depth += 1
        elif s == "fi":
            depth -= 1
            if depth == 0:
                end = i
                break
    return start + 1, end + 1, "\n".join(lines[start:end+1])

def run_tree(tag, admin_path, stub_path):
    print(f"================ TREE: {tag} ================")
    misc_txt = pathlib.Path(admin_path, "qubes/api/misc.py").read_text()
    m = re.search(r'safe_set\s*=\s*(.+)', misc_txt)
    safe_set = string.ascii_letters + string.digits + "-.,_= "
    print(f"misc.py safe_set line: {m.group(0) if m else 'NOT FOUND'}")

    payloads = ["ifname=lo,", "ifname=-v,", "ifname=-e lo,", "ifname=-Z,", "ifname=evil_token,"]
    for p in payloads:
        print(f"  FeaturesRequest safe_set check {p!r:22s} -> allowed={all(c in safe_set for c in p)}")

    for mod in list(sys.modules):
        if mod == "qubes" or mod.startswith("qubes."):
            del sys.modules[mod]
    sys.path.insert(0, admin_path)
    try:
        from qubes.ext.core_features import CoreFeatures
        class FakeVM:
            def __init__(self):
                self.features = {}
                self.name = "standalone-hvm"
                self.appvm_default_bootmode = None
        vm = FakeVM()
        cf = CoreFeatures()
        asyncio.run(cf.qubes_features_request(vm, "features-request", untrusted_features={
            "boot-mode.kernelopts.pwn": "ifname=lo, ifname=-v,",
            "boot-mode.name.pwn": "Mode1",
            "boot-mode.active": "pwn",
        }))
        print(f"  CoreFeatures stored on StandaloneVM: {vm.features}")
    finally:
        sys.path.pop(0)

    init_file = pathlib.Path(stub_path, "rootfs/init")
    s_ln, e_ln, block = extract_ifname_block(init_file)
    print(f"Extracted unmodified rootfs/init:{s_ln}-{e_ln}:")
    for l in block.splitlines():
        print("  | " + l)

    with tempfile.TemporaryDirectory(prefix=f"h06_{tag}_") as td:
        ifup_log = pathlib.Path(td) / "ifup.log"
        ifup_stub = pathlib.Path(td) / "qemu-ifup-stub"
        ifup_stub.write_text(f"#!/bin/sh\nprintf 'CALLED_QEMU_IFUP argc=%d arg1=[%s]\\n' \"$#\" \"$1\" >> {ifup_log}\n")
        ifup_stub.chmod(0o755)

        test_block = block.replace("/etc/qemu-ifup", str(ifup_stub))

        cases = [
            ("NO_NIC_LO", "0", "-append\nroot=/dev/xvda ifname=lo, quiet\n"),
            ("NO_NIC_GREP_OPT_V", "0", "-append\nroot=/dev/xvda ifname=-v,\n"),
            ("NO_NIC_GREP_OPT_E", "0", "-append\nroot=/dev/xvda ifname=-e lo,\n"),
            ("NO_NIC_GREP_OPT_BAD", "0", "-append\nroot=/dev/xvda ifname=-Z,\n"),
            ("WITH_NIC_NEWLINE_SPLIT", "1", "-append\nroot=/dev/xvda ifname=evil_tok,\n-netdev\ntype=tap,id=net0,ifname=vif10.0-emu,br=xenbr0,script=no\n"),
            ("CONTROL_NORMAL_NIC", "1", "-append\nroot=/dev/xvda quiet\n-netdev\ntype=tap,id=net0,ifname=vif10.0-emu,br=xenbr0,script=no\n"),
        ]
        for cname, has_nic, dm_args in cases:
            if ifup_log.exists():
                ifup_log.unlink()
            setup_nic = "ip link add vif10.0-emu type dummy" if has_nic == "1" else "true"
            script = f"""
{setup_nic}
VIFNAME=""
{test_block}
printf 'FINAL_VIFNAME=[%s]\\n' "$VIFNAME"
"""
            p = subprocess.Popen(
                ["unshare", "-Urn", "/usr/bin/busybox", "sh", "-c", script],
                env={"PATH": "/usr/sbin:/usr/bin:/sbin:/bin", "dm_args": dm_args},
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            )
            try:
                out, err = p.communicate(timeout=0.8)
                timed_out = False
            except subprocess.TimeoutExpired:
                p.kill()
                out, err = p.communicate()
                timed_out = True
            ifup_out = ifup_log.read_text().strip() if ifup_log.exists() else "NOT_CALLED"
            err_lines = err.strip().splitlines()[:2]
            print(f"CASE {cname:24s} | timeout={timed_out} rc={p.returncode} | stdout={out.strip()!r} | stderr_head={err_lines!r} | ifup={ifup_out!r}")

if __name__ == "__main__":
    for tag, (ap, sp) in TREES.items():
        run_tree(tag, ap, sp)
