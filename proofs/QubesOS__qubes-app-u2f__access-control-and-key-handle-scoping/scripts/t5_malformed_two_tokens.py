#!/usr/bin/python3
import hashlib
import struct
import subprocess
import sys
import time

from fido2 import cbor
from fido2.ctap1 import Ctap1
from fido2.hid import CtapHidDevice

USB_VM = "usb-qube"


def qrexec(service: str, payload: bytes, timeout: int = 25):
    t0 = time.monotonic()
    p = subprocess.run(
        ["/usr/bin/qrexec-client-vm", USB_VM, service],
        input=payload,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=timeout,
    )
    dt = time.monotonic() - t0
    return p.returncode, p.stdout, p.stderr, dt


def run_malformed(valid_cred_hash: str):
    print("--- 5a: Empty (0-byte) stdin to all 4 services ---")
    for svc in [
        "ctap.GetInfo",
        "ctap.ClientPin",
        "u2f.Register",
        f"u2f.Authenticate+{valid_cred_hash}",
    ]:
        rc, out, err, dt = qrexec(svc, b"")
        print(f"  EMPTY {svc} -> rc={rc} stdout={out.hex()} dt={dt:.2f}s")

    print("--- 5b: Malformed CBOR / bad types / forbidden CTAP2 commands ---")
    cases = [
        ("truncated_apdu_3B", "u2f.Register", b"\x00\x01\x03"),
        ("bad_cbor_bytes", "ctap.GetInfo", b"\x04\xff\xff\xff"),
        ("ctap2_reset_0x07_via_GetInfo", "ctap.GetInfo", b"\x07"),
        ("ctap2_reset_0x07_via_ClientPin", "ctap.ClientPin", b"\x07"),
        ("ctap2_credmgmt_0x0a_via_ClientPin", "ctap.ClientPin", b"\x0a" + cbor.encode({1: 1})),
        ("ctap2_config_0x0d_via_ClientPin", "ctap.ClientPin", b"\x0d" + cbor.encode({1: 1})),
        ("ClientPin_unknown_subcmd_0x08", "ctap.ClientPin", bytes([0x06]) + cbor.encode({1: 2, 2: 8})),
        ("ClientPin_bool_subcmd_True", "ctap.ClientPin", bytes([0x06]) + cbor.encode({1: 2, 2: True})),
        (
            "GetAssertion_allow_list_int",
            f"u2f.Authenticate+{valid_cred_hash}",
            bytes([0x02]) + cbor.encode({1: "x", 2: b"\x00" * 32, 3: 12345}),
        ),
        (
            "GetAssertion_allow_list_missing_id",
            f"u2f.Authenticate+{valid_cred_hash}",
            bytes([0x02]) + cbor.encode({1: "x", 2: b"\x00" * 32, 3: [{}]}),
        ),
        (
            "GetAssertion_allow_list_nonbytes_id",
            f"u2f.Authenticate+{valid_cred_hash}",
            bytes([0x02]) + cbor.encode({1: "x", 2: b"\x00" * 32, 3: [{"id": 123}]}),
        ),
    ]
    for name, svc, pl in cases:
        rc, out, err, dt = qrexec(svc, pl)
        print(f"  {name} ({svc}) -> rc={rc} stdout={out.hex()} dt={dt:.2f}s")


def run_oversized(mb: int):
    size = mb * 1024 * 1024
    payload = b"\x04" + (b"\x00" * (size - 1))
    rc, out, err, dt = qrexec("ctap.GetInfo", payload, timeout=60)
    print(f"OVERSIZED {mb}MiB -> rc={rc} stdout={out.hex()} dt={dt:.2f}s")


def run_two_tokens_timing():
    rc, out, err, dt = qrexec("ctap.GetInfo", b"\x04", timeout=30)
    print(f"TWO_TOKENS_GET_INFO -> rc={rc} status={hex(out[0]) if out else None} dt={dt:.2f}s")


def run_nitrokey_checkonly(kh_hex: str, app_hex: str):
    ch = hashlib.sha256(b"check-only-test").digest()
    app = bytes.fromhex(app_hex)
    kh = bytes.fromhex(kh_hex)
    kh_hash = hashlib.sha256(kh).hexdigest()[:32]
    apdu_check_only = (
        b"\x00\x02\x07\x00\x00"
        + struct.pack(">H", 65 + len(kh))
        + ch
        + app
        + bytes([len(kh)])
        + kh
        + b"\x00\x00"
    )
    rc, out, err, dt = qrexec(f"u2f.Authenticate+{kh_hash}", apdu_check_only)
    print(f"CHECK_ONLY_U2F (#11302) -> rc={rc} sw={out.hex()} (expected 6a80 for unknown key, 6985 means bug!) dt={dt:.2f}s")


def run_two_cred_allow_list(missing_cred_hex: str, present_cred_hex: str):
    dev = next(CtapHidDevice.list_devices())
    conn = dev._connection
    cid = dev._channel_id
    payload = bytes([0x02]) + cbor.encode(
        {
            1: "webauthn.test",
            2: hashlib.sha256(b"two-cred-allow").digest(),
            3: [
                {"type": "public-key", "id": bytes.fromhex(missing_cred_hex)},
                {"type": "public-key", "id": bytes.fromhex(present_cred_hex)},
            ],
        }
    )
    bcnt = len(payload)
    first, rest = payload[:57], payload[57:]
    conn.write_packet((struct.pack(">IBH", cid, 0x80 | 0x10, bcnt) + first).ljust(64, b"\x00"))
    seq = 0
    while rest:
        chunk, rest = rest[:59], rest[59:]
        conn.write_packet((struct.pack(">IB", cid, seq) + chunk).ljust(64, b"\x00"))
        seq += 1
    r0 = conn.read_packet()
    _rcid, rcmd, rbcnt = struct.unpack(">IBH", r0[:7])
    buf = bytearray(r0[7 : 7 + min(57, rbcnt)])
    while len(buf) < rbcnt:
        rn = conn.read_packet()
        rem = rbcnt - len(buf)
        buf.extend(rn[5 : 5 + min(59, rem)])
    print(f"TWO_CRED_ALLOW_LIST -> rcmd={hex(rcmd)} status={hex(buf[0])} len={len(buf)} (0x2e=NO_CREDENTIALS means proxy stopped at cred 1!)")
    dev.close()


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "malformed":
        run_malformed(sys.argv[2])
    elif mode == "oversized":
        run_oversized(int(sys.argv[2]))
    elif mode == "two_tokens_timing":
        run_two_tokens_timing()
    elif mode == "nitrokey_checkonly":
        run_nitrokey_checkonly(sys.argv[2], sys.argv[3])
    elif mode == "two_cred_allow_list":
        run_two_cred_allow_list(sys.argv[2], sys.argv[3])
