#!/usr/bin/python3
import base64
import hashlib
import http.server
import json
import os
import subprocess
import sys
import threading
import urllib.request

from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from fido2 import cbor
from fido2.ctap1 import Ctap1, RegistrationData
from fido2.ctap2 import AssertionResponse, AttestationResponse
from fido2.hid import CtapHidDevice
from fido2.server import Fido2Server
from fido2.utils import websafe_decode, websafe_encode
from fido2.webauthn import (
    AttestationObject,
    AttestedCredentialData,
    AuthenticatorAssertionResponse,
    AuthenticatorAttestationResponse,
    AuthenticatorData,
    CollectedClientData,
    PublicKeyCredentialRpEntity,
    PublicKeyCredentialUserEntity,
    RegistrationResponse,
    AuthenticationResponse,
    UserVerificationRequirement,
)
import hmac

USB_VM = "e2e-exp-u44-usb"
RP_ID = "webauthn.local"
ORIGIN = "https://webauthn.local"


def qrexec(service: str, payload: bytes):
    p = subprocess.run(
        ["/usr/bin/qrexec-client-vm", USB_VM, service],
        input=payload,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=20,
    )
    return p.returncode, p.stdout, p.stderr


def get_pin_token_v2(pin: str) -> bytes:
    rc, out, _ = qrexec("ctap.ClientPin", bytes([0x06]) + cbor.encode({1: 2, 2: 0x02}))
    assert rc == 0 and out and out[0] == 0x00, f"getKeyAgreement failed: rc={rc} out={out.hex()}"
    peer_cose = cbor.decode(out[1:])[1]
    priv = ec.generate_private_key(ec.SECP256R1())
    nums = priv.public_key().public_numbers()
    my_cose = {
        1: 2,
        3: -25,
        -1: 1,
        -2: nums.x.to_bytes(32, "big"),
        -3: nums.y.to_bytes(32, "big"),
    }
    peer_pub = ec.EllipticCurvePublicNumbers(
        int.from_bytes(peer_cose[-2], "big"),
        int.from_bytes(peer_cose[-3], "big"),
        ec.SECP256R1(),
    ).public_key()
    z = priv.exchange(ec.ECDH(), peer_pub)
    aes_key = HKDF(
        algorithm=hashes.SHA256(),
        length=32,
        salt=b"\x00" * 32,
        info=b"CTAP2 AES key",
    ).derive(z)
    iv = os.urandom(16)
    pin_hash = hashlib.sha256(pin.encode("utf-8")).digest()[:16]
    enc = Cipher(algorithms.AES(aes_key), modes.CBC(iv)).encryptor()
    pin_hash_enc = iv + enc.update(pin_hash) + enc.finalize()
    rc, out, _ = qrexec(
        "ctap.ClientPin",
        bytes([0x06]) + cbor.encode({1: 2, 2: 0x05, 3: my_cose, 6: pin_hash_enc}),
    )
    assert rc == 0 and out and out[0] == 0x00, f"getPinToken failed: rc={rc} out={out.hex()}"
    ct = cbor.decode(out[1:])[2]
    dec = Cipher(algorithms.AES(aes_key), modes.CBC(ct[:16])).decryptor()
    return dec.update(ct[16:]) + dec.finalize()


def start_webauthn_server():
    rp = PublicKeyCredentialRpEntity(id=RP_ID, name="Qubes Audit WebAuthn RP")
    server = Fido2Server(rp)
    store = {"reg_state": None, "auth_state": None, "creds": []}

    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            pass

        def _send_json(self, code: int, obj: dict):
            raw = json.dumps(obj).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def do_POST(self):
            length = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(length) or b"{}")
            if self.path == "/register/begin":
                user = PublicKeyCredentialUserEntity(
                    id=b"alice-01", name="alice", display_name="Alice"
                )
                opts, state = server.register_begin(
                    user,
                    credentials=store["creds"],
                    user_verification=UserVerificationRequirement.REQUIRED,
                )
                store["reg_state"] = state
                raw_ch = opts["publicKey"]["challenge"]
                ch = raw_ch if isinstance(raw_ch, bytes) else websafe_decode(raw_ch)
                self._send_json(200, {"challenge_hex": ch.hex(), "rp_id": RP_ID})
            elif self.path == "/register/complete":
                cd = CollectedClientData(bytes.fromhex(body["client_data_hex"]))
                att_obj = AttestationObject(bytes.fromhex(body["att_obj_hex"]))
                cred_id = bytes.fromhex(body["cred_id_hex"])
                resp = RegistrationResponse(
                    raw_id=cred_id,
                    response=AuthenticatorAttestationResponse(
                        client_data=cd, attestation_object=att_obj
                    ),
                )
                auth_data = server.register_complete(store["reg_state"], resp)
                store["creds"].append(auth_data.credential_data)
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "cred_id_hex": auth_data.credential_data.credential_id.hex(),
                        "flags": auth_data.flags,
                    },
                )
            elif self.path == "/login/begin":
                opts, state = server.authenticate_begin(
                    store["creds"],
                    user_verification=UserVerificationRequirement.REQUIRED,
                )
                store["auth_state"] = state
                raw_ch = opts["publicKey"]["challenge"]
                ch = raw_ch if isinstance(raw_ch, bytes) else websafe_decode(raw_ch)
                allow = [c.credential_id.hex() for c in store["creds"]]
                self._send_json(200, {"challenge_hex": ch.hex(), "allow": allow})
            elif self.path == "/login/complete":
                cd = CollectedClientData(bytes.fromhex(body["client_data_hex"]))
                cred_id = bytes.fromhex(body["cred_id_hex"])
                auth_data = bytes.fromhex(body["auth_data_hex"])
                sig = bytes.fromhex(body["sig_hex"])

                resp = AuthenticationResponse(
                    raw_id=cred_id,
                    response=AuthenticatorAssertionResponse(
                        client_data=cd,
                        authenticator_data=AuthenticatorData(auth_data),
                        signature=sig,
                    ),
                )
                cred = server.authenticate_complete(store["auth_state"], store["creds"], resp)
                self._send_json(200, {"ok": True, "verified_cred_id_hex": cred.credential_id.hex()})
            else:
                self._send_json(404, {"error": "not found"})

    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    port = httpd.server_address[1]
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    return httpd, port


def http_post(port: int, path: str, payload: dict) -> dict:
    req = urllib.request.Request(
        f"http://127.0.0.1:{port}{path}",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read().decode("utf-8"))


def main():
    pin = sys.argv[1] if len(sys.argv) > 1 else "123456"
    httpd, port = start_webauthn_server()
    try:
        rc, out, _ = qrexec("ctap.GetInfo", b"\x04")
        assert rc == 0 and out and out[0] == 0x00, f"GetInfo failed: {rc} {out.hex()}"
        info = cbor.decode(out[1:])
        print("[WEBAUTHN-NORMAL] GetInfo OK: versions=", info[1], "clientPin=", info[4].get("clientPin"))

        rc, out, _ = qrexec("ctap.ClientPin", bytes([0x06]) + cbor.encode({1: 2, 2: 0x01}))
        assert rc == 0 and out and out[0] == 0x00
        print("[WEBAUTHN-NORMAL] ClientPin getPinRetries OK:", cbor.decode(out[1:]))

        pin_tok = get_pin_token_v2(pin)
        print("[WEBAUTHN-NORMAL] ClientPin getPinToken (0x05) with valid PIN OK: tok_len=", len(pin_tok))

        reg_begin = http_post(port, "/register/begin", {})
        ch_bytes = bytes.fromhex(reg_begin["challenge_hex"])
        cd_reg = CollectedClientData.create(
            type=CollectedClientData.TYPE.CREATE,
            challenge=ch_bytes,
            origin=ORIGIN,
        )
        cdh_reg = cd_reg.hash
        pin_param_mc = hmac.new(pin_tok, cdh_reg, hashlib.sha256).digest()
        mc_req = bytes([0x01]) + cbor.encode(
            {
                1: cdh_reg,
                2: {"id": RP_ID, "name": "Qubes Audit WebAuthn RP"},
                3: {"id": b"alice-01", "name": "alice", "displayName": "Alice"},
                4: [{"type": "public-key", "alg": -7}],
                8: pin_param_mc,
                9: 2,
            }
        )
        rc, out, _ = qrexec("u2f.Register", mc_req)
        assert rc == 0 and out and out[0] == 0x00, f"MakeCredential failed: rc={rc} out={out.hex()}"
        att = AttestationResponse.from_dict(cbor.decode(out[1:]))
        cred_id = att.auth_data.credential_data.credential_id
        cred_hash = hashlib.sha256(cred_id).hexdigest()[:32]
        att_obj = AttestationObject.create(att.fmt, att.auth_data, att.att_stmt)
        reg_res = http_post(
            port,
            "/register/complete",
            {
                "client_data_hex": bytes(cd_reg).hex(),
                "att_obj_hex": bytes(att_obj).hex(),
                "cred_id_hex": cred_id.hex(),
            },
        )
        assert reg_res["ok"], f"Server register_complete failed: {reg_res}"
        print(
            "[WEBAUTHN-NORMAL] Fido2Server register_complete VERIFIED! cred_hash=",
            cred_hash,
            "flags=",
            hex(reg_res["flags"]),
        )

        login_begin = http_post(port, "/login/begin", {})
        ch_auth = bytes.fromhex(login_begin["challenge_hex"])
        cd_auth = CollectedClientData.create(
            type=CollectedClientData.TYPE.GET,
            challenge=ch_auth,
            origin=ORIGIN,
        )
        cdh_auth = cd_auth.hash
        pin_tok2 = get_pin_token_v2(pin)
        pin_param_ga = hmac.new(pin_tok2, cdh_auth, hashlib.sha256).digest()
        ga_req = bytes([0x02]) + cbor.encode(
            {
                1: RP_ID,
                2: cdh_auth,
                3: [{"type": "public-key", "id": cred_id}],
                6: pin_param_ga,
                7: 2,
            }
        )
        rc, out, _ = qrexec(f"u2f.Authenticate+{cred_hash}", ga_req)
        assert rc == 0 and out and out[0] == 0x00, f"GetAssertion failed: rc={rc} out={out.hex()}"
        asrt = AssertionResponse.from_dict(cbor.decode(out[1:]))
        login_res = http_post(
            port,
            "/login/complete",
            {
                "client_data_hex": bytes(cd_auth).hex(),
                "cred_id_hex": cred_id.hex(),
                "auth_data_hex": bytes(asrt.auth_data).hex(),
                "sig_hex": asrt.signature.hex(),
            },
        )
        assert login_res["ok"], f"Server authenticate_complete failed: {login_res}"
        print(
            "[WEBAUTHN-NORMAL] Fido2Server authenticate_complete VERIFIED! verified_cred_hash=",
            hashlib.sha256(bytes.fromhex(login_res["verified_cred_id_hex"])).hexdigest()[:32],
        )

        dev = next(CtapHidDevice.list_devices())
        c1 = Ctap1(dev)
        u2f_ch = hashlib.sha256(b"normal-u2f-reg").digest()
        u2f_app = hashlib.sha256(b"https://webauthn.local").digest()
        reg_u2f = RegistrationData(c1.send_apdu(ins=0x01, p1=0x03, data=u2f_ch + u2f_app))
        reg_u2f.verify(u2f_app, u2f_ch)
        sig_u2f = c1.authenticate(hashlib.sha256(b"normal-u2f-auth").digest(), u2f_app, reg_u2f.key_handle)
        sig_u2f.verify(u2f_app, hashlib.sha256(b"normal-u2f-auth").digest(), reg_u2f.public_key)
        print("[WEBAUTHN-NORMAL] Legacy U2F Register + Authenticate VERIFIED! counter=", sig_u2f.counter)
        dev.close()
        print("WEBAUTHN_CRED_HASH=" + cred_hash)
    finally:
        httpd.shutdown()


if __name__ == "__main__":
    main()
