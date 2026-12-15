#!/usr/bin/python3
import argparse
import ctypes
import datetime
import errno
import hashlib
import hmac
import json
import os
import select
import signal
import struct
import sys
import time
from typing import Any, Dict, List, Mapping, Optional

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from cryptography.x509.oid import NameOID
from fido2 import cbor

HID_MAX_DESCRIPTOR_SIZE = 4096
UHID_DATA_MAX = 4096
BUS_USB = 0x03

UHID_DESTROY = 1
UHID_START = 2
UHID_STOP = 3
UHID_OPEN = 4
UHID_CLOSE = 5
UHID_OUTPUT = 6
UHID_GET_REPORT = 9
UHID_GET_REPORT_REPLY = 10
UHID_CREATE2 = 11
UHID_INPUT2 = 12
UHID_SET_REPORT = 13
UHID_SET_REPORT_REPLY = 14

FIDO_HID_USAGE_PAGE_F1D0_RDESC = bytes.fromhex(
    "06D0F10901A1010920150026FF007508954081020921150026FF00750895409102C0"
)


class uhid_create2_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("name", ctypes.c_char * 128),
        ("phys", ctypes.c_char * 64),
        ("uniq", ctypes.c_char * 64),
        ("rd_size", ctypes.c_uint16),
        ("bus", ctypes.c_uint16),
        ("vendor", ctypes.c_uint32),
        ("product", ctypes.c_uint32),
        ("version", ctypes.c_uint32),
        ("country", ctypes.c_uint32),
        ("rd_data", ctypes.c_uint8 * HID_MAX_DESCRIPTOR_SIZE),
    ]


class uhid_start_req(ctypes.Structure):
    _fields_ = [("dev_flags", ctypes.c_uint64)]


class uhid_input2_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("size", ctypes.c_uint16),
        ("data", ctypes.c_uint8 * UHID_DATA_MAX),
    ]


class uhid_output_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("data", ctypes.c_uint8 * UHID_DATA_MAX),
        ("size", ctypes.c_uint16),
        ("rtype", ctypes.c_uint8),
    ]


class uhid_get_report_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [("id", ctypes.c_uint32), ("rnum", ctypes.c_uint8), ("rtype", ctypes.c_uint8)]


class uhid_get_report_reply_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("id", ctypes.c_uint32),
        ("err", ctypes.c_uint16),
        ("size", ctypes.c_uint16),
        ("data", ctypes.c_uint8 * UHID_DATA_MAX),
    ]


class uhid_set_report_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [
        ("id", ctypes.c_uint32),
        ("rnum", ctypes.c_uint8),
        ("rtype", ctypes.c_uint8),
        ("size", ctypes.c_uint16),
        ("data", ctypes.c_uint8 * UHID_DATA_MAX),
    ]


class uhid_set_report_reply_req(ctypes.Structure):
    _pack_ = 1
    _fields_ = [("id", ctypes.c_uint32), ("err", ctypes.c_uint16)]


class _uhid_union(ctypes.Union):
    _pack_ = 1
    _fields_ = [
        ("output", uhid_output_req),
        ("get_report", uhid_get_report_req),
        ("get_report_reply", uhid_get_report_reply_req),
        ("create2", uhid_create2_req),
        ("input2", uhid_input2_req),
        ("set_report", uhid_set_report_req),
        ("set_report_reply", uhid_set_report_reply_req),
        ("start", uhid_start_req),
    ]


class uhid_event(ctypes.Structure):
    _pack_ = 1
    _anonymous_ = ("u",)
    _fields_ = [("type", ctypes.c_uint32), ("u", _uhid_union)]


CID_BROADCAST = 0xFFFFFFFF
CTAPHID_PING = 0x01
CTAPHID_MSG = 0x03
CTAPHID_INIT = 0x06
CTAPHID_WINK = 0x08
CTAPHID_CBOR = 0x10
CTAPHID_CANCEL = 0x11
CTAPHID_ERROR = 0x3F
CTAPHID_KEEPALIVE = 0x3B

ERR_INVALID_CMD = 0x01
ERR_INVALID_PAR = 0x02
ERR_INVALID_LEN = 0x03
ERR_INVALID_SEQ = 0x04
ERR_CHANNEL_BUSY = 0x06
ERR_INVALID_CHANNEL = 0x0B
ERR_OTHER = 0x7F

CTAP2_OK = 0x00
CTAP1_ERR_INVALID_COMMAND = 0x01
CTAP1_ERR_INVALID_PARAMETER = 0x02
CTAP2_ERR_CBOR_UNEXPECTED_TYPE = 0x11
CTAP2_ERR_INVALID_CBOR = 0x12
CTAP2_ERR_MISSING_PARAMETER = 0x14
CTAP2_ERR_CREDENTIAL_EXCLUDED = 0x19
CTAP2_ERR_UNSUPPORTED_ALGORITHM = 0x26
CTAP2_ERR_OPERATION_DENIED = 0x27
CTAP2_ERR_NO_CREDENTIALS = 0x2E
CTAP2_ERR_NOT_ALLOWED = 0x30
CTAP2_ERR_PIN_INVALID = 0x31
CTAP2_ERR_PIN_BLOCKED = 0x32
CTAP2_ERR_PIN_AUTH_INVALID = 0x33
CTAP2_ERR_PIN_AUTH_BLOCKED = 0x34
CTAP2_ERR_PIN_NOT_SET = 0x35
CTAP2_ERR_PIN_REQUIRED = 0x36
CTAP2_ERR_PIN_POLICY_VIOLATION = 0x37

U2F_INS_REGISTER = 0x01
U2F_INS_AUTHENTICATE = 0x02
U2F_INS_VERSION = 0x03
U2F_P1_CHECK_ONLY = 0x07
U2F_P1_ENFORCE_UP = 0x03

CTAP2_CMD_MAKE_CREDENTIAL = 0x01
CTAP2_CMD_GET_ASSERTION = 0x02
CTAP2_CMD_GET_INFO = 0x04
CTAP2_CMD_CLIENT_PIN = 0x06

PIN_SUBCMD_GET_RETRIES = 0x01
PIN_SUBCMD_GET_KEY_AGREEMENT = 0x02
PIN_SUBCMD_SET_PIN = 0x03
PIN_SUBCMD_CHANGE_PIN = 0x04
PIN_SUBCMD_GET_PIN_TOKEN = 0x05
PIN_SUBCMD_GET_PIN_UV_TOKEN_PERMS = 0x09

PIN_PERM_MC = 0x01
PIN_PERM_GA = 0x02
AUTH_FLAG_UP = 0x01
AUTH_FLAG_UV = 0x04
AUTH_FLAG_AT = 0x40
CTAPHID_CAP_WINK_AND_CBOR = 0x05


def make_self_signed_cert(priv_key: ec.EllipticCurvePrivateKey, cn: str) -> bytes:
    subject = issuer = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, cn)])
    now = datetime.datetime.now(datetime.timezone.utc)
    cert = (
        x509.CertificateBuilder()
        .subject_name(subject)
        .issuer_name(issuer)
        .public_key(priv_key.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(now - datetime.timedelta(days=1))
        .not_valid_after(now + datetime.timedelta(days=3650))
        .sign(priv_key, hashes.SHA256())
    )
    return cert.public_bytes(serialization.Encoding.DER)


def pubkey_xy(pub: ec.EllipticCurvePublicKey):
    nums = pub.public_numbers()
    return nums.x.to_bytes(32, "big"), nums.y.to_bytes(32, "big")


def cose_ec2_pubkey(pub: ec.EllipticCurvePublicKey, alg: int = -7) -> Dict[int, Any]:
    x, y = pubkey_xy(pub)
    return {1: 2, 3: alg, -1: 1, -2: x, -3: y}


class SoftwareFidoToken:
    def __init__(self, args: argparse.Namespace):
        self.args = args
        self.name = args.name
        self.serial = args.serial
        self.aaguid = bytes.fromhex(args.aaguid)
        assert len(self.aaguid) == 16

        self.att_key = ec.generate_private_key(ec.SECP256R1())
        self.att_cert_der = make_self_signed_cert(self.att_key, self.name)

        self.u2f_creds: Dict[bytes, Dict[str, Any]] = {}
        self.ctap2_creds: Dict[bytes, Dict[str, Any]] = {}

        self.pin_hash: Optional[bytes] = None
        self.pin_retries = 8
        self.boot_retries = 3
        self.ecdh_key = ec.generate_private_key(ec.SECP256R1())
        self.active_pin_token: Optional[Dict[str, Any]] = None

        if args.initial_pin:
            pin_b = args.initial_pin.encode("utf-8")
            self.pin_hash = hashlib.sha256(pin_b).digest()[:16]

        self.next_cid = 0x01020300
        self.channels: Dict[int, Dict[str, Any]] = {}
        self.ops_count = 0
        self.fd = -1
        self.running = True

        self._write_state()

    def _log(self, event: str, **fields: Any) -> None:
        self.ops_count += 1
        rec = {
            "ts": round(time.time(), 3),
            "token": self.name,
            "event": event,
            "pin_set": self.pin_hash is not None,
            "pin_retries": self.pin_retries,
            "boot_retries": self.boot_retries,
            **fields,
        }
        line = json.dumps(rec, default=str)
        if self.args.log:
            with open(self.args.log, "a", encoding="utf-8") as fh:
                fh.write(line + "\n")
                fh.flush()
        if self.args.verbose:
            sys.stderr.write(line + "\n")
            sys.stderr.flush()
        self._write_state()

    def _write_state(self) -> None:
        if not self.args.state:
            return
        st = {
            "token": self.name,
            "serial": self.serial,
            "aaguid": self.aaguid.hex(),
            "pin_set": self.pin_hash is not None,
            "pin_retries": self.pin_retries,
            "boot_retries": self.boot_retries,
            "pin_blocked": self.pin_retries <= 0,
            "pin_auth_blocked": self.boot_retries <= 0,
            "u2f_cred_count": len(self.u2f_creds),
            "ctap2_cred_count": len(self.ctap2_creds),
            "ops_count": self.ops_count,
        }
        tmp = self.args.state + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump(st, fh, indent=2)
        os.replace(tmp, self.args.state)

    def power_cycle(self) -> None:
        self.boot_retries = 3
        self.ecdh_key = ec.generate_private_key(ec.SECP256R1())
        self.active_pin_token = None
        self._log("power_cycle")

    def _derive_shared(self, proto: int, peer_cose: Mapping[int, Any]):
        x = int.from_bytes(peer_cose[-2], "big")
        y = int.from_bytes(peer_cose[-3], "big")
        peer_pub = ec.EllipticCurvePublicNumbers(x, y, ec.SECP256R1()).public_key()
        z = self.ecdh_key.exchange(ec.ECDH(), peer_pub)
        if proto == 1:
            key = hashlib.sha256(z).digest()
            return key, key
        if proto == 2:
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
            return hmac_key, aes_key
        raise ValueError(f"unsupported pin protocol {proto}")

    def _pin_auth(self, proto: int, key: bytes, msg: bytes) -> bytes:
        mac = hmac.new(key, msg, hashlib.sha256).digest()
        return mac[:16] if proto == 1 else mac

    def _pin_decrypt(self, proto: int, aes_key: bytes, ct: bytes) -> bytes:
        if proto == 1:
            iv = b"\x00" * 16
            body = ct
        else:
            iv = ct[:16]
            body = ct[16:]
        dec = Cipher(algorithms.AES(aes_key), modes.CBC(iv)).decryptor()
        return dec.update(body) + dec.finalize()

    def _pin_encrypt(self, proto: int, aes_key: bytes, pt: bytes) -> bytes:
        iv = (b"\x00" * 16) if proto == 1 else os.urandom(16)
        enc = Cipher(algorithms.AES(aes_key), modes.CBC(iv)).encryptor()
        ct = enc.update(pt) + enc.finalize()
        return ct if proto == 1 else (iv + ct)

    def _verify_pin_uv_param(
        self,
        pin_uv_param: Optional[bytes],
        pin_uv_proto: Optional[int],
        client_data_hash: bytes,
        req_perm: int,
        rp_id: str,
        uv_requested: bool,
    ):
        if pin_uv_param is None:
            if self.pin_hash is not None or uv_requested:
                return CTAP2_ERR_PIN_REQUIRED, False
            return None, False
        if self.active_pin_token is None:
            return CTAP2_ERR_PIN_AUTH_INVALID, False
        tok = self.active_pin_token
        proto = pin_uv_proto if pin_uv_proto is not None else tok["proto"]
        expected = self._pin_auth(proto, tok["token"], client_data_hash)
        if not hmac.compare_digest(expected, pin_uv_param):
            return CTAP2_ERR_PIN_AUTH_INVALID, False
        if not (tok["permissions"] & req_perm):
            return CTAP2_ERR_PIN_AUTH_INVALID, False
        if tok["rpid"] is not None and tok["rpid"] != rp_id:
            return CTAP2_ERR_PIN_AUTH_INVALID, False
        return None, True

    def handle_u2f(self, apdu: bytes) -> bytes:
        if len(apdu) < 4:
            self._log("u2f_bad_len", length=len(apdu))
            return b"\x6a\x80"
        cla, ins, p1, p2 = apdu[:4]
        if len(apdu) == 4:
            data = b""
        elif apdu[4] == 0 and len(apdu) >= 7:
            lc = (apdu[5] << 8) | apdu[6]
            data = apdu[7 : 7 + lc]
        else:
            lc = apdu[4]
            data = apdu[5 : 5 + lc]

        if ins == U2F_INS_VERSION:
            self._log("u2f_version")
            return b"U2F_V2\x90\x00"

        if ins == U2F_INS_REGISTER:
            if len(data) != 64:
                self._log("u2f_register_bad_len", data_len=len(data))
                return b"\x6a\x80"
            if self.args.delay > 0:
                time.sleep(self.args.delay)
            if self.args.touch_reject:
                self._log("u2f_register_touch_reject", p1=p1)
                return b"\x69\x85"
            challenge, app_param = data[:32], data[32:64]
            priv = ec.generate_private_key(ec.SECP256R1())
            x, y = pubkey_xy(priv.public_key())
            pub_uncomp = b"\x04" + x + y
            kh = os.urandom(64)
            self.u2f_creds[kh] = {"app_param": app_param, "priv": priv, "counter": 0}
            tbs = b"\x00" + app_param + challenge + kh + pub_uncomp
            sig = self.att_key.sign(tbs, ec.ECDSA(hashes.SHA256()))
            kh_hash = hashlib.sha256(kh).hexdigest()[:32]
            self._log("u2f_register_ok", p1=p1, kh_hash=kh_hash)
            return b"\x05" + pub_uncomp + bytes([len(kh)]) + kh + self.att_cert_der + sig + b"\x90\x00"

        if ins == U2F_INS_AUTHENTICATE:
            if len(data) < 65:
                self._log("u2f_auth_bad_len", data_len=len(data))
                return b"\x6a\x80"
            challenge, app_param, kh_len = data[:32], data[32:64], data[64]
            kh = data[65 : 65 + kh_len]
            kh_hash = hashlib.sha256(kh).hexdigest()[:32]
            if self.args.nitrokey_p1_order and p1 == U2F_P1_ENFORCE_UP and self.args.touch_reject:
                self._log("u2f_auth_nitrokey_up_before_kh", p1=p1, kh_hash=kh_hash)
                return b"\x69\x85"
            cred = self.u2f_creds.get(kh)
            if cred is None or cred["app_param"] != app_param:
                self._log("u2f_auth_unknown_kh", p1=p1, kh_hash=kh_hash)
                return b"\x6a\x80"
            if p1 == U2F_P1_CHECK_ONLY:
                self._log("u2f_auth_check_only_hit", p1=p1, kh_hash=kh_hash)
                return b"\x69\x85"
            if self.args.delay > 0:
                time.sleep(self.args.delay)
            if self.args.touch_reject:
                self._log("u2f_auth_touch_reject", p1=p1, kh_hash=kh_hash)
                return b"\x69\x85"
            cred["counter"] += 1
            ctr = struct.pack(">I", cred["counter"])
            tbs = app_param + b"\x01" + ctr + challenge
            sig = cred["priv"].sign(tbs, ec.ECDSA(hashes.SHA256()))
            self._log("u2f_auth_ok", p1=p1, kh_hash=kh_hash, counter=cred["counter"])
            return b"\x01" + ctr + sig + b"\x90\x00"

        self._log("u2f_unknown_ins", ins=ins)
        return b"\x6d\x00"

    def handle_cbor(self, payload: bytes) -> bytes:
        if not payload:
            return bytes([CTAP1_ERR_INVALID_COMMAND])
        cmd = payload[0]
        raw_arg = payload[1:]
        req: Dict[int, Any] = {}
        if raw_arg:
            try:
                decoded = cbor.decode(raw_arg)
                if not isinstance(decoded, dict):
                    return bytes([CTAP2_ERR_CBOR_UNEXPECTED_TYPE])
                req = decoded
            except Exception as exc:
                self._log("cbor_decode_err", cmd=cmd, err=str(exc))
                return bytes([CTAP2_ERR_INVALID_CBOR])

        if cmd == CTAP2_CMD_GET_INFO:
            info: Dict[int, Any] = {
                1: ["U2F_V2", "FIDO_2_0", "FIDO_2_1"],
                3: self.aaguid,
                4: {
                    "clientPin": self.pin_hash is not None,
                    "rk": True,
                    "up": True,
                },
                5: 1200,
                7: 8,
                8: 128,
                9: ["usb"],
                10: [{"alg": -7, "type": "public-key"}],
                13: 4,
            }
            if not self.args.no_pin_protocols:
                info[6] = [2, 1]
            self._log("ctap2_get_info")
            return bytes([CTAP2_OK]) + cbor.encode(info)

        if cmd == CTAP2_CMD_CLIENT_PIN:
            return self._handle_client_pin(req)

        if cmd == CTAP2_CMD_MAKE_CREDENTIAL:
            return self._handle_make_credential(req)

        if cmd == CTAP2_CMD_GET_ASSERTION:
            return self._handle_get_assertion(req)

        self._log("ctap2_unknown_cmd", cmd=cmd)
        return bytes([CTAP1_ERR_INVALID_COMMAND])

    def _handle_client_pin(self, req: Dict[int, Any]) -> bytes:
        proto = req.get(1)
        sub_cmd = req.get(2)
        keys_present = sorted(req.keys())
        if proto not in (1, 2):
            self._log("client_pin_bad_proto", proto=proto, sub_cmd=sub_cmd, keys=keys_present)
            return bytes([CTAP1_ERR_INVALID_PARAMETER])

        if sub_cmd == PIN_SUBCMD_GET_RETRIES:
            self._log("client_pin_get_retries", proto=proto, keys=keys_present)
            return bytes([CTAP2_OK]) + cbor.encode({3: self.pin_retries, 4: self.boot_retries <= 0})

        if sub_cmd == PIN_SUBCMD_GET_KEY_AGREEMENT:
            self._log("client_pin_get_key_agreement", proto=proto, keys=keys_present)
            return bytes([CTAP2_OK]) + cbor.encode({1: cose_ec2_pubkey(self.ecdh_key.public_key(), alg=-25)})

        if sub_cmd == PIN_SUBCMD_SET_PIN:
            if self.pin_hash is not None:
                self._log("client_pin_set_already_set", proto=proto)
                return bytes([CTAP2_ERR_NOT_ALLOWED])
            peer = req.get(3)
            auth_param = req.get(4)
            new_pin_enc = req.get(5)
            if not (isinstance(peer, dict) and isinstance(auth_param, bytes) and isinstance(new_pin_enc, bytes)):
                self._log("client_pin_set_missing", proto=proto, keys=keys_present)
                return bytes([CTAP2_ERR_MISSING_PARAMETER])
            hmac_key, aes_key = self._derive_shared(proto, peer)
            if not hmac.compare_digest(self._pin_auth(proto, hmac_key, new_pin_enc), auth_param):
                self._log("client_pin_set_bad_auth", proto=proto)
                return bytes([CTAP2_ERR_PIN_AUTH_INVALID])
            raw_pin = self._pin_decrypt(proto, aes_key, new_pin_enc).rstrip(b"\x00")
            if not (4 <= len(raw_pin) <= 63):
                self._log("client_pin_set_bad_len", length=len(raw_pin))
                return bytes([CTAP2_ERR_PIN_POLICY_VIOLATION])
            self.pin_hash = hashlib.sha256(raw_pin).digest()[:16]
            self.pin_retries = 8
            self.boot_retries = 3
            self._log("client_pin_set_ok", proto=proto, pin_len=len(raw_pin))
            return bytes([CTAP2_OK])

        if sub_cmd == PIN_SUBCMD_CHANGE_PIN:
            if self.pin_hash is None:
                self._log("client_pin_change_not_set", proto=proto)
                return bytes([CTAP2_ERR_PIN_NOT_SET])
            if self.pin_retries <= 0:
                self._log("client_pin_change_blocked", proto=proto)
                return bytes([CTAP2_ERR_PIN_BLOCKED])
            if self.boot_retries <= 0:
                self._log("client_pin_change_auth_blocked", proto=proto)
                return bytes([CTAP2_ERR_PIN_AUTH_BLOCKED])
            peer = req.get(3)
            auth_param = req.get(4)
            new_pin_enc = req.get(5)
            pin_hash_enc = req.get(6)
            if not all(isinstance(x, bytes) for x in (auth_param, new_pin_enc, pin_hash_enc)) or not isinstance(peer, dict):
                return bytes([CTAP2_ERR_MISSING_PARAMETER])
            hmac_key, aes_key = self._derive_shared(proto, peer)
            if not hmac.compare_digest(self._pin_auth(proto, hmac_key, new_pin_enc + pin_hash_enc), auth_param):
                return bytes([CTAP2_ERR_PIN_AUTH_INVALID])
            dec_hash = self._pin_decrypt(proto, aes_key, pin_hash_enc)[:16]
            if not hmac.compare_digest(dec_hash, self.pin_hash):
                return self._fail_pin_attempt("client_pin_change_wrong", proto)
            raw_pin = self._pin_decrypt(proto, aes_key, new_pin_enc).rstrip(b"\x00")
            if not (4 <= len(raw_pin) <= 63):
                return bytes([CTAP2_ERR_PIN_POLICY_VIOLATION])
            self.pin_hash = hashlib.sha256(raw_pin).digest()[:16]
            self.pin_retries = 8
            self.boot_retries = 3
            self.active_pin_token = None
            self._log("client_pin_change_ok", proto=proto, pin_len=len(raw_pin))
            return bytes([CTAP2_OK])

        if sub_cmd in (PIN_SUBCMD_GET_PIN_TOKEN, PIN_SUBCMD_GET_PIN_UV_TOKEN_PERMS):
            if self.pin_hash is None:
                self._log("client_pin_token_not_set", proto=proto, sub_cmd=sub_cmd)
                return bytes([CTAP2_ERR_PIN_NOT_SET])
            if self.pin_retries <= 0:
                self._log("client_pin_token_blocked", proto=proto, sub_cmd=sub_cmd)
                return bytes([CTAP2_ERR_PIN_BLOCKED])
            if self.boot_retries <= 0:
                self._log("client_pin_token_auth_blocked", proto=proto, sub_cmd=sub_cmd)
                return bytes([CTAP2_ERR_PIN_AUTH_BLOCKED])
            peer = req.get(3)
            pin_hash_enc = req.get(6)
            if not (isinstance(peer, dict) and isinstance(pin_hash_enc, bytes)):
                return bytes([CTAP2_ERR_MISSING_PARAMETER])
            if sub_cmd == PIN_SUBCMD_GET_PIN_UV_TOKEN_PERMS:
                perms = req.get(9)
                rpid = req.get(10)
                if not isinstance(perms, int) or perms <= 0:
                    self._log("client_pin_09_missing_perms", proto=proto, keys=keys_present)
                    return bytes([CTAP2_ERR_MISSING_PARAMETER])
            else:
                perms = PIN_PERM_MC | PIN_PERM_GA
                rpid = None
            _, aes_key = self._derive_shared(proto, peer)
            dec_hash = self._pin_decrypt(proto, aes_key, pin_hash_enc)[:16]
            if not hmac.compare_digest(dec_hash, self.pin_hash):
                return self._fail_pin_attempt(f"client_pin_0x{sub_cmd:02x}_wrong", proto)
            self.pin_retries = 8
            self.boot_retries = 3
            token = os.urandom(32)
            self.active_pin_token = {
                "token": token,
                "proto": proto,
                "permissions": perms,
                "rpid": rpid,
            }
            enc_tok = self._pin_encrypt(proto, aes_key, token)
            self._log(
                f"client_pin_0x{sub_cmd:02x}_ok",
                proto=proto,
                permissions=perms,
                rpid=rpid,
                keys=keys_present,
            )
            return bytes([CTAP2_OK]) + cbor.encode({2: enc_tok})

        self._log("client_pin_unsupported_subcmd", proto=proto, sub_cmd=sub_cmd, keys=keys_present)
        return bytes([CTAP1_ERR_INVALID_COMMAND])

    def _fail_pin_attempt(self, event: str, proto: int) -> bytes:
        self.pin_retries = max(0, self.pin_retries - 1)
        self.boot_retries = max(0, self.boot_retries - 1)
        self.ecdh_key = ec.generate_private_key(ec.SECP256R1())
        if self.pin_retries <= 0:
            code = CTAP2_ERR_PIN_BLOCKED
        elif self.boot_retries <= 0:
            code = CTAP2_ERR_PIN_AUTH_BLOCKED
        else:
            code = CTAP2_ERR_PIN_INVALID
        self._log(event, proto=proto, err_code=hex(code))
        return bytes([code])

    def _handle_make_credential(self, req: Dict[int, Any]) -> bytes:
        cdh = req.get(1)
        rp = req.get(2)
        user = req.get(3)
        params = req.get(4)
        exclude_list = req.get(5) or []
        options = req.get(7) or {}
        pin_param = req.get(8)
        pin_proto = req.get(9)

        if not (isinstance(cdh, bytes) and len(cdh) == 32 and isinstance(rp, dict) and "id" in rp and isinstance(user, dict) and isinstance(params, list)):
            self._log("ctap2_mc_missing_param", keys=sorted(req.keys()))
            return bytes([CTAP2_ERR_MISSING_PARAMETER])

        rp_id = rp["id"]
        if not any(isinstance(p, dict) and p.get("alg") == -7 for p in params):
            return bytes([CTAP2_ERR_UNSUPPORTED_ALGORITHM])

        err, uv_ok = self._verify_pin_uv_param(
            pin_param, pin_proto, cdh, req_perm=0x01, rp_id=rp_id, uv_requested=bool(options.get("uv"))
        )
        if err is not None:
            self._log("ctap2_mc_pin_err", rp_id=rp_id, err_code=hex(err))
            return bytes([err])

        if self.args.delay > 0:
            time.sleep(self.args.delay)
        if self.args.touch_reject:
            self._log("ctap2_mc_touch_reject", rp_id=rp_id)
            return bytes([CTAP2_ERR_OPERATION_DENIED])

        for ex in exclude_list:
            if isinstance(ex, dict):
                cid = ex.get("id")
                if cid in self.ctap2_creds and self.ctap2_creds[cid]["rp_id"] == rp_id:
                    self._log("ctap2_mc_excluded", rp_id=rp_id)
                    return bytes([CTAP2_ERR_CREDENTIAL_EXCLUDED])

        priv = ec.generate_private_key(ec.SECP256R1())
        cred_id = os.urandom(32)
        rk = bool(options.get("rk", False))
        self.ctap2_creds[cred_id] = {
            "rp_id": rp_id,
            "user": user,
            "priv": priv,
            "rk": rk,
            "sign_count": 0,
        }
        cose_pub = cbor.encode(cose_ec2_pubkey(priv.public_key(), alg=-7))
        flags = AUTH_FLAG_UP | AUTH_FLAG_AT | (AUTH_FLAG_UV if uv_ok else 0x00)
        auth_data = (
            hashlib.sha256(rp_id.encode("utf-8")).digest()
            + bytes([flags])
            + struct.pack(">I", 0)
            + self.aaguid
            + struct.pack(">H", len(cred_id))
            + cred_id
            + cose_pub
        )
        sig = priv.sign(auth_data + cdh, ec.ECDSA(hashes.SHA256()))
        cred_hash = hashlib.sha256(cred_id).hexdigest()[:32]
        self._log("ctap2_mc_ok", rp_id=rp_id, rk=rk, uv=uv_ok, cred_hash=cred_hash, rp_has_name=("name" in rp))
        return bytes([CTAP2_OK]) + cbor.encode({1: "packed", 2: auth_data, 3: {"alg": -7, "sig": sig}})

    def _handle_get_assertion(self, req: Dict[int, Any]) -> bytes:
        rp_id = req.get(1)
        cdh = req.get(2)
        allow_list = req.get(3)
        options = req.get(5) or {}
        pin_param = req.get(6)
        pin_proto = req.get(7)

        if not (isinstance(rp_id, str) and isinstance(cdh, bytes) and len(cdh) == 32):
            self._log("ctap2_ga_missing_param", keys=sorted(req.keys()))
            return bytes([CTAP2_ERR_MISSING_PARAMETER])

        err, uv_ok = self._verify_pin_uv_param(
            pin_param, pin_proto, cdh, req_perm=0x02, rp_id=rp_id, uv_requested=bool(options.get("uv"))
        )
        if err is not None:
            self._log("ctap2_ga_pin_err", rp_id=rp_id, err_code=hex(err))
            return bytes([err])

        matched_ids: List[bytes] = []
        allow_hashes: List[str] = []
        if allow_list is not None:
            for item in allow_list:
                if isinstance(item, dict) and isinstance(item.get("id"), bytes):
                    cid = item["id"]
                    allow_hashes.append(hashlib.sha256(cid).hexdigest()[:32])
                    if cid in self.ctap2_creds and self.ctap2_creds[cid]["rp_id"] == rp_id:
                        matched_ids.append(cid)
        else:
            for cid, cinfo in self.ctap2_creds.items():
                if cinfo["rk"] and cinfo["rp_id"] == rp_id:
                    matched_ids.append(cid)

        if not matched_ids:
            self._log("ctap2_ga_no_creds", rp_id=rp_id, allow_hashes=allow_hashes)
            return bytes([CTAP2_ERR_NO_CREDENTIALS])

        up_req = options.get("up", True)
        if up_req:
            if self.args.delay > 0:
                time.sleep(self.args.delay)
            if self.args.touch_reject:
                self._log("ctap2_ga_touch_reject", rp_id=rp_id, allow_hashes=allow_hashes)
                return bytes([CTAP2_ERR_OPERATION_DENIED])

        cid = matched_ids[0]
        cred = self.ctap2_creds[cid]
        cred["sign_count"] += 1
        flags = (0x01 if up_req else 0x00) | (0x04 if uv_ok else 0x00)
        auth_data = (
            hashlib.sha256(rp_id.encode("utf-8")).digest()
            + bytes([flags])
            + struct.pack(">I", cred["sign_count"])
        )
        sig = cred["priv"].sign(auth_data + cdh, ec.ECDSA(hashes.SHA256()))
        cred_hash = hashlib.sha256(cid).hexdigest()[:32]
        self._log("ctap2_ga_ok", rp_id=rp_id, cred_hash=cred_hash, allow_hashes=allow_hashes, uv=uv_ok, up=up_req)
        resp: Dict[int, Any] = {
            1: {"id": cid, "type": "public-key"},
            2: auth_data,
            3: sig,
        }
        if allow_list is None:
            resp[4] = cred["user"]
        return bytes([CTAP2_OK]) + cbor.encode(resp)

    def send_hid_packet(self, frame: bytes) -> None:
        assert len(frame) == 64
        ev = uhid_event(type=UHID_INPUT2)
        ev.input2.size = 64
        ctypes.memmove(ev.input2.data, frame, 64)
        os.write(self.fd, bytes(ev))

    def send_ctaphid(self, cid: int, cmd: int, payload: bytes) -> None:
        bcnt = len(payload)
        first = payload[:57]
        rest = payload[57:]
        hdr = struct.pack(">IBH", cid, 0x80 | cmd, bcnt)
        self.send_hid_packet((hdr + first).ljust(64, b"\x00"))
        seq = 0
        while rest:
            chunk = rest[:59]
            rest = rest[59:]
            hdr = struct.pack(">IB", cid, seq)
            self.send_hid_packet((hdr + chunk).ljust(64, b"\x00"))
            seq += 1

    def send_error(self, cid: int, err: int) -> None:
        self.send_ctaphid(cid, CTAPHID_ERROR, bytes([err]))

    def handle_hid_frame(self, frame: bytes) -> None:
        cid = struct.unpack(">I", frame[:4])[0]
        cmd_byte = frame[4]
        is_init = bool(cmd_byte & 0x80)
        if is_init:
            cmd = cmd_byte & 0x7F
            bcnt = struct.unpack(">H", frame[5:7])[0]
            if cmd == CTAPHID_INIT:
                if bcnt != 8:
                    self.send_error(cid, ERR_INVALID_LEN)
                    return
                nonce = frame[7:15]
                if cid == CID_BROADCAST:
                    self.next_cid += 1
                    new_cid = self.next_cid
                    self.channels[new_cid] = {}
                else:
                    new_cid = cid
                    self.channels[new_cid] = {}
                resp = nonce + struct.pack(">IBBBBB", new_cid, 2, 2, 1, 0, CTAPHID_CAP_WINK_AND_CBOR)
                self.send_ctaphid(cid, CTAPHID_INIT, resp)
                return

            if cid not in self.channels:
                self.send_error(cid, ERR_INVALID_CHANNEL)
                return
            if bcnt > 7609:
                self.send_error(cid, ERR_INVALID_LEN)
                return
            buf = bytearray(frame[7 : 7 + min(57, bcnt)])
            ch = self.channels[cid]
            if len(buf) >= bcnt:
                ch.clear()
                self._dispatch_ctaphid(cid, cmd, bytes(buf[:bcnt]))
            else:
                ch["cmd"] = cmd
                ch["bcnt"] = bcnt
                ch["seq"] = 0
                ch["buf"] = buf
        else:
            seq = cmd_byte & 0x7F
            ch = self.channels.get(cid)
            if not ch or "buf" not in ch:
                return
            if seq != ch["seq"]:
                ch.clear()
                self.send_error(cid, ERR_INVALID_SEQ)
                return
            rem = ch["bcnt"] - len(ch["buf"])
            ch["buf"].extend(frame[5 : 5 + min(59, rem)])
            ch["seq"] += 1
            if len(ch["buf"]) >= ch["bcnt"]:
                cmd = ch["cmd"]
                data = bytes(ch["buf"][: ch["bcnt"]])
                ch.clear()
                self._dispatch_ctaphid(cid, cmd, data)

    def _dispatch_ctaphid(self, cid: int, cmd: int, data: bytes) -> None:
        if cmd == CTAPHID_PING:
            self.send_ctaphid(cid, CTAPHID_PING, data)
        elif cmd == CTAPHID_WINK:
            self.send_ctaphid(cid, CTAPHID_WINK, b"")
        elif cmd == CTAPHID_CANCEL:
            pass
        elif cmd == CTAPHID_MSG:
            resp = self.handle_u2f(data)
            self.send_ctaphid(cid, CTAPHID_MSG, resp)
        elif cmd == CTAPHID_CBOR:
            resp = self.handle_cbor(data)
            self.send_ctaphid(cid, CTAPHID_CBOR, resp)
        else:
            self.send_error(cid, ERR_INVALID_CMD)

    def run(self) -> None:
        self.fd = os.open("/dev/uhid", os.O_RDWR)
        ev = uhid_event(type=UHID_CREATE2)
        ev.create2.name = self.name.encode("utf-8")[:127]
        ev.create2.phys = b"uhid/swtoken"
        ev.create2.uniq = self.serial.encode("utf-8")[:63]
        ev.create2.rd_size = len(FIDO_HID_USAGE_PAGE_F1D0_RDESC)
        ev.create2.bus = BUS_USB
        ev.create2.vendor = self.args.vendor
        ev.create2.product = self.args.product
        ev.create2.version = 0x02010000
        ev.create2.country = 0
        ctypes.memmove(ev.create2.rd_data, FIDO_HID_USAGE_PAGE_F1D0_RDESC, len(FIDO_HID_USAGE_PAGE_F1D0_RDESC))
        os.write(self.fd, bytes(ev))
        self._log("started", vendor=hex(self.args.vendor), product=hex(self.args.product))

        def on_term(_sig, _frm):
            self.running = False

        def on_hup(_sig, _frm):
            self.power_cycle()

        signal.signal(signal.SIGTERM, on_term)
        signal.signal(signal.SIGINT, on_term)
        signal.signal(signal.SIGHUP, on_hup)

        ev_size = ctypes.sizeof(uhid_event)
        try:
            while self.running:
                rlist, _, _ = select.select([self.fd], [], [], 0.25)
                if not rlist:
                    continue
                raw = os.read(self.fd, ev_size)
                if len(raw) < 4:
                    continue
                rec = uhid_event.from_buffer_copy(raw.ljust(ev_size, b"\x00"))
                if rec.type == UHID_OUTPUT:
                    sz = rec.output.size
                    if sz >= 64:
                        buf = bytes(rec.output.data[:sz])
                        self.handle_hid_frame(buf[sz - 64 : sz])
                elif rec.type == UHID_GET_REPORT:
                    rep = uhid_event(type=UHID_GET_REPORT_REPLY)
                    rep.get_report_reply.id = rec.get_report.id
                    rep.get_report_reply.err = errno.EIO
                    os.write(self.fd, bytes(rep))
                elif rec.type == UHID_SET_REPORT:
                    rep = uhid_event(type=UHID_SET_REPORT_REPLY)
                    rep.set_report_reply.id = rec.set_report.id
                    rep.set_report_reply.err = errno.EIO
                    os.write(self.fd, bytes(rep))
        finally:
            try:
                os.write(self.fd, bytes(uhid_event(type=UHID_DESTROY)))
            except OSError:
                pass
            os.close(self.fd)
            self._log("stopped")


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--name", default="Test Virtual FIDO2 Key")
    p.add_argument("--serial", default="SWTOKEN-001")
    p.add_argument("--aaguid", default="11223344556677889900aabbccddeeff")
    p.add_argument("--vendor", type=lambda s: int(s, 0), default=0x1209)
    p.add_argument("--product", type=lambda s: int(s, 0), default=0x5070)
    p.add_argument("--initial-pin", default=None)
    p.add_argument("--nitrokey-p1-order", action="store_true")
    p.add_argument("--touch-reject", action="store_true")
    p.add_argument("--no-pin-protocols", action="store_true")
    p.add_argument("--delay", type=float, default=0.0)
    p.add_argument("--log", default="/tmp/swtoken.jsonl")
    p.add_argument("--state", default="/tmp/swtoken-state.json")
    p.add_argument("--verbose", action="store_true")
    args = p.parse_args()
    SoftwareFidoToken(args).run()


if __name__ == "__main__":
    main()
