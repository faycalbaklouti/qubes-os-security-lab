#!/usr/bin/python3
import hashlib
import json
import os
import select
import struct
import subprocess
import sys

from fido2 import cbor
from fido2.ctap1 import Ctap1, RegistrationData, SignatureData
from fido2.ctap2 import AssertionResponse, AttestationResponse
from fido2.hid import CTAPHID, CtapHidDevice

USB_VM = "e2e-exp-u44-usb"


def qrexec(target: str, service: str, payload: bytes):
    p = subprocess.run(
        ["/usr/bin/qrexec-client-vm", target, service],
        input=payload,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=20,
    )
    return p.returncode, p.stdout, p.stderr


def read_packet_timeout(conn, timeout: float = 5.0):
    fd = conn.handle
    rlist, _, _ = select.select([fd], [], [], timeout)
    if not rlist:
        return None
    return conn.read_packet()


def raw_ctaphid_cbor(dev: CtapHidDevice, payload: bytes, try_strict: bool = False):
    strict_err = None
    if try_strict:
        try:
            r = dev.call(CTAPHID.CBOR, payload)
            return ("STRICT_OK", r, None)
        except Exception as exc:
            strict_err = repr(exc)

    conn = dev._connection
    cid = dev._channel_id
    bcnt = len(payload)
    first = payload[:57]
    rest = payload[57:]
    pkt = struct.pack(">IBH", cid, 0x80 | 0x10, bcnt) + first
    conn.write_packet(pkt.ljust(64, b"\x00"))
    seq = 0
    while rest:
        chunk, rest = rest[:59], rest[59:]
        conn.write_packet((struct.pack(">IB", cid, seq) + chunk).ljust(64, b"\x00"))
        seq += 1
    r0 = read_packet_timeout(conn, 5.0)
    if r0 is None:
        return ("NO_REPLY_TIMEOUT", b"", strict_err)
    _rcid, rcmd, rbcnt = struct.unpack(">IBH", r0[:7])
    buf = bytearray(r0[7 : 7 + min(57, rbcnt)])
    while len(buf) < rbcnt:
        rn = read_packet_timeout(conn, 5.0)
        if rn is None:
            return ("TRUNCATED_TIMEOUT", bytes(buf), strict_err)
        rem = rbcnt - len(buf)
        buf.extend(rn[5 : 5 + min(59, rem)])
    return ("RAW_CMD_" + hex(rcmd), bytes(buf), strict_err)


def run_test1_allowed_a():
    dev = next(CtapHidDevice.list_devices())
    print(
        "[1a-HID] Device:",
        dev.descriptor.path,
        dev.descriptor.product_name,
        "caps=",
        hex(dev.capabilities),
    )
    c1 = Ctap1(dev)
    print("[1a-HID] U2F version:", c1.get_version())
    ch1 = hashlib.sha256(b"reg-chal-a").digest()
    app1 = hashlib.sha256(b"https://example.test").digest()
    try:
        reg = c1.register(ch1, app1)
        print("[1a-HID] Ctap1.register (default p1=0x00) SUCCEEDED kh_len=", len(reg.key_handle))
    except Exception as exc:
        print("[1a-HID] Ctap1.register (default p1=0x00) FAILED:", repr(exc))
        raw_reg = c1.send_apdu(ins=Ctap1.INS.REGISTER, p1=0x03, data=ch1 + app1)
        reg = RegistrationData(raw_reg)
        print("[1a-HID] Ctap1.register (p1=0x03) SUCCEEDED kh_len=", len(reg.key_handle))

    reg.verify(app1, ch1)
    kh_hash = hashlib.sha256(reg.key_handle).hexdigest()[:32]
    print("[1a-HID] RegistrationData.verify() OK kh_hash=", kh_hash)

    ch2 = hashlib.sha256(b"auth-chal-a").digest()
    sig = c1.authenticate(ch2, app1, reg.key_handle)
    sig.verify(app1, ch2, reg.public_key)
    print("[1a-HID] Ctap1.authenticate + SignatureData.verify() OK counter=", sig.counter)

    gi_mode, gi_bytes, gi_strict = raw_ctaphid_cbor(dev, b"\x04", try_strict=True)
    gi_dec = cbor.decode(gi_bytes[1:]) if gi_bytes and gi_bytes[0] == 0 else None
    print(
        "[1b-HID] CTAP2 GetInfo via HID:",
        gi_mode,
        "strict_err=",
        gi_strict,
        "cbor_status=",
        hex(gi_bytes[0]) if gi_bytes else None,
        "versions=",
        gi_dec.get(1) if isinstance(gi_dec, dict) else None,
        "pin_protocols=",
        gi_dec.get(6) if isinstance(gi_dec, dict) else None,
    )

    cdh_mc = hashlib.sha256(b"ctap2-mc-a").digest()
    mc_no_name = bytes([0x01]) + cbor.encode(
        {
            1: cdh_mc,
            2: {"id": "webauthn.test"},
            3: {"id": b"user-a", "name": "alice"},
            4: [{"type": "public-key", "alg": -7}],
        }
    )
    nn_mode, nn_bytes, _ = raw_ctaphid_cbor(dev, mc_no_name)
    print("[1b-HID] MakeCredential WITHOUT rp.name (#11162):", nn_mode, "resp_hex=", nn_bytes.hex())

    mc_with_name = bytes([0x01]) + cbor.encode(
        {
            1: cdh_mc,
            2: {"id": "webauthn.test", "name": "WebAuthn Test"},
            3: {"id": b"user-a", "name": "alice"},
            4: [{"type": "public-key", "alg": -7}],
        }
    )
    mc_mode, mc_bytes, _ = raw_ctaphid_cbor(dev, mc_with_name)
    print("[1b-HID] MakeCredential WITH rp.name:", mc_mode, "status=", hex(mc_bytes[0]), "len=", len(mc_bytes))
    att = AttestationResponse.from_dict(cbor.decode(mc_bytes[1:]))
    cred_a_id = att.auth_data.credential_data.credential_id
    cred_a_hash = hashlib.sha256(cred_a_id).hexdigest()[:32]
    print("[1b-HID] CTAP2 MakeCredential OK cred_a_hash=", cred_a_hash)

    cdh_ga = hashlib.sha256(b"ctap2-ga-a").digest()
    ga_req = bytes([0x02]) + cbor.encode(
        {
            1: "webauthn.test",
            2: cdh_ga,
            3: [{"type": "public-key", "id": cred_a_id}],
        }
    )
    ga_mode, ga_bytes, _ = raw_ctaphid_cbor(dev, ga_req)
    print("[1b-HID] CTAP2 GetAssertion:", ga_mode, "status=", hex(ga_bytes[0]), "len=", len(ga_bytes))
    asrt = AssertionResponse.from_dict(cbor.decode(ga_bytes[1:]))
    print("[1b-HID] CTAP2 GetAssertion OK sign_count=", asrt.auth_data.counter)

    state = {
        "u2f_kh_a": reg.key_handle.hex(),
        "u2f_kh_a_hash": kh_hash,
        "u2f_app": app1.hex(),
        "ctap2_cred_a": cred_a_id.hex(),
        "ctap2_cred_a_hash": cred_a_hash,
    }
    print("STATE_A=" + json.dumps(state))
    dev.close()


def run_test1_register_b():
    dev = next(CtapHidDevice.list_devices())
    c1 = Ctap1(dev)
    ch1 = hashlib.sha256(b"reg-chal-b").digest()
    app1 = hashlib.sha256(b"https://example.test").digest()
    raw_reg = c1.send_apdu(ins=Ctap1.INS.REGISTER, p1=0x03, data=ch1 + app1)
    reg = RegistrationData(raw_reg)
    reg.verify(app1, ch1)
    kh_b_hash = hashlib.sha256(reg.key_handle).hexdigest()[:32]

    cdh_mc = hashlib.sha256(b"ctap2-mc-b").digest()
    mc_b = bytes([0x01]) + cbor.encode(
        {
            1: cdh_mc,
            2: {"id": "webauthn.test", "name": "WebAuthn Test"},
            3: {"id": b"user-b", "name": "bob"},
            4: [{"type": "public-key", "alg": -7}],
        }
    )
    _, mc_bytes, _ = raw_ctaphid_cbor(dev, mc_b)
    att = AttestationResponse.from_dict(cbor.decode(mc_bytes[1:]))
    cred_b_id = att.auth_data.credential_data.credential_id
    cred_b_hash = hashlib.sha256(cred_b_id).hexdigest()[:32]

    ch_b = hashlib.sha256(b"auth-b").digest()
    sig = c1.authenticate(ch_b, app1, reg.key_handle)
    sig.verify(app1, ch_b, reg.public_key)
    ga_b = bytes([0x02]) + cbor.encode(
        {
            1: "webauthn.test",
            2: hashlib.sha256(b"ctap2-ga-b").digest(),
            3: [{"type": "public-key", "id": cred_b_id}],
        }
    )
    _, ga_bytes, _ = raw_ctaphid_cbor(dev, ga_b)
    assert ga_bytes[0] == 0x00, f"B own CTAP2 auth failed: {ga_bytes.hex()}"
    print("[B] Own U2F + CTAP2 register & auth OK kh_b_hash=", kh_b_hash, "cred_b_hash=", cred_b_hash)
    print(
        "STATE_B="
        + json.dumps(
            {
                "u2f_kh_b": reg.key_handle.hex(),
                "u2f_kh_b_hash": kh_b_hash,
                "ctap2_cred_b": cred_b_id.hex(),
                "ctap2_cred_b_hash": cred_b_hash,
            }
        )
    )
    dev.close()


def run_test2_denied(st_a: dict):
    dev = next(CtapHidDevice.list_devices())
    c1 = Ctap1(dev)
    print("[DENY-HID] U2F version (local in proxy):", c1.get_version())
    ch = hashlib.sha256(b"deny-chal").digest()
    app = bytes.fromhex(st_a["u2f_app"])
    for label, fn in [
        ("HID U2F Register", lambda: c1.send_apdu(ins=0x01, p1=0x03, data=ch + app)),
        ("HID U2F Auth(KH_A)", lambda: c1.authenticate(ch, app, bytes.fromhex(st_a["u2f_kh_a"]))),
    ]:
        try:
            res = fn()
            print(f"[DENY] UNEXPECTED SUCCESS {label}: {res!r}")
        except Exception as exc:
            print(f"[DENY] {label} -> {exc!r}")

    gi_mode, gi_bytes, _ = raw_ctaphid_cbor(dev, b"\x04")
    print(f"[DENY-HID] CTAP2 GetInfo -> {gi_mode} bytes={gi_bytes.hex()}")

    for svc, pl in [
        ("ctap.GetInfo", b"\x04"),
        ("ctap.ClientPin", bytes([0x06]) + cbor.encode({1: 2, 2: 1})),
        (
            "u2f.Register",
            bytes([0x01])
            + cbor.encode(
                {
                    1: ch,
                    2: {"id": "webauthn.test", "name": "x"},
                    3: {"id": b"d", "name": "d"},
                    4: [{"type": "public-key", "alg": -7}],
                }
            ),
        ),
        (
            f"u2f.Authenticate+{st_a['ctap2_cred_a_hash']}",
            bytes([0x02])
            + cbor.encode(
                {
                    1: "webauthn.test",
                    2: ch,
                    3: [{"type": "public-key", "id": bytes.fromhex(st_a["ctap2_cred_a"])}],
                }
            ),
        ),
    ]:
        rc, out, err = qrexec(USB_VM, svc, pl)
        print(
            f"[DENY-QREXEC] {svc} -> rc={rc} stdout={out.hex()} stderr={err.decode(errors='replace').strip()!r}"
        )
    dev.close()


def run_test3_scoping(st_a: dict, st_b: dict):
    ch = hashlib.sha256(b"attack-chal").digest()
    app = bytes.fromhex(st_a["u2f_app"])
    kh_b = bytes.fromhex(st_b["u2f_kh_b"])
    cred_a = bytes.fromhex(st_a["ctap2_cred_a"])
    cred_b = bytes.fromhex(st_b["ctap2_cred_b"])
    hash_a = st_a["ctap2_cred_a_hash"]
    hash_b = st_b["ctap2_cred_b_hash"]

    u2f_apdu_b = (
        b"\x00\x02\x03\x00\x00"
        + struct.pack(">H", 65 + len(kh_b))
        + ch
        + app
        + bytes([len(kh_b)])
        + kh_b
        + b"\x00\x00"
    )
    rc, out, err = qrexec(USB_VM, f"u2f.Authenticate+{st_b['u2f_kh_b_hash']}", u2f_apdu_b)
    print(f"[3a-U2F] A calls u2f.Authenticate+KH_B -> rc={rc} stdout={out.hex()} stderr={err.decode(errors='replace').strip()!r}")

    ga_only_b = bytes([0x02]) + cbor.encode(
        {1: "webauthn.test", 2: ch, 3: [{"type": "public-key", "id": cred_b}]}
    )
    rc, out, err = qrexec(USB_VM, f"u2f.Authenticate+{hash_b}", ga_only_b)
    print(f"[3a-CTAP2] A calls u2f.Authenticate+CRED_B -> rc={rc} stdout={out.hex()} stderr={err.decode(errors='replace').strip()!r}")

    rc, out, _ = qrexec(USB_VM, f"u2f.Authenticate+{hash_a}", ga_only_b)
    print(f"[3b-SMUGGLE-ONLY-B] A calls u2f.Authenticate+CRED_A with allow_list=[CRED_B] -> rc={rc} stdout={out.hex()}")

    ga_b_then_a = bytes([0x02]) + cbor.encode(
        {
            1: "webauthn.test",
            2: ch,
            3: [{"type": "public-key", "id": cred_b}, {"type": "public-key", "id": cred_a}],
        }
    )
    rc, out, _ = qrexec(USB_VM, f"u2f.Authenticate+{hash_a}", ga_b_then_a)
    got_cred_hash = None
    if rc == 0 and out and out[0] == 0:
        d = cbor.decode(out[1:])
        got_cred_hash = hashlib.sha256(d[1]["id"]).hexdigest()[:32]
    print(
        f"[3b-SMUGGLE-B-THEN-A] A calls u2f.Authenticate+CRED_A with allow_list=[CRED_B,CRED_A] -> rc={rc} status={hex(out[0]) if out else None} returned_cred_hash={got_cred_hash} (expected CRED_A={hash_a}, NOT CRED_B={hash_b})"
    )

    rc, out, _ = qrexec(USB_VM, f"u2f.Authenticate+{st_a['u2f_kh_a_hash']}", u2f_apdu_b)
    print(f"[3b-SMUGGLE-U2F] A calls u2f.Authenticate+KH_A with U2F APDU for KH_B -> rc={rc} stdout={out.hex()}")

    ga_no_allow = bytes([0x02]) + cbor.encode({1: "webauthn.test", 2: ch})
    for label, svc, pl in [
        ("GetAssertion via u2f.Register", "u2f.Register", ga_only_b),
        ("GetAssertion via ctap.GetInfo", "ctap.GetInfo", ga_only_b),
        ("GetAssertion via ctap.ClientPin", "ctap.ClientPin", ga_only_b),
        (
            "MakeCredential via ctap.GetInfo",
            "ctap.GetInfo",
            bytes([0x01])
            + cbor.encode(
                {
                    1: ch,
                    2: {"id": "x", "name": "x"},
                    3: {"id": b"a", "name": "a"},
                    4: [{"type": "public-key", "alg": -7}],
                }
            ),
        ),
        ("ClientPIN via ctap.GetInfo", "ctap.GetInfo", bytes([0x06]) + cbor.encode({1: 2, 2: 1})),
        ("Discoverable GetAssertion (allow_list=None) via +CRED_A", f"u2f.Authenticate+{hash_a}", ga_no_allow),
        ("GetAssertion with NO qrexec arg", "u2f.Authenticate", ga_only_b),
    ]:
        rc, out, _ = qrexec(USB_VM, svc, pl)
        print(f"[3c-CONFUSION] {label} -> rc={rc} stdout={out.hex()}")

    mc_ex = bytes([0x01]) + cbor.encode(
        {
            1: ch,
            2: {"id": "webauthn.test", "name": "WebAuthn Test"},
            3: {"id": b"probe", "name": "probe"},
            4: [{"type": "public-key", "alg": -7}],
            5: [{"type": "public-key", "id": cred_b}],
        }
    )
    rc, out, _ = qrexec(USB_VM, "u2f.Register", mc_ex)
    print(f"[3d-EXCLUDE-PROBE] A calls u2f.Register with exclude_list=[CRED_B] -> rc={rc} stdout={out.hex()} (0x19 = CREDENTIAL_EXCLUDED)")


def run_modify_info_check():
    dev = next(CtapHidDevice.list_devices())
    gi_mode, gi_bytes, _ = raw_ctaphid_cbor(dev, b"\x04")
    dec = cbor.decode(gi_bytes[1:]) if gi_bytes and gi_bytes[0] == 0 else None
    print(
        "[MODINFO-CHECK] GetInfo with ctap.ClientPin DENIED:",
        gi_mode,
        "status=",
        hex(gi_bytes[0]) if gi_bytes else None,
        "has_key_0x06_pin_protocols=",
        (0x06 in dec) if isinstance(dec, dict) else None,
        "key_0x06=",
        dec.get(6) if isinstance(dec, dict) else None,
    )
    dev.close()


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "test1_allowed_a":
        run_test1_allowed_a()
    elif mode == "test1_register_b":
        run_test1_register_b()
    elif mode == "test2_denied":
        run_test2_denied(json.loads(sys.argv[2]))
    elif mode == "test3_scoping":
        run_test3_scoping(json.loads(sys.argv[2]), json.loads(sys.argv[3]))
    elif mode == "modify_info_check":
        run_modify_info_check()
