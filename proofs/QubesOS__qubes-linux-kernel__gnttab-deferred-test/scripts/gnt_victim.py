#!/usr/bin/python3
# Runs as root in the victim qube (the kernel under test).
# Each cycle frees a pool of grants that the peer qube still maps, so every
# page goes through gnttab_add_deferred(), and starts the free loop shortly
# before the next run of the grant-table reclaim timer (deferred_timer).
# The peer unmaps the pool just after that timer run is due. When Xen parks
# this vCPU inside gnttab_add_deferred() across the timer expiry (the qube is
# capped with "xl sched-credit2 -c"), the timer handler frees an entry that
# is listed but not yet counted and warns.
import argparse
import fcntl
import mmap
import os
import struct
import sys
import time

PAGE = 4096
ALLOC = (24 << 16) | (ord("G") << 8) | 5
DEALLOC = (16 << 16) | (ord("G") << 8) | 6
TRACE = "/sys/kernel/tracing"
MAGIC = 0x4E54474E54474E54
CMD_MAP, CMD_UNMAP, CMD_QUIT = 1, 2, 3
SEQ, CMD, COUNT, DELAY_US, ACK, HELLO = range(6)


def write(path, value):
    with open(path, "w") as f:
        f.write(value)


def alloc(fd, domid, count, writable):
    buf = bytearray(max(24, 16 + 4 * count))
    struct.pack_into("<HHIQ", buf, 0, domid, int(writable), count, 0)
    fcntl.ioctl(fd, ALLOC, buf)
    index = struct.unpack_from("<Q", buf, 8)[0]
    return index, struct.unpack_from("<%dI" % count, buf, 16)


def dealloc(fd, index, count):
    fcntl.ioctl(fd, DEALLOC, struct.pack("<QI4x", index, count))


def ksym(name):
    with open("/proc/kallsyms") as f:
        for line in f:
            addr, _, sym = line.split()[:3]
            if sym == name:
                return int(addr, 16)
    sys.exit("no symbol " + name)


class Peer:
    def __init__(self, ctrl):
        self.ctrl = ctrl
        self.seq = 0

    def get(self, slot):
        return struct.unpack_from("<Q", self.ctrl, 8 * slot)[0]

    def put(self, slot, value):
        struct.pack_into("<Q", self.ctrl, 8 * slot, value)

    def send(self, cmd, refs=(), delay_us=0, wait=True):
        if refs:
            struct.pack_into("<%dI" % len(refs), self.ctrl, PAGE, *refs)
        self.seq += 1
        self.put(COUNT, len(refs))
        self.put(DELAY_US, delay_us)
        self.put(CMD, cmd)
        self.put(SEQ, self.seq)
        if wait:
            self.wait()

    def wait(self, timeout=30.0):
        end = time.monotonic() + timeout
        while self.get(ACK) != self.seq:
            if time.monotonic() > end:
                sys.exit("peer did not answer command %d" % self.seq)


class TimerTrace:
    """Follows deferred_timer through the timer_start and
    timer_expire_entry trace events (trace clock: CLOCK_MONOTONIC)."""

    def __init__(self):
        fn = ksym("gnttab_handle_deferred")
        write(TRACE + "/tracing_on", "0")
        write(TRACE + "/trace", "")
        write(TRACE + "/trace_clock", "mono")
        for event in ("timer_start", "timer_expire_entry"):
            base = "%s/events/timer/%s/" % (TRACE, event)
            write(base + "filter", "function == 0x%x" % fn)
            write(base + "enable", "1")
        write(TRACE + "/tracing_on", "1")
        self.fd = os.open(TRACE + "/trace_pipe", os.O_RDONLY | os.O_NONBLOCK)
        self.rest = b""
        self.offset = None  # jiffies minus CLOCK_MONOTONIC in ms
        self.pending = None  # bucket_expiry of the armed timer
        self.expired = []  # (mono seconds, jiffies) of handler runs

    def poll(self):
        while True:
            try:
                data = os.read(self.fd, 65536)
            except BlockingIOError:
                break
            if not data:
                break
            self.rest += data
        *lines, self.rest = self.rest.split(b"\n")
        for line in lines:
            self.parse(line.decode(errors="replace"))

    def parse(self, line):
        head, sep, tail = line.partition(": timer_")
        if not sep:
            return
        ts = float(head.split()[-1])
        event, _, args = tail.partition(": ")
        fields = dict(
            kv.split("=", 1) for kv in args.replace("[", "").replace("]", "").split() if "=" in kv
        )
        if event == "start":
            jiffies = int(fields["expires"]) - int(fields["timeout"])
            self.calibrate(jiffies, ts)
            self.pending = int(fields["bucket_expiry"])
        elif event == "expire_entry":
            jiffies = int(fields["now"])
            self.calibrate(jiffies, ts)
            self.expired.append((ts, jiffies))
            self.pending = None

    def calibrate(self, jiffies, ts):
        offset = jiffies - int(ts * 1000)
        if self.offset is None or offset > self.offset:
            self.offset = offset

    def mono(self, jiffies):
        return (jiffies - self.offset) / 1000.0


def read_warn_count():
    with open("/sys/kernel/warn_count") as f:
        return int(f.read())


def sleep_until(t):
    while True:
        left = t - time.monotonic()
        if left <= 0:
            return
        if left > 0.002:
            time.sleep(left - 0.002)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--peer-domid", type=int, required=True)
    p.add_argument("--seconds", type=float, default=60)
    p.add_argument("--pool", type=int, default=8192)
    p.add_argument("--lead-ms", type=float, default=20)
    p.add_argument("--delay-ms", type=float, default=1)
    p.add_argument("--ctrl-pages", type=int, default=17)
    a = p.parse_args()

    write("/sys/module/xen_gntalloc/parameters/limit", "1048576")
    fd = os.open("/dev/xen/gntalloc", os.O_RDWR)
    cidx, crefs = alloc(fd, a.peer_domid, a.ctrl_pages, True)
    ctrl = mmap.mmap(
        fd, a.ctrl_pages * PAGE, mmap.MAP_SHARED,
        mmap.PROT_READ | mmap.PROT_WRITE, offset=cidx,
    )
    with open("/run/gnt-ctrl.tmp", "w") as f:
        f.write(",".join(map(str, crefs)))
    os.rename("/run/gnt-ctrl.tmp", "/run/gnt-ctrl")
    peer = Peer(ctrl)
    end = time.monotonic() + 120
    while peer.get(HELLO) != MAGIC:
        if time.monotonic() > end:
            sys.exit("peer did not attach")
        time.sleep(0.01)

    trace = TimerTrace()
    warn_start = read_warn_count()
    print("start uname=%s warn_count=%d pool=%d lead_ms=%g delay_ms=%g"
          % (os.uname().release, warn_start, a.pool, a.lead_ms, a.delay_ms), flush=True)
    t_end = time.monotonic() + a.seconds
    cycles = hits = 0
    while time.monotonic() < t_end:
        trace.poll()
        if trace.pending is None:
            idx, refs = alloc(fd, a.peer_domid, 1, False)
            peer.send(CMD_MAP, refs)
            dealloc(fd, idx, 1)
            peer.send(CMD_UNMAP)
            time.sleep(0.01)
            continue
        t_fire = trace.mono(trace.pending)
        if t_fire - time.monotonic() < 0.3:
            sleep_until(t_fire + 0.05)
            continue
        idx, refs = alloc(fd, a.peer_domid, a.pool, False)
        peer.send(CMD_MAP, refs)
        sleep_until(t_fire - a.lead_ms / 1000)
        warn0 = read_warn_count()
        t0 = time.monotonic()
        delay_us = max(0, int((t_fire + a.delay_ms / 1000 - t0) * 1e6))
        peer.send(CMD_UNMAP, delay_us=delay_us, wait=False)
        dealloc(fd, idx, a.pool)
        t1 = time.monotonic()
        peer.wait()
        sleep_until(t_fire + 0.05)
        trace.poll()
        warned = read_warn_count() - warn0
        cycles += 1
        hits += warned > 0
        ran = [round((ts - t_fire) * 1000, 2) for ts, _ in trace.expired[-3:]]
        print("cycle %d fire=%.4f loop=%.2f..%.2fms handler_runs_ms=%s warnings=%d"
              % (cycles, t_fire, (t0 - t_fire) * 1000, (t1 - t_fire) * 1000, ran, warned),
              flush=True)
    peer.send(CMD_QUIT, wait=False)
    print("end cycles=%d cycles_with_warning=%d warn_count=%d (+%d)"
          % (cycles, hits, read_warn_count(), read_warn_count() - warn_start), flush=True)


if __name__ == "__main__":
    main()
