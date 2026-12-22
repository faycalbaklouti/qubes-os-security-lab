#!/usr/bin/env python3
import json
import re
import socket
import sys

def qmp_cmd(sock, f, execute, arguments=None):
    msg = {"execute": execute}
    if arguments is not None:
        msg["arguments"] = arguments
    sock.sendall((json.dumps(msg) + "\n").encode())
    while True:
        line = f.readline()
        if not line:
            raise RuntimeError("QMP closed")
        obj = json.loads(line)
        if "return" in obj:
            return obj["return"]
        if "error" in obj:
            raise RuntimeError(f"QMP error on {execute}: {obj['error']}")

def hmp(sock, f, cmd):
    return qmp_cmd(sock, f, "human-monitor-command", {"command-line": cmd})

def parse_u64(text):
    m = re.search(r":\s*(0x[0-9a-fA-F]+)", text)
    if not m:
        raise RuntimeError(f"Cannot parse hex from HMP output: {text!r}")
    return int(m.group(1), 16)

def main():
    if len(sys.argv) != 3:
        print(f"usage: {sys.argv[0]} <qmp.sock> <syms.json>", file=sys.stderr)
        sys.exit(2)
    qmp_path, syms_path = sys.argv[1], sys.argv[2]
    syms = json.load(open(syms_path))

    sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    sock.connect(qmp_path)
    f = sock.makefile("r", encoding="utf-8", errors="replace")
    greeting = f.readline()
    if not greeting:
        raise RuntimeError("No QMP greeting")
    qmp_cmd(sock, f, "qmp_capabilities")

    qmp_cmd(sock, f, "stop")
    try:
        addr_def_xsc = int(syms["default_xen_spec_ctrl"], 16)
        addr_def_scf = int(syms["default_scf"], 16)
        addr_stack_base = int(syms["stack_base"], 16)
        nr_cpus = int(syms.get("nr_cpus", 4))
        stack_size = int(syms["STACK_SIZE"])
        ci_size = int(syms["sizeof_cpu_info"])
        off_pid = int(syms["off_processor_id"])
        off_xsc = int(syms["off_xen_spec_ctrl"])
        off_ssc = int(syms["off_shadow_spec_ctrl"])
        off_lsc = int(syms["off_last_spec_ctrl"])
        off_scf = int(syms["off_scf"])

        good_cpu = None
        for c in range(nr_cpus):
            hmp(sock, f, f"cpu {c}")
            out = hmp(sock, f, f"x/1gx {addr_stack_base:#x}")
            if "Cannot access memory" not in out:
                sb0 = parse_u64(out)
                if (sb0 >> 40) in (0xffff83, 0xffff82):
                    good_cpu = c
                    break
        if good_cpu is None:
            raise RuntimeError("No vCPU had Xen virtual addresses mapped")

        hmp(sock, f, f"cpu {good_cpu}")
        def_xsc = parse_u64(hmp(sock, f, f"x/1wx {addr_def_xsc:#x}"))
        def_scf = parse_u64(hmp(sock, f, f"x/1bx {addr_def_scf:#x}"))
        print(f"qmp_reader_vcpu={good_cpu}")
        print(f"default_xen_spec_ctrl={def_xsc:#010x} (BHI_DIS_S={(def_xsc >> 10) & 1}) default_scf={def_scf:#04x}")

        for cpu in range(nr_cpus):
            sb = parse_u64(hmp(sock, f, f"x/1gx {addr_stack_base + cpu * 8:#x}"))
            ci = sb + stack_size - ci_size
            pid = parse_u64(hmp(sock, f, f"x/1wx {ci + off_pid:#x}"))
            xsc = parse_u64(hmp(sock, f, f"x/1wx {ci + off_xsc:#x}"))
            ssc = parse_u64(hmp(sock, f, f"x/1wx {ci + off_ssc:#x}"))
            lsc = parse_u64(hmp(sock, f, f"x/1wx {ci + off_lsc:#x}"))
            scf = parse_u64(hmp(sock, f, f"x/1bx {ci + off_scf:#x}"))
            print(f"cpu={cpu} stack_base={sb:#018x} cpu_info={ci:#018x} processor_id={pid} "
                  f"xen_spec_ctrl={xsc:#010x} (BHI_DIS_S={(xsc >> 10) & 1}) "
                  f"shadow_spec_ctrl={ssc:#010x} last_spec_ctrl={lsc:#010x} scf={scf:#04x}")
            if pid != cpu:
                raise RuntimeError(f"Sanity check failed: cpu={cpu} but processor_id={pid}")
    finally:
        qmp_cmd(sock, f, "cont")
        sock.close()

if __name__ == "__main__":
    main()
