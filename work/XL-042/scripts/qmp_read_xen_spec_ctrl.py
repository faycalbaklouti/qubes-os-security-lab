#!/usr/bin/env python3
import json
import re
import socket
import sys


class QMP:
    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(10)
        self.sock.connect(path)
        self.f = self.sock.makefile("rwb", buffering=0)
        self._recv()
        self.cmd("qmp_capabilities")

    def _recv(self):
        while True:
            line = self.f.readline()
            if not line:
                raise RuntimeError("QMP EOF")
            msg = json.loads(line.decode())
            if "event" not in msg:
                return msg

    def cmd(self, execute, arguments=None):
        req = {"execute": execute}
        if arguments is not None:
            req["arguments"] = arguments
        self.f.write((json.dumps(req) + "\n").encode())
        return self._recv()

    def hmp(self, line):
        r = self.cmd("human-monitor-command", {"command-line": line})
        if "error" in r:
            raise RuntimeError(f"HMP error for {line!r}: {r['error']}")
        return r["return"]

    def close(self):
        self.f.close()
        self.sock.close()


def parse_hex_values(hmp_out):
    vals = []
    for line in hmp_out.splitlines():
        if ":" not in line:
            continue
        rhs = line.split(":", 1)[1]
        for tok in rhs.split():
            if re.fullmatch(r"0x[0-9a-fA-F]+", tok):
                vals.append(int(tok, 16))
    return vals


def read_u64(q, vaddr):
    out = q.hmp(f"x /1gx {vaddr:#x}")
    vals = parse_hex_values(out)
    if not vals:
        raise RuntimeError(f"failed to read u64 at {vaddr:#x}: {out!r}")
    return vals[0]


def read_u32(q, vaddr):
    out = q.hmp(f"x /1wx {vaddr:#x}")
    vals = parse_hex_values(out)
    if not vals:
        raise RuntimeError(f"failed to read u32 at {vaddr:#x}: {out!r}")
    return vals[0]


def read_u8(q, vaddr):
    out = q.hmp(f"x /1bx {vaddr:#x}")
    vals = parse_hex_values(out)
    if not vals:
        raise RuntimeError(f"failed to read u8 at {vaddr:#x}: {out!r}")
    return vals[0]


def main():
    if len(sys.argv) < 9:
        sys.exit(
            "usage: qmp_read_xen_spec_ctrl.py QMP_SOCK DEFAULT_XEN_SPEC_CTRL "
            "DEFAULT_SCF STACK_BASE_ADDR NR_CPUS CPUINFO_SIZE "
            "OFF_PROC_ID OFF_SHADOW OFF_XEN OFF_LAST OFF_SCF"
        )

    sock_path = sys.argv[1]
    addr_default_xsc = int(sys.argv[2], 16)
    addr_default_scf = int(sys.argv[3], 16)
    addr_stack_base = int(sys.argv[4], 16)
    nr_cpus = int(sys.argv[5])
    cpuinfo_size = int(sys.argv[6])
    off_proc_id = int(sys.argv[7])
    off_shadow = int(sys.argv[8])
    off_xen = int(sys.argv[9])
    off_last = int(sys.argv[10])
    off_scf = int(sys.argv[11])

    stack_size = 8 * 4096

    q = QMP(sock_path)
    try:
        q.cmd("stop")
        q.hmp("cpu 0")
        def_xsc = read_u32(q, addr_default_xsc)
        def_scf = read_u8(q, addr_default_scf)
        print(
            f"default_xen_spec_ctrl={def_xsc:#010x} (BHI_DIS_S={(def_xsc >> 10) & 1}) "
            f"default_scf={def_scf:#04x}"
        )

        for cpu in range(nr_cpus):
            sb = read_u64(q, addr_stack_base + cpu * 8)
            ci = sb + stack_size - cpuinfo_size
            proc_id = read_u32(q, ci + off_proc_id)
            shadow = read_u32(q, ci + off_shadow)
            xen_sc = read_u32(q, ci + off_xen)
            last_sc = read_u32(q, ci + off_last)
            scf = read_u8(q, ci + off_scf)
            print(
                f"cpu={cpu} stack_base={sb:#018x} cpu_info={ci:#018x} "
                f"processor_id={proc_id} xen_spec_ctrl={xen_sc:#010x} "
                f"(BHI_DIS_S={(xen_sc >> 10) & 1}) shadow_spec_ctrl={shadow:#010x} "
                f"last_spec_ctrl={last_sc:#010x} scf={scf:#04x}"
            )
    finally:
        try:
            q.cmd("cont")
        finally:
            q.close()


if __name__ == "__main__":
    main()
