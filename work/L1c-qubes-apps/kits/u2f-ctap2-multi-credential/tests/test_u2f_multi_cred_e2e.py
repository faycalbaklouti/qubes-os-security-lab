"""Harness: client qube proxy -> qrexec (simulated) -> real sys-usb
u2f.Authenticate handler -> real mux -> software token holding only
credential B.  The browser sends one CTAP2 GetAssertion whose allow_list
is [A, B] (an account with two registered security keys, key B plugged in).
"""
import functools
import io

import pytest
from fido2 import cbor
from fido2.ctap import CtapError

from qubesctap.client import qctap_proxy
from qubesctap.protocol import RequestWrapper
from qubesctap.sys_usb import qctap_get_assertion
from qubesctap.sys_usb.mux import mux
from qubesctap.tests.conftest import get_request_bytes, get_response_bytes, \
    mocked_stdio

CRED_A = b"A" * 64
CRED_B = b"B" * 64


class Stdout(io.BytesIO):
    def close(self):  # mux() closes its stream, keep the bytes readable
        pass


async def sys_usb_authenticate(token, request, rpcname):
    """What u2f.Authenticate+<arg> does in sys-usb, with the token plugged."""
    out = Stdout()
    with mocked_stdio(bytes(request)):
        await qctap_get_assertion.main_async(
            [rpcname.split("+", 1)[1]],
            mux=functools.partial(mux, stream=out, devices=[token]))
    return out.getvalue()


class TokenHoldingB:
    """Answers like a CTAP2 key that only holds credential B."""
    capabilities = 0x04

    def __init__(self):
        self.seen_allow_lists = []

    def call(self, cmd, data=b"", event=None, on_keepalive=None):
        if data[0] == 0x04:  # authenticatorGetInfo
            return get_response_bytes("GetInfo")  # status byte included
        assert data[0] == 0x02  # authenticatorGetAssertion
        ids = [c["id"] for c in cbor.decode(data[1:])[3]]
        self.seen_allow_lists.append(ids)
        if CRED_B in ids:
            return get_response_bytes("GetAssertion")
        return bytes([CtapError.ERR.NO_CREDENTIALS])

    def close(self):
        pass


def browser_request(allow):
    req = cbor.decode(get_request_bytes("GetAssertion")[1:])
    req[3] = [{"id": c, "type": "public-key"} for c in allow]
    return RequestWrapper.from_bytes(b"\x02" + cbor.encode(req))


@pytest.mark.asyncio
@pytest.mark.parametrize("allow", ([CRED_A, CRED_B], [CRED_B, CRED_A]))
async def test_second_registered_key_can_sign_in(monkeypatch, allow):
    token = TokenHoldingB()
    calls = []

    async def qrexec(request, rpcname):
        calls.append(rpcname)
        return await sys_usb_authenticate(token, request, rpcname)

    dev = qctap_proxy.CTAPHIDQrexecDevice("sys-usb", name="x")
    monkeypatch.setattr(dev, "qrexec_transaction", qrexec)

    response = await dev.handle_fido2_get_assertion(browser_request(allow))
    print("qrexec calls:", calls)
    print("allow lists seen by token:", [[i[:1] for i in l] for l in token.seen_allow_lists])
    print("reply to browser:", bytes(response)[:1].hex())
    assert response.is_ok


@pytest.mark.asyncio
async def test_unknown_key_still_gets_no_credentials(monkeypatch):
    token = TokenHoldingB()

    async def qrexec(request, rpcname):
        return await sys_usb_authenticate(token, request, rpcname)

    dev = qctap_proxy.CTAPHIDQrexecDevice("sys-usb", name="x")
    monkeypatch.setattr(dev, "qrexec_transaction", qrexec)

    response = await dev.handle_fido2_get_assertion(
        browser_request([CRED_A, b"C" * 64]))
    print("reply to browser:", bytes(response).hex())
    assert not response.is_ok
    assert bytes(response) == bytes([CtapError.ERR.NO_CREDENTIALS])
