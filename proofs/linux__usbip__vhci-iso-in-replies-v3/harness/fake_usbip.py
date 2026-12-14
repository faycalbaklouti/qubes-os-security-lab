#!/usr/bin/env python3
"""Fake USB/IP device server for vhci_hcd client tests (lane USBIP-YL).

It plays a USB/IP server whose replies we choose, the way a compromised
sys-usb chooses the RET_SUBMIT replies that a Qubes client qube's vhci_hcd
parses. The guest connects over QEMU user networking and writes the socket
to /sys/devices/platform/vhci_hcd.0/attach, as qubes-usb-proxy's usb-import
does with its qrexec socket. No usbipd handshake is needed for that path.

Devices: uvc (UVC 1.0 camera, 32x16 YUY2, ISO IN wMaxPacketSize 512),
uac (UAC1 mono 48 kHz S16 microphone, ISO IN wMaxPacketSize 100),
sg (vendor class, ISO IN wMaxPacketSize 64, for the SG test module).
Scenario: normal, or one special ISO IN reply at ISO submit number --at.
ISO IN payloads are sent compacted, followed by the descriptors, exactly
like usbip-host's stub_send_ret_submit().
"""
import argparse
import json
import socket
import struct
import time

CMD_SUBMIT, CMD_UNLINK, RET_SUBMIT, RET_UNLINK = 1, 2, 3, 4
DIR_OUT, DIR_IN = 0, 1
EPIPE = -32


def recvall(s, n):
    b = b''
    while len(b) < n:
        c = s.recv(n - len(b))
        if not c:
            raise EOFError
        b += c
    return b


def dev_desc(cls, sub, proto, pid):
    return struct.pack('<BBHBBBBHHHBBBB', 18, 1, 0x0200, cls, sub, proto, 64,
                       0x1209, pid, 0x0100, 0, 0, 0, 1)


def cfg(body, nintf):
    return struct.pack('<BBHBBBBB', 9, 2, 9 + len(body), nintf, 1, 0, 0x80, 250) + body


def intf(num, alt, neps, cls, sub):
    return struct.pack('<BBBBBBBBB', 9, 4, num, alt, neps, cls, sub, 0, 0)


def ep(addr, attr, mps, interval):
    return struct.pack('<BBBBHB', 7, 5, addr, attr, mps, interval)


YUY2 = bytes([0x59, 0x55, 0x59, 0x32, 0, 0, 0x10, 0, 0x80, 0, 0, 0xAA, 0, 0x38, 0x9B, 0x71])
FW, FH, FSZ = 32, 16, 1024


def uvc_config():
    it = struct.pack('<BBBBHBBHHHB', 17, 0x24, 0x02, 1, 0x0201, 0, 0, 0, 0, 0, 2) + b'\0\0'
    ot = struct.pack('<BBBBHBBB', 9, 0x24, 0x03, 2, 0x0101, 0, 1, 0)
    hdr = struct.pack('<BBBHHIBB', 13, 0x24, 0x01, 0x0100, 13 + len(it) + len(ot), 48000000, 1, 1)
    fmt = struct.pack('<BBBBB', 27, 0x24, 0x04, 1, 1) + YUY2 + struct.pack('<BBBBBB', 16, 1, 0, 0, 0, 0)
    rate = FW * FH * 16 * 30
    frm = struct.pack('<BBBBBHHIIIIBI', 30, 0x24, 0x05, 1, 0, FW, FH, rate, rate, FSZ, 333333, 1, 333333)
    vsh = struct.pack('<BBBBHBBBBBBBB', 14, 0x24, 0x01, 1, 14 + len(fmt) + len(frm), 0x81, 0, 2, 0, 0, 0, 1, 0)
    iad = struct.pack('<BBBBBBBB', 8, 0x0B, 0, 2, 0x0E, 0x03, 0, 0)
    body = (iad + intf(0, 0, 0, 0x0E, 0x01) + hdr + it + ot +
            intf(1, 0, 0, 0x0E, 0x02) + vsh + fmt + frm +
            intf(1, 1, 1, 0x0E, 0x02) + ep(0x81, 0x05, 512, 1))
    return dev_desc(0xEF, 0x02, 0x01, 0x7501), cfg(body, 2)


def uac_config():
    it = struct.pack('<BBBBHBBHBB', 12, 0x24, 0x02, 1, 0x0201, 0, 1, 0, 0, 0)
    ot = struct.pack('<BBBBHBBB', 9, 0x24, 0x03, 2, 0x0101, 0, 1, 0)
    hdr = struct.pack('<BBBHHBB', 9, 0x24, 0x01, 0x0100, 9 + len(it) + len(ot), 1, 1)
    gen = struct.pack('<BBBBBH', 7, 0x24, 0x01, 2, 1, 0x0001)
    fmt = struct.pack('<BBBBBBBB', 11, 0x24, 0x02, 1, 1, 2, 16, 1) + (48000).to_bytes(3, 'little')
    eps = struct.pack('<BBBBHBBB', 9, 5, 0x81, 0x05, 100, 4, 0, 0)
    epc = struct.pack('<BBBBBH', 7, 0x25, 0x01, 0, 0, 0)
    body = (intf(0, 0, 0, 0x01, 0x01) + hdr + it + ot +
            intf(1, 0, 0, 0x01, 0x02) + intf(1, 1, 1, 0x01, 0x02) + gen + fmt + eps + epc)
    return dev_desc(0, 0, 0, 0x7502), cfg(body, 2)


def sg_config():
    body = intf(0, 0, 0, 0xFF, 0) + intf(0, 1, 1, 0xFF, 0) + ep(0x81, 0x05, 64, 1)
    return dev_desc(0, 0, 0, 0x7503), cfg(body, 1)


class Device:
    def __init__(self, kind, scenario, at, log):
        self.kind, self.scenario, self.at, self.logf = kind, scenario, at, log
        self.dev, self.cfg = {'uvc': uvc_config, 'uac': uac_config, 'sg': sg_config}[kind]()
        self.alt = {}
        self.probe = bytearray(26)
        self.iso_count = 0
        self.fid = 0
        self.frame_no = 0
        self.pending = []
        self.counter = 0
        self.next_due = None

    def log(self, **kw):
        kw['t'] = round(time.time(), 3)
        self.logf.write(json.dumps(kw) + '\n')
        self.logf.flush()

    # ---- control transfers -------------------------------------------------
    def control(self, setup, data_out):
        rt, req, val, idx, length = struct.unpack('<BBHHH', setup)
        typ = (rt >> 5) & 3
        if typ == 0:
            if req == 6 and rt == 0x80:
                dt, di = val >> 8, val & 0xff
                if dt == 1:
                    return 0, self.dev[:length]
                if dt == 2 and di == 0:
                    return 0, self.cfg[:length]
                return EPIPE, b''
            if req == 0 and rt & 0x80:
                return 0, b'\0\0'[:length]
            if req == 11:
                self.alt[idx & 0xff] = val
                self.log(ev='set_interface', intf=idx & 0xff, alt=val)
                return 0, b''
            if req in (1, 3, 9):
                return 0, b''
            if req == 10:
                return 0, bytes([self.alt.get(idx & 0xff, 0)])[:length]
            if req == 8:
                return 0, b'\x01'
            return EPIPE, b''
        if typ == 1:
            return self.class_req(rt, req, val, idx, length, data_out)
        return EPIPE, b''

    def class_req(self, rt, req, val, idx, length, data_out):
        if self.kind == 'uvc':
            if (idx & 0xff) == 1 and (val >> 8) in (1, 2):
                if req == 0x01:
                    self.probe = bytearray(data_out[:26].ljust(26, b'\0'))
                    return 0, b''
                if req in (0x81, 0x82, 0x83, 0x87):
                    p = bytearray(self.probe)
                    struct.pack_into('<HBBI', p, 0, 0, 1, 1, 333333)
                    struct.pack_into('<II', p, 18, FSZ, 512)
                    return 0, bytes(p[:length])
                if req == 0x85:
                    return 0, struct.pack('<H', 26)[:length]
                if req == 0x86:
                    return 0, b'\x03'[:length]
            if (idx & 0xff) == 0 and req == 0x81 and (val >> 8) == 0x02:
                return 0, b'\0'[:length]
        if self.kind == 'uac':
            if req == 0x81:
                return 0, (48000).to_bytes(3, 'little')[:length]
            if req == 0x01:
                return 0, b''
        return EPIPE, b''

    # ---- ISO IN payloads ---------------------------------------------------
    def uvc_packet(self):
        if not self.pending:
            n = self.frame_no
            self.frame_no += 1
            data = bytes(((n * 31 + i) & 0xff) for i in range(FSZ))
            sizes = [[510, 510, 4], [100, 510, 414], [510, 14, 500], [300, 300, 300, 124]][n % 4]
            pos = 0
            for k, sz in enumerate(sizes):
                last = k == len(sizes) - 1
                self.pending.append(bytes([2, 0x80 | self.fid | (0x02 if last else 0)]) + data[pos:pos + sz])
                pos += sz
            self.fid ^= 1
        return self.pending.pop(0)

    def uac_bytes(self, n):
        b = bytes(((self.counter + i) & 0xff) for i in range(n))
        self.counter += n
        return b

    def iso_reply(self, tbl, iso):
        """Return (descs, data). descs: (offset, length, actual_length, status)."""
        self.iso_count += 1
        special = self.scenario != 'normal' and self.iso_count == self.at
        sub = [(d[0], d[1]) for d in iso]
        descs, data = [], b''
        if self.kind == 'uvc':
            if not special:
                for off, ln in sub:
                    p = self.uvc_packet()
                    descs.append((off, ln, len(p), 0))
                    data += p
                return descs, data, False
            if self.scenario == 'np-less':
                for off, ln in sub[:-1]:
                    p = self.uvc_packet()
                    descs.append((off, ln, len(p), 0))
                    data += p
                return descs, data, True
            short = bytes([2, 0x80 | self.fid]) + b'\xAA\xBB'
            descs = [(off, ln, 0, 0) for off, ln in sub]
            idx = 1 if self.scenario.endswith('f1') else 0
            off = 4097 if self.scenario.startswith('bad') else sub[idx][0]
            descs[idx] = (off, sub[idx][1], len(short), 0)
            return descs, short, True
        if self.kind == 'uac':
            if not special:
                for off, ln in sub:
                    a = min(ln, 96)
                    descs.append((off, ln, a, 0))
                    data += self.uac_bytes(a)
                return descs, data, False
            descs = [(off, ln, 0, 0) for off, ln in sub]
            off = tbl if self.scenario == 'bad-end' else sub[0][0]
            descs[0] = (off, sub[0][1], 4, 0)
            return descs, self.uac_bytes(4), True
        # sg device
        off = 4097 if self.scenario == 'sg-bad' else sub[0][0]
        descs = [(off, sub[0][1], sub[0][1], 0)] + [(o, ln, 0, 0) for o, ln in sub[1:]]
        return descs, bytes(range(sub[0][1])), special

    # ---- connection --------------------------------------------------------
    def serve(self, conn, delay):
        while True:
            hdr = recvall(conn, 48)
            cmd, seq, devid, direction, epn = struct.unpack('>IIIII', hdr[:20])
            if cmd == CMD_SUBMIT:
                flags, tbl, sf, npk, interval = struct.unpack('>IiiiI', hdr[20:40])
                setup = hdr[40:48]
                data_out = recvall(conn, tbl) if direction == DIR_OUT and tbl > 0 else b''
                iso = []
                if npk > 0:
                    raw = recvall(conn, npk * 16)
                    iso = [struct.unpack('>IIIi', raw[i * 16:(i + 1) * 16]) for i in range(npk)]
                if epn == 0:
                    st, data = self.control(setup, data_out)
                    if direction == DIR_IN:
                        self.send_ret(conn, seq, st, len(data), 0, data, [])
                    else:
                        self.send_ret(conn, seq, st, tbl if st == 0 else 0, 0, b'', [])
                elif iso and direction == DIR_IN:
                    descs, data, special = self.iso_reply(tbl, iso)
                    if self.iso_count <= 3 or special or self.iso_count % 200 == 0:
                        self.log(ev='iso_in', n=self.iso_count, seq=seq, tbl=tbl, flags=flags,
                                 submitted=[[d[0], d[1]] for d in iso], replied=descs,
                                 actual=len(data), special=special)
                    self.pace(len(iso), delay)
                    self.send_ret(conn, seq, 0, len(data), len(descs), data, descs)
                else:
                    self.log(ev='unexpected_submit', ep=epn, dir=direction, tbl=tbl, np=npk)
                    self.send_ret(conn, seq, EPIPE, 0, 0, b'', [])
            elif cmd == CMD_UNLINK:
                conn.sendall(struct.pack('>IIIIIi', RET_UNLINK, seq, 0, 0, 0, 0) + b'\0' * 24)
            else:
                self.log(ev='unknown_command', cmd=cmd)
                return

    def pace(self, npk, delay):
        """An isochronous source produces data at a fixed rate: the audio device
        releases one 1 ms packet per millisecond of wall time (catching up after a
        stall); the other devices just leave a short gap between replies."""
        if self.kind != 'uac':
            time.sleep(delay)
            return
        now = time.monotonic()
        if self.next_due is None:
            self.next_due = now
        if self.next_due > now:
            time.sleep(self.next_due - now)
        self.next_due += npk * 0.001

    @staticmethod
    def send_ret(conn, seq, status, actual, npk, data, descs):
        hdr = (struct.pack('>IIIII', RET_SUBMIT, seq, 0, 0, 0) +
               struct.pack('>iiiii', status, actual, 0, npk, 0) + b'\0' * 8)
        conn.sendall(hdr + data + b''.join(struct.pack('>IIIi', *d) for d in descs))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--port', type=int, required=True)
    ap.add_argument('--port2', type=int, default=0)
    ap.add_argument('--device', choices=['uvc', 'uac', 'sg'], required=True)
    ap.add_argument('--scenario', default='normal')
    ap.add_argument('--at', type=int, default=4)
    ap.add_argument('--delay', type=float, default=0.004)
    ap.add_argument('--log', required=True)
    ap.add_argument('--accept-timeout', type=float, default=150)
    a = ap.parse_args()
    logf = open(a.log, 'a')
    plan = [(a.port, a.scenario)] + ([(a.port2, 'normal')] if a.port2 else [])
    socks = []
    for port, _ in plan:
        ls = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        ls.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        ls.bind(('127.0.0.1', port))
        ls.listen(1)
        ls.settimeout(a.accept_timeout)
        socks.append(ls)
    for (port, scen), ls in zip(plan, socks):
        d = Device(a.device, scen, a.at, logf)
        d.log(ev='listen', port=port, device=a.device, scenario=scen, at=a.at)
        try:
            conn, _ = ls.accept()
        except socket.timeout:
            d.log(ev='accept_timeout', port=port)
            continue
        conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        d.log(ev='connected', port=port)
        try:
            d.serve(conn, a.delay)
        except (EOFError, ConnectionResetError, BrokenPipeError) as e:
            d.log(ev='closed', port=port, reason=type(e).__name__, iso_replies=d.iso_count)
        conn.close()


if __name__ == '__main__':
    main()
