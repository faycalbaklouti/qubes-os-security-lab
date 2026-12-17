#!/usr/bin/env python3
# Regression test for the MAC filters that an igb VF requests from its PF.
#
# Run as root on a machine with one SR-IOV capable igb port (for example QEMU
# "-device igb"), igbvf for its VFs, and a second NIC on the same wire (here a
# virtio-net device, called the peer). The PF and both VFs are driven by the
# same kernel. Every expectation prints one CHECK line; the exit code is the
# number of failed checks. Groups: keep (must pass on any kernel), reset,
# clear and owner (one group per fix; the series fixes reset and owner).

import glob
import os
import select
import socket
import struct
import subprocess
import sys
import time

ETHERTYPE = 0x88B5
PACKET_OUTGOING = 4
NUM_VFS = 2
FRAMES = 3
# 82576: 24 receive address registers, one for the PF address, one per VF
PF_FILTER_REGISTERS = 24 - 1 - NUM_VFS

ADDR_UNUSED = "02:00:00:00:01:01"
ADDR_PF_MACVLAN = "02:00:00:00:01:02"
ADDR_VF1_FILTER = "02:00:00:00:01:03"
ADDR_SHARED = "02:00:00:00:01:04"
ADDR_F1 = "02:00:00:00:01:11"
ADDR_F2 = "02:00:00:00:01:12"
ADDR_F3 = "02:00:00:00:01:13"
ADDR_CYCLE = "02:00:00:00:01:14"
ADDR_TRUSTED = "02:00:00:00:01:21"
ADDR_HOST_SET = "02:00:00:00:01:f0"
ADDR_NEW_OWN = "02:00:00:00:01:f1"

results = []
names = {}
sequence = [0]


def run(cmd, show=True):
    p = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, text=True)
    if show:
        out = p.stdout.rstrip()
        print("$ %s%s  [rc=%d]" % (cmd, "\n" + out if out else "", p.returncode),
              flush=True)
    return p.returncode, p.stdout


def write_sysfs(path, value):
    with open(path, "w") as f:
        f.write(value)


def mac_of(ifname):
    with open("/sys/class/net/%s/address" % ifname) as f:
        return f.read().strip()


def netdev_of(bdf, timeout=10.0):
    end = time.time() + timeout
    while time.time() < end:
        found = glob.glob("/sys/bus/pci/devices/%s/net/*" % bdf)
        if found:
            return os.path.basename(found[0])
        time.sleep(0.1)
    raise RuntimeError("no netdev for %s" % bdf)


def fmt(detail):
    if isinstance(detail, dict):
        return " ".join("%s=%d/%d" % (k, v, FRAMES) for k, v in detail.items())
    return str(detail)


def check(group, name, ok, detail):
    results.append((group, ok))
    print("CHECK %-5s %-44s %s  %s" % (group, name, "PASS" if ok else "FAIL", fmt(detail)),
          flush=True)


def info(name, detail):
    print("INFO  %-50s %s" % (name, fmt(detail)), flush=True)


def count(dst, receivers):
    """Send FRAMES frames from the peer to dst; return frames seen per netdev."""
    sequence[0] += 1
    label = ("igb-vf-filter-test-%d" % sequence[0]).encode()
    socks = {}
    for ifname in receivers:
        s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
        s.bind((ifname, 0))
        s.setblocking(False)
        socks[ifname] = s
    tx = socket.socket(socket.AF_PACKET, socket.SOCK_RAW)
    tx.bind((PEER, 0))
    to_bytes = lambda m: bytes(int(x, 16) for x in m.split(":"))
    frame = to_bytes(dst) + to_bytes(mac_of(PEER)) + struct.pack("!H", ETHERTYPE) + label
    for _ in range(FRAMES):
        tx.send(frame.ljust(60, b"\0"))
        time.sleep(0.05)
    tx.close()
    seen = {ifname: 0 for ifname in receivers}
    deadline = time.time() + 1.0
    while time.time() < deadline:
        ready, _, _ = select.select(list(socks.values()), [], [], 0.1)
        for ifname, s in socks.items():
            while s in ready:
                try:
                    data, addr = s.recvfrom(2048)
                except BlockingIOError:
                    break
                if addr[2] != PACKET_OUTGOING and data[14:14 + len(label)] == label:
                    seen[ifname] += 1
    for s in socks.values():
        s.close()
    got = {names[ifname]: n for ifname, n in seen.items()}
    print("COUNT dst=%s  %s" % (dst, fmt(got)), flush=True)
    return got


def rar_table(tag):
    """Receive address registers 0-15 of the PF: {index: (address, [owners])}."""
    raw = subprocess.run(["ethtool", "-d", PF_IF, "raw", "on"],
                         stdout=subprocess.PIPE).stdout
    words = struct.unpack("<%dI" % (len(raw) // 4), raw[:len(raw) // 4 * 4])
    table = {}
    for i in range(16):
        low, high = words[179 + i], words[195 + i]
        if not high & 0x80000000:
            continue
        addr = ":".join("%02x" % b for b in struct.pack("<IH", low, high & 0xFFFF))
        pools = (high >> 18) & 0xFF
        owners = ["pf" if p == NUM_VFS else "vf%d" % p for p in range(8) if pools >> p & 1]
        table[i] = (addr, owners)
    print("RAR   %-32s %s" % (tag, " ".join("[%d]=%s->%s" % (i, a, "+".join(o))
                                            for i, (a, o) in sorted(table.items()))),
          flush=True)
    return table


def has_entry(table, addr, owner):
    return any(a == addr and owner in o for a, o in table.values())


def kmsg(text):
    return run("dmesg", show=False)[1].count(text)


def macvlan(lower, name, addr):
    run("ip link add link %s name %s address %s type macvlan && ip link set %s up"
        % (lower, name, addr, name))
    time.sleep(1)


def remove(name):
    run("ip link del %s" % name)
    time.sleep(1)


def fresh_vfs(title):
    numvfs = "/sys/bus/pci/devices/%s/sriov_numvfs" % PF_BDF
    write_sysfs(numvfs, "0")
    time.sleep(1)
    write_sysfs(numvfs, str(NUM_VFS))
    bdfs = [os.path.basename(os.readlink("/sys/bus/pci/devices/%s/virtfn%d" % (PF_BDF, i)))
            for i in range(NUM_VFS)]
    ifs = [netdev_of(b) for b in bdfs]
    for ifname in ifs:
        run("ip link set %s up" % ifname, show=False)
    time.sleep(3)
    names.clear()
    names.update({PF_IF: "pf", ifs[0]: "vf0", ifs[1]: "vf1"})
    print("\n=== %s (vf0=%s %s, vf1=%s %s)" % (title, ifs[0], mac_of(ifs[0]),
                                            ifs[1], mac_of(ifs[1])), flush=True)
    return bdfs, ifs


def rebind(bdf, role):
    write_sysfs("/sys/bus/pci/drivers/igbvf/bind", bdf)
    ifname = netdev_of(bdf)
    run("ip link set %s up" % ifname, show=False)
    time.sleep(3)
    names[ifname] = role
    return ifname


def test_baseline():
    _, (vf0, vf1) = fresh_vfs("baseline")
    got = count(PF_MAC, [PF_IF, vf0])
    check("keep", "pf-receives-its-address", got["pf"] == FRAMES and got["vf0"] == 0, got)
    got = count(mac_of(vf1), [vf1, vf0])
    check("keep", "vf1-receives-its-address", got["vf1"] == FRAMES and got["vf0"] == 0, got)
    info("unmatched address", count(ADDR_UNUSED, [PF_IF, vf0, vf1]))


def test_owner():
    _, (vf0, vf1) = fresh_vfs("owner: vf0 asks for the address of the PF")
    macvlan(vf0, "req0", PF_MAC)
    table = rar_table("vf0 has a filter for the PF address")
    check("owner", "pf-entry-stays-with-pf", table[0] == (PF_MAC, ["pf"]),
          "entry 0: %s -> %s" % (table[0][0], "+".join(table[0][1])))
    got = count(PF_MAC, [PF_IF, vf0])
    check("owner", "pf-still-receives-its-address", got["pf"] == FRAMES, got)
    info("frames for the PF address while vf0 has that filter", got)
    remove("req0")
    table = rar_table("vf0 removed that filter")
    got = count(PF_MAC, [PF_IF, vf0])
    check("clear", "vf0-entry-for-pf-address-gone",
          not has_entry(table, PF_MAC, "vf0") and got["vf0"] == 0, got)

    _, (vf0, vf1) = fresh_vfs("owner: vf0 asks for a PF macvlan address and for a filter of vf1")
    macvlan(PF_IF, "pfmv", ADDR_PF_MACVLAN)
    got = count(ADDR_PF_MACVLAN, [PF_IF, vf0])
    check("keep", "pf-macvlan-address-received", got["pf"] == FRAMES and got["vf0"] == 0, got)
    macvlan(vf0, "req1", ADDR_PF_MACVLAN)
    table = rar_table("vf0 has a filter for the PF macvlan address")
    got = count(ADDR_PF_MACVLAN, [PF_IF, vf0])
    check("owner", "pf-keeps-its-macvlan-address",
          has_entry(table, ADDR_PF_MACVLAN, "pf") and got["pf"] == FRAMES, got)
    remove("req1")
    table = rar_table("vf0 removed its filter for the PF macvlan address")
    got = count(ADDR_PF_MACVLAN, [PF_IF, vf0])
    check("owner", "pf-keeps-its-macvlan-address-after-vf0-clear",
          has_entry(table, ADDR_PF_MACVLAN, "pf") and got["pf"] == FRAMES, got)
    macvlan(vf1, "own1", ADDR_VF1_FILTER)
    got = count(ADDR_VF1_FILTER, [vf1, vf0])
    check("keep", "vf1-filter-works", got["vf1"] == FRAMES and got["vf0"] == 0, got)
    macvlan(vf0, "req2", ADDR_VF1_FILTER)
    table = rar_table("vf0 has a filter for the vf1 filter address")
    got = count(ADDR_VF1_FILTER, [vf1, vf0])
    check("owner", "vf1-keeps-its-filter",
          has_entry(table, ADDR_VF1_FILTER, "vf1") and got["vf1"] == FRAMES, got)
    remove("req2")
    got = count(ADDR_VF1_FILTER, [vf1, vf0])
    check("owner", "vf1-keeps-its-filter-after-vf0-clear", got["vf1"] == FRAMES, got)
    remove("pfmv")

    _, (vf0, vf1) = fresh_vfs("owner: the PF adds an address that vf0 already holds")
    macvlan(vf0, "own0", ADDR_SHARED)
    macvlan(PF_IF, "pfmv", ADDR_SHARED)
    table = rar_table("PF macvlan added on the vf0 filter address")
    got = count(ADDR_SHARED, [vf0, PF_IF])
    check("owner", "vf0-keeps-its-filter-when-pf-adds",
          has_entry(table, ADDR_SHARED, "vf0") and got["vf0"] == FRAMES, got)
    remove("pfmv")
    got = count(ADDR_SHARED, [vf0, PF_IF])
    check("owner", "vf0-keeps-its-filter-when-pf-removes", got["vf0"] == FRAMES, got)

    _, (vf0, vf1) = fresh_vfs("owner: vf0 is reset while it holds addresses of the PF and of vf1")
    macvlan(vf1, "own1", ADDR_VF1_FILTER)
    macvlan(vf0, "req0", PF_MAC)
    macvlan(vf0, "req2", ADDR_VF1_FILTER)
    run("ip link set %s down" % vf0)
    time.sleep(2)
    table = rar_table("vf0 down")
    got = count(PF_MAC, [PF_IF])
    check("reset", "pf-has-its-address-after-vf0-reset",
          table[0] == (PF_MAC, ["pf"]) and got["pf"] == FRAMES, got)
    got = count(ADDR_VF1_FILTER, [vf1])
    check("owner", "vf1-keeps-its-filter-after-vf0-reset",
          has_entry(table, ADDR_VF1_FILTER, "vf1") and got["vf1"] == FRAMES, got)

    _, (vf0, vf1) = fresh_vfs("owner: vf0 asks for a PF address while no register is free")
    run("for i in $(seq 1 %d); do ip link add link %s name pm$i address $(printf "
        "'02:00:00:00:02:%%02x' $i) type macvlan && ip link set pm$i up; done"
        % (PF_FILTER_REGISTERS, PF_IF), show=False)
    time.sleep(2)
    first = "02:00:00:00:02:01"
    before = kmsg("no space for it")
    macvlan(vf0, "req4", first)
    table = rar_table("all registers in use, vf0 asked for a PF address")
    got = count(first, [PF_IF, vf0])
    check("owner", "pf-keeps-its-address-when-table-is-full",
          has_entry(table, first, "pf") and got["pf"] == FRAMES, got)
    check("owner", "request-refused-with-no-space", kmsg("no space for it") > before,
          "new 'no space' messages: %d" % (kmsg("no space for it") - before))
    remove("req4")
    run("ip link del pm%d && ip link del pm%d"
        % (PF_FILTER_REGISTERS, PF_FILTER_REGISTERS - 1), show=False)
    macvlan(vf0, "f1", ADDR_F1)
    got = count(ADDR_F1, [vf0])
    check("keep", "filter-works-when-registers-are-free-again", got["vf0"] == FRAMES, got)
    run("for i in $(seq 1 %d); do ip link del pm$i; done" % (PF_FILTER_REGISTERS - 2),
        show=False)

    _, (vf0, vf1) = fresh_vfs("not changed: an address another function uses as its own MAC")
    macvlan(vf0, "req3", mac_of(vf1))
    info("vf0 filter for the MAC of vf1", count(mac_of(vf1), [vf1, vf0]))
    remove("req3")
    run("ip link set %s address %s" % (vf0, PF_MAC))
    time.sleep(1)
    info("vf0 own MAC set to the PF address", count(PF_MAC, [PF_IF, vf0]))


def test_clear():
    _, (vf0, vf1) = fresh_vfs("clear: vf0 adds two filters and removes one")
    macvlan(vf0, "f1", ADDR_F1)
    macvlan(vf0, "f2", ADDR_F2)
    rar_table("two filters")
    got1, got2 = count(ADDR_F1, [vf0]), count(ADDR_F2, [vf0])
    check("keep", "vf0-first-filter-works", got1["vf0"] == FRAMES, got1)
    check("keep", "vf0-second-filter-works", got2["vf0"] == FRAMES, got2)
    before = kmsg("attempted to set invalid MAC filter")
    remove("f2")
    table = rar_table("second filter removed")
    got = count(ADDR_F2, [vf0])
    check("clear", "removed-filter-is-gone",
          not has_entry(table, ADDR_F2, "vf0") and got["vf0"] == 0, got)
    check("clear", "clear-request-accepted",
          kmsg("attempted to set invalid MAC filter") == before,
          "new 'invalid MAC filter' messages: %d"
          % (kmsg("attempted to set invalid MAC filter") - before))
    got = count(ADDR_F1, [vf0])
    check("keep", "other-filter-kept", got["vf0"] == FRAMES, got)

    _, (vf0, vf1) = fresh_vfs("clear: twenty add and remove cycles, then one more filter")
    before = kmsg("no space for it")
    for i in range(20):
        run("ip link add link %s name cyc address %s type macvlan && ip link set cyc up && "
            "ip link del cyc" % (vf0, ADDR_CYCLE), show=False)
    time.sleep(1)
    macvlan(vf0, "f3", ADDR_F3)
    got = count(ADDR_F3, [vf0])
    check("clear", "filter-after-twenty-cycles", got["vf0"] == FRAMES, got)
    check("clear", "no-space-messages", kmsg("no space for it") == before,
          "new 'no space' messages: %d" % (kmsg("no space for it") - before))


def test_reset():
    _, (vf0, vf1) = fresh_vfs("reset: vf0 goes down with a filter")
    macvlan(vf0, "f1", ADDR_F1)
    check("keep", "filter-present-before-down",
          has_entry(rar_table("vf0 filter"), ADDR_F1, "vf0"), ADDR_F1)
    run("ip link set %s down" % vf0)
    time.sleep(2)
    check("reset", "filter-gone-after-down",
          not has_entry(rar_table("vf0 down"), ADDR_F1, "vf0"), ADDR_F1)
    run("ip link set %s up" % vf0, show=False)
    time.sleep(3)
    got = count(ADDR_F1, [vf0])
    check("keep", "filter-back-after-up",
          has_entry(rar_table("vf0 up again"), ADDR_F1, "vf0") and got["vf0"] == FRAMES, got)
    run("ip link set %s down && ip link set %s up" % (PF_IF, PF_IF))
    time.sleep(8)
    got = count(ADDR_F1, [vf0])
    check("keep", "filter-back-after-pf-down-and-up",
          has_entry(rar_table("PF down and up"), ADDR_F1, "vf0") and got["vf0"] == FRAMES, got)

    bdfs, (vf0, vf1) = fresh_vfs("reset: vf0 unbound, reset by FLR, bound again")
    macvlan(vf0, "f1", ADDR_F1)
    write_sysfs("/sys/bus/pci/drivers/igbvf/unbind", bdfs[0])
    time.sleep(1)
    check("reset", "filter-gone-after-unbind",
          not has_entry(rar_table("vf0 unbound"), ADDR_F1, "vf0"), ADDR_F1)
    write_sysfs("/sys/bus/pci/devices/%s/reset" % bdfs[0], "1")
    time.sleep(1)
    with open("/sys/bus/pci/devices/%s/reset_method" % bdfs[0]) as f:
        info("reset method of the VF", f.read().strip())
    check("reset", "filter-gone-after-flr",
          not has_entry(rar_table("vf0 after FLR"), ADDR_F1, "vf0"), ADDR_F1)
    vf0 = rebind(bdfs[0], "vf0")
    got = count(ADDR_F1, [vf0])
    check("reset", "old-filter-not-delivered-after-rebind", got["vf0"] == 0, got)
    got = count(mac_of(vf0), [vf0])
    check("keep", "rebound-vf-receives-its-address", got["vf0"] == FRAMES, got)

    bdfs, (vf0, vf1) = fresh_vfs("reset: MAC set by the host, trust on, filter, trust off, reset")
    run("ip link set %s vf 0 mac %s" % (PF_IF, ADDR_HOST_SET))
    write_sysfs("/sys/bus/pci/drivers/igbvf/unbind", bdfs[0])
    time.sleep(1)
    vf0 = rebind(bdfs[0], "vf0")
    check("keep", "vf0-uses-host-set-mac", mac_of(vf0) == ADDR_HOST_SET, mac_of(vf0))
    macvlan(vf0, "req0", PF_MAC)
    got = count(PF_MAC, [PF_IF, vf0])
    check("keep", "host-set-mac-refuses-filter-requests",
          got["pf"] == FRAMES and got["vf0"] == 0, got)
    remove("req0")
    run("ip link set %s vf 0 trust on" % PF_IF)
    macvlan(vf0, "f1", ADDR_TRUSTED)
    got = count(ADDR_TRUSTED, [vf0])
    check("keep", "trusted-vf-filter-works", got["vf0"] == FRAMES, got)
    run("ip link set %s vf 0 trust off" % PF_IF)
    run("ip link set %s down" % vf0)
    time.sleep(1)
    run("ip link set %s up" % vf0, show=False)
    time.sleep(3)
    table = rar_table("trust off, vf0 down and up")
    got = count(ADDR_TRUSTED, [vf0])
    check("reset", "filter-gone-after-trust-off-and-reset",
          not has_entry(table, ADDR_TRUSTED, "vf0") and got["vf0"] == 0, got)


def test_keep():
    bdfs, (vf0, vf1) = fresh_vfs("keep: VF MAC changes")
    old = mac_of(vf0)
    run("ip link set %s address %s" % (vf0, ADDR_NEW_OWN))
    time.sleep(1)
    got = count(ADDR_NEW_OWN, [vf0])
    check("keep", "vf0-new-own-mac", got["vf0"] == FRAMES, got)
    write_sysfs("/sys/bus/pci/drivers/igbvf/unbind", bdfs[0])
    time.sleep(1)
    write_sysfs("/sys/bus/pci/devices/%s/reset" % bdfs[0], "1")
    time.sleep(1)
    run("ip link set %s address %s" % (vf1, old))
    time.sleep(1)
    got = count(old, [vf1])
    check("keep", "vf1-takes-the-first-mac-of-vf0", got["vf1"] == FRAMES, got)

    _, (vf0, vf1) = fresh_vfs("keep: IP traffic, each function in its own namespace")
    macvlan(PF_IF, "pfmv", ADDR_PF_MACVLAN)
    for ns, dev, ip in (("peer", PEER, "10.0.9.100"), ("vf0", vf0, "10.0.9.10"),
                        ("vf1", vf1, "10.0.9.11"), ("pfmv", "pfmv", "10.0.9.2")):
        run("ip netns add %s && ip link set %s netns %s && ip -n %s addr add %s/24 dev %s && "
            "ip -n %s link set %s up && ip -n %s link set lo up"
            % (ns, dev, ns, ns, ip, dev, ns, dev, ns), show=False)
    run("ip addr add 10.0.9.1/24 dev %s" % PF_IF, show=False)
    time.sleep(3)
    for src, dst, ip in (("peer", "pf", "10.0.9.1"), ("peer", "pf-macvlan", "10.0.9.2"),
                         ("peer", "vf0", "10.0.9.10"), ("peer", "vf1", "10.0.9.11"),
                         ("vf0", "pf", "10.0.9.1"), ("vf1", "pf", "10.0.9.1"),
                         ("vf0", "vf1", "10.0.9.11"), ("", "peer", "10.0.9.100")):
        out = run(("ip netns exec %s " % src if src else "") + "ping -c 3 -i 0.2 -W 1 " + ip,
                  show=False)[1]
        line = [l for l in out.splitlines() if "packets transmitted" in l]
        check("keep", "ping-%s-to-%s" % (src or "pf", dst),
              bool(line) and "3 received" in line[0], line[0] if line else out.strip()[-80:])


def main():
    global PF_BDF, PF_IF, PF_MAC, PEER
    PF_BDF = os.path.basename(glob.glob("/sys/bus/pci/drivers/igb/0000:*")[0])
    PF_IF = netdev_of(PF_BDF)
    PEER = [os.path.basename(os.path.dirname(os.path.dirname(p)))
            for p in sorted(glob.glob("/sys/class/net/*/device/driver"))
            if os.path.basename(os.readlink(p)) == "virtio_net"][0]
    names[PEER] = "peer"
    for ifname in (PF_IF, PEER):
        run("ip link set %s up" % ifname, show=False)
    time.sleep(3)
    PF_MAC = mac_of(PF_IF)
    print("ENV   kernel=%s pf=%s (%s, %s) peer=%s (%s)"
          % (os.uname().release, PF_BDF, PF_IF, PF_MAC, PEER, mac_of(PEER)), flush=True)
    test_baseline()
    test_owner()
    test_clear()
    test_reset()
    test_keep()
    print()
    failed = 0
    for group in ("keep", "reset", "clear", "owner"):
        oks = [ok for g, ok in results if g == group]
        failed += oks.count(False)
        print("GROUP %-5s pass=%d fail=%d" % (group, oks.count(True), oks.count(False)),
              flush=True)
    print("RESULT pass=%d fail=%d" % (len(results) - failed, failed), flush=True)
    print("TEST_COMPLETE", flush=True)
    return failed


if __name__ == "__main__":
    sys.exit(main())
