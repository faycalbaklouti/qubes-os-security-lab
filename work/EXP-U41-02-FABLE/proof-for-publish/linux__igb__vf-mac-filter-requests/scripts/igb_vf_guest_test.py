#!/usr/bin/env python3
# The igb VF MAC filter test with the VF in a guest of its own.
#
# Run as root on the machine that drives the igb PF (see
# igb_vf_filter_test.py for the setup). It also needs KVM, an IOMMU, vfio-pci
# and qemu-system-x86_64, and a guest kernel and initramfs under /guest whose
# init runs guest_init.py. VF0 goes to a KVM guest through vfio-pci. The first
# guest asks for the address of the PF and for one more address, and is then
# killed. A second guest gets the same VF and asks for nothing.

import glob
import os
import socket
import subprocess
import sys
import threading
import time

import igb_vf_filter_test as t

GUEST_KERNEL = "/guest/bzImage"
GUEST_INITRD = "/guest/initramfs.cpio.gz"
ADDR_GUEST_FILTER = "02:00:00:00:03:01"


class Guest:
    def __init__(self, bdf, filters):
        cmd = ["qemu-system-x86_64", "-machine", "q35,accel=kvm", "-cpu", "host",
               "-m", "1536", "-smp", "1", "-nodefaults", "-display", "none",
               "-serial", "stdio", "-no-reboot",
               "-kernel", GUEST_KERNEL, "-initrd", GUEST_INITRD,
               "-append", "console=ttyS0 panic=-1 loglevel=4 peer=%s filters=%s"
               % (t.mac_of(t.PEER), ",".join(filters)),
               "-device", "pcie-root-port,id=rp1,chassis=1,slot=1",
               "-device", "vfio-pci,host=%s,bus=rp1" % bdf]
        print("$ " + " ".join(cmd), flush=True)
        self.proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                     stderr=subprocess.STDOUT, text=True, errors="replace")
        self.lines = []
        self.lock = threading.Lock()
        threading.Thread(target=self.read_console, daemon=True).start()

    def read_console(self):
        for line in self.proc.stdout:
            line = line.rstrip("\r\n")
            with self.lock:
                self.lines.append(line)
            print("  | " + line, flush=True)

    def wait_for(self, prefix, timeout):
        end = time.time() + timeout
        while time.time() < end:
            with self.lock:
                hits = [line for line in self.lines if line.startswith(prefix)]
            if hits:
                return hits[-1]
            if self.proc.poll() is not None:
                return None
            time.sleep(0.2)
        return None

    def received(self, label):
        with self.lock:
            return self.lines.count("GUEST rx " + label)

    def kill(self):
        self.proc.kill()
        self.proc.wait()


def count(dst, guest):
    """Send frames to dst; return what the PF and the guest received."""
    got = t.count(dst, [t.PF_IF])
    time.sleep(0.5)
    got["guest"] = guest.received("igb-vf-filter-test-%d" % t.sequence[0])
    return got


def frames_from(mac, seconds=3.5):
    """Count the frames that the guest with this MAC sends to the peer."""
    s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
    s.bind((t.PEER, 0))
    s.settimeout(0.2)
    src = bytes(int(x, 16) for x in mac.split(":"))
    seen = 0
    end = time.time() + seconds
    while time.time() < end:
        try:
            data, addr = s.recvfrom(2048)
        except TimeoutError:
            continue
        if addr[2] != t.PACKET_OUTGOING and data[6:12] == src and data[14:23] == b"guest-tx-":
            seen += 1
    s.close()
    return seen


def start_guest(bdf, filters, name):
    guest = Guest(bdf, filters)
    ready = guest.wait_for("GUEST ready", 240)
    t.check("keep", name, ready is not None, ready or "the guest did not come up")
    if ready is None:
        guest.kill()
        return None, None
    return guest, ready.split("mac=")[1]


def main():
    t.PF_BDF = os.path.basename(glob.glob("/sys/bus/pci/drivers/igb/0000:*")[0])
    t.PF_IF = t.netdev_of(t.PF_BDF)
    t.PEER = [os.path.basename(os.path.dirname(os.path.dirname(p)))
              for p in sorted(glob.glob("/sys/class/net/*/device/driver"))
              if os.path.basename(os.readlink(p)) == "virtio_net"][0]
    for ifname in (t.PF_IF, t.PEER):
        t.run("ip link set %s up" % ifname, show=False)
    time.sleep(3)
    t.PF_MAC = t.mac_of(t.PF_IF)
    t.names.update({t.PF_IF: "pf", t.PEER: "peer"})
    print("ENV   kernel=%s pf=%s (%s, %s) peer=%s (%s)"
          % (os.uname().release, t.PF_BDF, t.PF_IF, t.PF_MAC, t.PEER, t.mac_of(t.PEER)),
          flush=True)
    t.run("qemu-system-x86_64 --version | head -1")

    pf_dir = "/sys/bus/pci/devices/%s" % t.PF_BDF
    t.write_sysfs(pf_dir + "/sriov_drivers_autoprobe", "0")
    t.write_sysfs(pf_dir + "/sriov_numvfs", str(t.NUM_VFS))
    time.sleep(2)
    bdf = os.path.basename(os.readlink(pf_dir + "/virtfn0"))
    t.write_sysfs("/sys/bus/pci/devices/%s/driver_override" % bdf, "vfio-pci")
    t.write_sysfs("/sys/bus/pci/drivers_probe", bdf)
    print("ENV   vf0=%s driver=%s" % (bdf, os.path.basename(os.readlink(
        "/sys/bus/pci/devices/%s/driver" % bdf))), flush=True)

    print("\n=== guest 1 gets vf0 and asks for the PF address and one more address", flush=True)
    guest, mac = start_guest(bdf, [t.PF_MAC, ADDR_GUEST_FILTER], "guest-drives-the-vf")
    if guest:
        table = t.rar_table("guest 1 has its filters")
        t.check("owner", "pf-entry-stays-with-pf", table[0] == (t.PF_MAC, ["pf"]),
                "entry 0: %s -> %s" % (table[0][0], "+".join(table[0][1])))
        got = count(t.PF_MAC, guest)
        t.check("owner", "pf-still-receives-its-address", got["pf"] == t.FRAMES, got)
        got = count(ADDR_GUEST_FILTER, guest)
        t.check("keep", "guest-filter-works", got["guest"] == t.FRAMES, got)
        sent = frames_from(mac)
        t.check("keep", "guest-can-send", sent >= 2, "frames from the guest in 3.5 s: %d" % sent)

        print("\n=== guest 1 is killed, vfio resets vf0", flush=True)
        guest.kill()
        time.sleep(3)
        table = t.rar_table("guest 1 killed")
        t.check("reset", "guest-filters-gone-after-kill",
                not t.has_entry(table, ADDR_GUEST_FILTER, "vf0")
                and not t.has_entry(table, t.PF_MAC, "vf0"), "entries of vf0: %d"
                % sum(1 for _, owners in table.values() if "vf0" in owners))
        got = t.count(t.PF_MAC, [t.PF_IF])
        t.check("reset", "pf-receives-its-address-after-kill", got["pf"] == t.FRAMES, got)

    print("\n=== guest 2 gets vf0 and asks for nothing", flush=True)
    guest, mac = start_guest(bdf, [], "next-guest-drives-the-vf")
    if guest:
        t.rar_table("guest 2 is up")
        got = count(ADDR_GUEST_FILTER, guest)
        t.check("reset", "next-guest-gets-no-frames-for-old-filter", got["guest"] == 0, got)
        got = count(t.PF_MAC, guest)
        t.check("reset", "next-guest-gets-no-frames-for-pf-address",
                got["guest"] == 0 and got["pf"] == t.FRAMES, got)
        got = count(mac, guest)
        t.check("keep", "next-guest-receives-its-own-address", got["guest"] == t.FRAMES, got)
        sent = frames_from(mac)
        t.check("keep", "next-guest-can-send", sent >= 2,
                "frames from the guest in 3.5 s: %d" % sent)
        guest.kill()

    print()
    failed = 0
    for group in ("keep", "reset", "owner"):
        oks = [ok for g, ok in t.results if g == group]
        failed += oks.count(False)
        print("GROUP %-5s pass=%d fail=%d" % (group, oks.count(True), oks.count(False)),
              flush=True)
    print("RESULT pass=%d fail=%d" % (len(t.results) - failed, failed), flush=True)
    print("TEST_COMPLETE", flush=True)
    return failed


if __name__ == "__main__":
    sys.exit(main())
