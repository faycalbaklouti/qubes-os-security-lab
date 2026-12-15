#!/usr/bin/python3
import hashlib
import json
import os
import subprocess
import sys

from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from fido2 import cbor
import hmac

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


def client_pin_call(cbor_map: dict, service: str = "ctap.ClientPin"):
    rc, out, err = qrexec(service, bytes([0x06]) + cbor.encode(cbor_map))
    if rc != 0 or not out:
        return rc, None, None, err.decode(errors="replace").strip()
    status = out[0]
    body = cbor.decode(out[1:]) if len(out) > 1 else {}
    return rc, status, body, err.decode(errors="replace").strip()


def derive_proto_keys(proto: int, peer_cose: dict):
    priv = ec.generate_private_key(ec.SECP256R1())
    nums = priv.public_key().public_numbers()
    my_cose = {
        1: 2,
        3: -25,
        -1: 1,
        -2: nums.x.to_bytes(32, "big"),
        -3: nums.y.to_bytes(32, "big"),
    }
    px = int.from_bytes(peer_cose[-2], "big")
    py = int.from_bytes(peer_cose[-3], "big")
    peer_pub = ec.EllipticCurvePublicNumbers(px, py, ec.SECP256R1()).public_key()
    z = priv.exchange(ec.ECDH(), peer_pub)
    if proto == 1:
        k = hashlib.sha256(z).digest()
        return my_cose, k, k
    hmac_key = HKDF(
        algorithm=hashes.SHA256(),
        length=32,
        salt=b"\x00" * 32,
        info=b"CTAP2 HMAC key",
    ).derive(z)
    aes_key = HKDF(
        algorithm=hashes.SHA256(),
        length=32,
        salt=b"\x00" * 32,
        info=b"CTAP2 AES key",
    ).derive(z)
    return my_cose, hmac_key, aes_key


def pin_encrypt(proto: int, aes_key: bytes, pt: bytes) -> bytes:
    iv = (b"\x00" * 16) if proto == 1 else os.urandom(16)
    enc = Cipher(algorithms.AES(aes_key), modes.CBC(iv)).encryptor()
    ct = enc.update(pt) + enc.finalize()
    return ct if proto == 1 else (iv + ct)


def pin_decrypt(proto: int, aes_key: bytes, ct: bytes) -> bytes:
    if proto == 1:
        iv, body = b"\x00" * 16, ct
    else:
        iv, body = ct[:16], ct[16:]
    dec = Cipher(algorithms.AES(aes_key), modes.CBC(iv)).decryptor()
    return dec.update(body) + dec.finalize()


def pin_auth(proto: int, hmac_key: bytes, msg: bytes) -> bytes:
    mac = hmac.new(hmac_key, msg, hashlib.sha256).digest()
    return mac[:16] if proto == 1 else mac


def pad_pin(pin: str) -> bytes:
    b = pin.encode("utf-8")
    pad_len = max(64, ((len(b) + 15) // 16) * 16)
    return b.ljust(pad_len, b"\x00")


def get_key_agreement(proto: int, service: str = "ctap.ClientPin"):
    rc, st, body, err = client_pin_call({1: proto, 2: 0x02}, service=service)
    assert rc == 0 and st == 0x00 and 1 in body, f"getKeyAgreement failed: rc={rc} st={st} body={body} err={err}"
    return body[1]


def do_set_pin(proto: int, new_pin: str, service: str = "ctap.ClientPin"):
    peer = get_key_agreement(proto, service=service.split("+")[0] + ("+get-key-agreement" if "+" in service else ""))
    my_cose, hmac_key, aes_key = derive_proto_keys(proto, peer)
    new_pin_enc = pin_encrypt(proto, aes_key, pad_pin(new_pin))
    auth = pin_auth(proto, hmac_key, new_pin_enc)
    return client_pin_call({1: proto, 2: 0x03, 3: my_cose, 4: auth, 5: new_pin_enc}, service=service)


def do_change_pin(proto: int, cur_pin: str, new_pin: str, service: str = "ctap.ClientPin"):
    peer = get_key_agreement(proto, service=service.split("+")[0] + ("+get-key-agreement" if "+" in service else ""))
    my_cose, hmac_key, aes_key = derive_proto_keys(proto, peer)
    new_pin_enc = pin_encrypt(proto, aes_key, pad_pin(new_pin))
    pin_hash_enc = pin_encrypt(proto, aes_key, hashlib.sha256(cur_pin.encode()).digest()[:16])
    auth = pin_auth(proto, hmac_key, new_pin_enc + pin_hash_enc)
    return client_pin_call(
        {1: proto, 2: 0x04, 3: my_cose, 4: auth, 5: new_pin_enc, 6: pin_hash_enc},
        service=service,
    )


def do_get_pin_token(proto: int, pin: str, sub_cmd: int = 0x05, perms: int = None, rpid: str = None, service: str = "ctap.ClientPin"):
    peer = get_key_agreement(proto, service=service.split("+")[0] + ("+get-key-agreement" if "+" in service else ""))
    my_cose, _hmac_key, aes_key = derive_proto_keys(proto, peer)
    pin_hash_enc = pin_encrypt(proto, aes_key, hashlib.sha256(pin.encode()).digest()[:16])
    req = {1: proto, 2: sub_cmd, 3: my_cose, 6: pin_hash_enc}
    if perms is not None:
        req[9] = perms
    if rpid is not None:
        req[10] = rpid
    rc, st, body, err = client_pin_call(req, service=service)
    tok = None
    if rc == 0 and st == 0x00 and isinstance(body, dict) and 2 in body:
        tok = pin_decrypt(proto, aes_key, body[2])
    return rc, st, body, tok, err


def main():
    mode = sys.argv[1]
    if mode == "set_pin":
        proto = int(sys.argv[2])
        pin = sys.argv[3]
        svc = sys.argv[4] if len(sys.argv) > 4 else "ctap.ClientPin"
        rc, st, body, err = do_set_pin(proto, pin, service=svc)
        print(f"SET_PIN proto={proto} svc={svc} -> rc={rc} status={hex(st) if st is not None else None} body={body} err={err!r}")
    elif mode == "change_pin":
        proto = int(sys.argv[2])
        cur_pin, new_pin = sys.argv[3], sys.argv[4]
        svc = sys.argv[5] if len(sys.argv) > 5 else "ctap.ClientPin"
        rc, st, body, err = do_change_pin(proto, cur_pin, new_pin, service=svc)
        print(f"CHANGE_PIN proto={proto} svc={svc} -> rc={rc} status={hex(st) if st is not None else None} body={body} err={err!r}")
    elif mode == "get_retries":
        svc = sys.argv[2] if len(sys.argv) > 2 else "ctap.ClientPin"
        rc, st, body, err = client_pin_call({1: 2, 2: 0x01}, service=svc)
        print(f"GET_RETRIES svc={svc} -> rc={rc} status={hex(st) if st is not None else None} body={body} err={err!r}")
    elif mode == "wrong_pins":
        count = int(sys.argv[2])
        svc = sys.argv[3] if len(sys.argv) > 3 else "ctap.ClientPin"
        for i in range(count):
            rc, st, body, _tok, err = do_get_pin_token(2, f"wrong{i:04d}", sub_cmd=0x05, service=svc)
            r_rc, r_st, r_body, _ = client_pin_call({1: 2, 2: 0x01}, service=svc.split("+")[0] + ("+get-pin-retries" if "+" in svc else ""))
            print(f"WRONG_PIN #{i+1} -> rc={rc} status={hex(st) if st is not None else None} retries_now={r_body}")
    elif mode == "get_token":
        proto = int(sys.argv[2])
        pin = sys.argv[3]
        sub_cmd = int(sys.argv[4], 0)
        perms = int(sys.argv[5], 0) if len(sys.argv) > 5 and sys.argv[5] != "-" else None
        rpid = sys.argv[6] if len(sys.argv) > 6 and sys.argv[6] != "-" else None
        svc = sys.argv[7] if len(sys.argv) > 7 else "ctap.ClientPin"
        rc, st, body, tok, err = do_get_pin_token(proto, pin, sub_cmd=sub_cmd, perms=perms, rpid=rpid, service=svc)
        print(f"GET_TOKEN proto={proto} sub_cmd={hex(sub_cmd)} perms={perms} rpid={rpid} svc={svc} -> rc={rc} status={hex(st) if st is not None else None} tok_len={len(tok) if tok else None} err={err!r}")
    elif mode == "victim_register_no_pin":
        ch = hashlib.sha256(b"victim-no-pin").digest()
        pl = bytes([0x01]) + cbor.encode(
            {
                1: ch,
                2: {"id": "victim.test", "name": "Victim"},
                3: {"id": b"v", "name": "v"},
                4: [{"type": "public-key", "alg": -7}],
            }
        )
        rc, out, err = qrexec("u2f.Register", pl)
        print(f"VICTIM_REGISTER_NO_PIN -> rc={rc} status={hex(out[0]) if out else None} (0x36=PIN_REQUIRED)")
    elif mode == "get_info":
        rc, out, err = qrexec("ctap.GetInfo", b"\x04")
        dec = cbor.decode(out[1:]) if out and out[0] == 0 else None
        print(f"GET_INFO -> rc={rc} status={hex(out[0]) if out else None} options={dec.get(4) if isinstance(dec, dict) else None}")


if __name__ == "__main__":
    main()
