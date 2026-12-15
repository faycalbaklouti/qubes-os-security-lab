"""Harness: real python-fido2 Fido2Client in the client qube, talking to
the real Qubes CTAP proxy handlers, which call the real sys-usb
u2f.Authenticate handler and mux() (qrexec simulated in-process), which
talk to a software key that only holds credential B and reports
maxCredentialCountInList = 8 (as YubiKey 5 keys do).

The relying party lists two credentials, A and B (an account with a main
and a backup key). Key B is plugged in.
"""
import asyncio
import functools
import io

import pytest
from fido2 import cbor
from fido2.client import ClientError, DefaultClientDataCollector, Fido2Client
from fido2.ctap import CtapError
from fido2.hid import CAPABILITY, CTAPHID
from fido2.webauthn import PublicKeyCredentialDescriptor, \
    PublicKeyCredentialRequestOptions, PublicKeyCredentialType

from qubesctap.client import qctap_proxy
from qubesctap.protocol import RequestWrapper
from qubesctap.sys_usb import qctap_get_assertion
from qubesctap.sys_usb.mux import mux
from qubesctap.tests.conftest import get_response_bytes, mocked_stdio

RP_ID = "webauthn.io"  # rp id hash of the stored stub assertion
CRED_A = b"A" * 64
CRED_B = b"B" * 64


def token_info():
    info = cbor.decode(get_response_bytes("GetInfo")[1:])
    info[0x07] = 8  # maxCredentialCountInList
    return b"\x00" + cbor.encode(info)


def token_assertion():
    resp = cbor.decode(get_response_bytes("GetAssertion")[1:])
    resp[0x01] = {"id": CRED_B, "type": "public-key"}
    return b"\x00" + cbor.encode(resp)


class KeyB:
    """CTAPHID-level software key in sys-usb that only holds CRED_B."""
    capabilities = CAPABILITY.CBOR

    def __init__(self):
        self.allow_lists = []

    def call(self, cmd, data=b"", event=None, on_keepalive=None):
        if data[0] == 0x04:
            return token_info()
        assert data[0] == 0x02
        ids = [c["id"] for c in cbor.decode(data[1:])[3]]
        self.allow_lists.append([i[:1].decode() for i in ids])
        if CRED_B in ids:
            return token_assertion()
        return bytes([CtapError.ERR.NO_CREDENTIALS])

    def close(self):
        pass


class Stdout(io.BytesIO):
    def close(self):
        pass


class ProxyDevice:
    """What the browser's FIDO library sees in the client qube: the
    CTAPHID device emulated by qubes-ctapproxy."""
    capabilities = CAPABILITY.CBOR

    def __init__(self, key):
        self.key = key
        self.qrexec_calls = []
        self.proxy = qctap_proxy.CTAPHIDQrexecDevice("sys-usb", name="x")
        self.proxy.qrexec_transaction = self._qrexec

    async def _qrexec(self, request, rpcname):
        self.qrexec_calls.append(rpcname.split("+")[0])
        out = Stdout()
        with mocked_stdio(bytes(request)):
            await qctap_get_assertion.main_async(
                [rpcname.split("+", 1)[1]],
                mux=functools.partial(mux, stream=out, devices=[self.key]))
        return out.getvalue()

    def call(self, cmd, data=b"", event=None, on_keepalive=None):
        assert cmd == CTAPHID.CBOR
        if data[0] == 0x04:
            # GetInfo is passed through unchanged (no PIN on this key)
            return token_info()
        request = RequestWrapper.from_bytes(data)
        assert data[0] == 0x02
        response = asyncio.run(self.proxy.handle_fido2_get_assertion(request))
        return bytes(response)

    def close(self):
        pass


def test_python_fido2_client_signs_in_with_backup_key():
    key = KeyB()
    device = ProxyDevice(key)
    client = Fido2Client(
        device, DefaultClientDataCollector("https://" + RP_ID))
    options = PublicKeyCredentialRequestOptions(
        challenge=b"x" * 32,
        rp_id=RP_ID,
        allow_credentials=[
            PublicKeyCredentialDescriptor(type=PublicKeyCredentialType.PUBLIC_KEY, id=CRED_A),
            PublicKeyCredentialDescriptor(type=PublicKeyCredentialType.PUBLIC_KEY, id=CRED_B),
        ],
        user_verification="discouraged",
    )
    try:
        result = client.get_assertion(options)
        outcome = "assertion for credential %s" % (
            result.get_response(0).raw_id[:1].decode())
    except ClientError as err:
        outcome = "ClientError %s (%s)" % (err.code.name, err.cause)
    print("\nallow lists the key received:", key.allow_lists)
    print("python-fido2 result:", outcome)
    assert outcome == "assertion for credential B"
