#!/usr/bin/env python3
"""Prepare a raw lab log or script for the public proof folder.

The runs used a lab that other test runs share, so the raw logs carry this
run's qube name prefix, other runs' qube names and lab bookkeeping. This
filter changes nothing else:

- "RUNPREFIX-" is removed from qube names (RUNPREFIX-keep becomes keep), also in
  LVM volume names, and /root/RUNDIR becomes /root/proof; RUNPREFIX-work
  becomes mail, because the shared lab has a qube named work of its own;
  in the grep pattern of the qube listing the prefix becomes a placeholder;
- list lines (" - name") that name qubes of other runs are replaced by one
  counted line;
- the device-mapper listing is replaced by one line that says how many
  devices it had and how many were suspended;
- the quoted tail of the package swap log of the test system is cut, with a marker;
- "ARM" in headings and variable names becomes "RUN".

usage: publish_filter.py <in> <out>
"""
import re
import sys

MINE = "RUNPREFIX-"
STOCK_QUBES = {
    "dom0", "anon-whonix", "debian-13-xfce", "default-dvm", "default-mgmt-dvm",
    "fedora-44-xfce", "personal", "sys-firewall", "sys-net", "sys-usb",
    "sys-whonix", "untrusted", "vault", "whonix-gateway-18",
    "whonix-workstation-18", "whonix-workstation-18-dvm", "work",
}
LISTED = re.compile(r"^ - (\S+)\s*$")
DISPOSABLE = re.compile(r"^disp\d+$")
SWAPLOG_TAIL = re.compile(r"tail -\d+ /root/test/SWAP\.log")
DMSETUP = re.compile(r"^(luks-|qubes_dom0-)\S+:(....)\s*$")


def main(src, dst):
    out = []
    others = 0
    devices = suspended = 0
    in_swaplog = False
    for line in open(src, errors="replace").read().splitlines():
        if in_swaplog:
            if not line.startswith("### exit="):
                continue
            out.append("(bookkeeping lines of the test system cut)")
            in_swaplog = False
        dm = DMSETUP.match(line)
        if dm:
            devices += 1
            suspended += dm.group(2)[2] == "s"
            continue
        if devices:
            out.append(
                "(device-mapper listing cut: %d devices, %d suspended)"
                % (devices, suspended)
            )
            devices = suspended = 0
        listed = LISTED.match(line)
        if (
            listed
            and not listed.group(1).startswith(MINE)
            and listed.group(1) not in STOCK_QUBES
            and not DISPOSABLE.match(listed.group(1))
        ):
            others += 1
            continue
        if others:
            out.append(
                " (%d qubes of other test runs on the shared test system not listed)"
                % others
            )
            others = 0
        if SWAPLOG_TAIL.search(line):
            in_swaplog = True
        line = line.replace("grep '^" + MINE + "'", "grep '^<prefix of this run>'")
        line = line.replace("vm--RUNPREFIX--work", "vm--mail")
        line = line.replace(MINE + "work", "mail")
        line = line.replace("vm--RUNPREFIX--", "vm--")
        line = line.replace(MINE, "")
        line = line.replace("/root/RUNDIR", "/root/proof")
        line = line.replace("RUNNAME", "this run")
        line = re.sub(r"\bARM\b", "RUN", line)
        out.append(line)
    open(dst, "w").write("\n".join(out) + "\n")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
