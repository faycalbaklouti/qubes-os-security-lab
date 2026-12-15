#!/usr/bin/python3
import hashlib
import select
import struct
import subprocess
import sys

from fido2 import cbor
from fido2.ctap1 import Ctap1
from fido2.hid import CtapHidDevice

USB_VM = "e2e-exp-u44-usb"


def qrexec(service: str, payload: bytes):
    p = subprocess.run(
        ["/usr/bin/qrexec-client-vm", USB_VM, service],
        input=payload,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=20,
    )
    return p.returncode, p.stdout, p.stderr


mode = sys.argv[1]

if mode == "empty_check":
    tag = sys.argv[2]
    for svc in ("ctap.GetInfo", "ctap.ClientPin", "u2f.Register"):
        rc, out, _ = qrexec(svc, b"")
        print(f"{tag}_EMPTY_STDIN {svc} rc={rc} stdout={out.hex()}")

elif mode == "arm2_disallowed_subcmds":
    for lbl, sc in [("sub_cmd=True", True), ("sub_cmd=0x08", 8), ("sub_cmd=0x03", 3), ("sub_cmd=0x04", 4)]:
        rc, out, _ = qrexec("ctap.ClientPin", bytes([6]) + cbor.encode({1: 2, 2: sc}))
        print(f"ARM2_REFUSED {lbl} rc={rc} stdout={out.hex()}")

elif mode == "cross_qube_check":
    cred_hash = sys.argv[2]
    rc, out, err = qrexec(f"u2f.Authenticate+{cred_hash}", b"\x02\xa0")
    print(f"CROSS_QUBE_B_ON_WA_CRED rc={rc} stdout={out.hex()} stderr={err.decode(errors='replace').strip()!r}")

elif mode == "f2_checks":
    wa_hash = sys.argv[2]
    dev = next(CtapHidDevice.list_devices())
    c1 = Ctap1(dev)
    ch = hashlib.sha256(b"f2-p1-0").digest()
    app = hashlib.sha256(b"https://f2.test").digest()
    reg = c1.register(ch, app)
    reg.verify(app, ch)
    print(f"F2_CTAP1_REGISTER_P1_0_OK kh_len={len(reg.key_handle)}")

    conn = dev._connection
    cid = dev._channel_id
    conn.write_packet((struct.pack(">IBH", cid, 0x90, 1) + b"\x07").ljust(64, b"\x00"))
    r, _, _ = select.select([conn.handle], [], [], 3.0)
    assert r, "HUNG!"
    pkt = conn.read_packet()
    _rcid, rcmd, rbcnt = struct.unpack(">IBH", pkt[:7])
    print(f"F2_HIDEMU_CTAPERROR_REPLY rcmd={hex(rcmd)} payload={pkt[7:7+rbcnt].hex()}")
    dev.close()

    for lbl, al in [("missing_id", [{}]), ("int_id", [{"id": 123}])]:
        pl = bytes([2]) + cbor.encode({1: "x", 2: b"\x00" * 32, 3: al})
        rc, out, _ = qrexec(f"u2f.Authenticate+{wa_hash}", pl)
        print(f"F2_MALFORMED_ALLOW {lbl} rc={rc} stdout={out.hex()}")
