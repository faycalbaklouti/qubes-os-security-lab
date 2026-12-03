import pathlib
import unittest
from unittest import mock

from fido2 import cbor
from fido2.ctap2.base import args as ctap_args
from fido2.ctap2.pin import ClientPin

from qubesctap import ctap2, protocol
from qubesctap.client import qctap_proxy
from qubesctap.sys_usb import qctap_client_pin
from qubesctap.tests.conftest import mocked_stdio, get_response_bytes


class TestH07CtapFixes(unittest.TestCase):
    def test_01_client_pin_rejects_set_change_and_maps_ctap21_keys(self):
        fake_key_agreement = {
            1: 2, 3: -25, -1: 1, -2: b"\x01" * 32, -3: b"\x02" * 32
        }
        for sub_cmd in (int(ClientPin.CMD.SET_PIN), int(ClientPin.CMD.CHANGE_PIN)):
            raw_req = b"\x06" + cbor.encode(ctap_args(
                1, sub_cmd, fake_key_agreement, b"\xaa" * 16, b"\xbb" * 64,
                b"\xcc" * 16 if sub_cmd == int(ClientPin.CMD.CHANGE_PIN) else None,
            ))
            forwarded = []

            async def fake_mux(req):
                forwarded.append(req)

            with mocked_stdio(raw_req):
                qctap_client_pin.main(mux=fake_mux)
            self.assertEqual(len(forwarded), 1)
            self.assertIsInstance(forwarded[0].data, protocol.InvalidRequest)

        std_ctap21_req = b"\x06" + cbor.encode(ctap_args(
            2, int(ClientPin.CMD.GET_TOKEN_USING_PIN), fake_key_agreement,
            None, None, b"\xcc" * 32, None, None, 0x03, "example.com",
        ))
        parsed_std = protocol.RequestWrapper.from_bytes(
            std_ctap21_req, expected_type=ctap2.ClientPIN
        )
        self.assertIsInstance(parsed_std.data, ctap2.ClientPIN)
        self.assertEqual(parsed_std.data.permissions, 0x03)
        self.assertEqual(parsed_std.data.permissions_rpid, "example.com")

        bad_perm_req = b"\x06" + cbor.encode({
            1: 2, 2: int(ClientPin.CMD.GET_TOKEN_USING_PIN),
            3: fake_key_agreement, 6: b"\xcc" * 32, 9: 0x3F, 10: "example.com",
        })
        parsed_bad = protocol.RequestWrapper.from_bytes(
            bad_perm_req, expected_type=ctap2.ClientPIN
        )
        self.assertIsInstance(parsed_bad.data, protocol.InvalidRequest)

    def test_02_modify_info_strips_pin_uv_from_wire_and_handles_missing(self):
        dev = qctap_proxy.CTAPHIDQrexecDevice("sys-usb", name="test")
        raw_info = get_response_bytes("GetInfo")
        wrapped = protocol.CborResponseWrapper.from_bytes(
            raw_info, expected_type=ctap2.Info
        )
        dev._modify_info(wrapped)
        wire_decoded = cbor.decode(bytes(wrapped)[1:])
        self.assertNotIn(0x06, wire_decoded)

        info_no_pin = b"\x00" + cbor.encode({
            0x01: ["U2F_V2", "FIDO_2_0"], 0x03: b"\x00" * 16,
        })
        wrapped_no_pin = protocol.CborResponseWrapper.from_bytes(
            info_no_pin, expected_type=ctap2.Info
        )
        dev._modify_info(wrapped_no_pin)

        raw_with_extra = b"\x00" + cbor.encode({
            0x01: ["U2F_V2", "FIDO_2_0"], 0x03: b"\x00" * 16,
            0x63: "extra-unfiltered-from-sys-usb",
        })
        wrapped_extra = protocol.CborResponseWrapper.from_bytes(
            raw_with_extra, expected_type=ctap2.Info
        )
        self.assertNotIn(0x63, cbor.decode(bytes(wrapped_extra)[1:]))

    def test_03_both_disable_files_and_short_buffers(self):
        with mock.patch.object(pathlib.Path, "exists", return_value=True):
            req = protocol.RequestWrapper.from_bytes(
                b"\x04", expected_type=ctap2.GetInfo
            )
            self.assertIsInstance(req.data, protocol.InvalidRequest)

        empty_req = protocol.RequestWrapper.from_bytes(
            b"", expected_type=ctap2.GetInfo
        )
        self.assertIsInstance(empty_req.data, protocol.InvalidRequest)
        short_apdu = protocol.ApduResponseWrapper.from_bytes(b"\x90")
        self.assertFalse(short_apdu.is_ok)
        empty_cbor = protocol.CborResponseWrapper.from_bytes(
            b"", expected_type=ctap2.Info
        )
        self.assertFalse(empty_cbor.is_ok)

    def test_04_permissions_zero_mandatory_and_deep_cbor_stripping(self):
        from fido2.ctap2.base import AssertionResponse, AttestationResponse

        fake_ka = {1: 2, 3: -25, -1: 1, -2: b"\x01" * 32, -3: b"\x02" * 32}
        for bad_dict in (
            {1: 2, 2: int(ClientPin.CMD.GET_TOKEN_USING_PIN), 3: fake_ka, 9: 0},
            {1: 2, 2: int(ClientPin.CMD.GET_TOKEN_USING_PIN), 3: fake_ka},
            {1: 2, 2: int(ClientPin.CMD.GET_TOKEN_USING_UV), 3: fake_ka},
            {1: 1, 2: int(ClientPin.CMD.GET_TOKEN_USING_PIN_LEGACY), 3: fake_ka, 9: 1},
            {1: 1, 2: int(ClientPin.CMD.GET_PIN_RETRIES), 9: 1},
        ):
            parsed = protocol.RequestWrapper.from_bytes(
                b"\x06" + cbor.encode(bad_dict), expected_type=ctap2.ClientPIN
            )
            self.assertIsInstance(parsed.data, protocol.InvalidRequest)

        # Nested unknown CBOR keys from sys-usb must be stripped across all responses
        info_dec = cbor.decode(get_response_bytes("GetInfo")[1:])
        info_dec[4] = dict(info_dec[4], smuggled_opt=True)
        w_info = protocol.CborResponseWrapper.from_bytes(
            b"\x00" + cbor.encode(info_dec), expected_type=ctap2.Info
        )
        self.assertNotIn("smuggled_opt", cbor.decode(bytes(w_info)[1:])[4])

        pin_dec = {
            1: {**fake_ka, 999: b"smuggled"},
            2: b"\xaa" * 16,
        }
        w_pin = protocol.CborResponseWrapper.from_bytes(
            b"\x00" + cbor.encode(pin_dec), expected_type=ctap2.ClientPINResponse
        )
        self.assertNotIn(999, cbor.decode(bytes(w_pin)[1:])[1])

        ass_dec = cbor.decode(get_response_bytes("GetAssertion")[1:])
        ass_dec[1] = dict(ass_dec[1], smuggled_cred="evil")
        ass_dec[4] = {"id": b"u1", "name": "alice", "smuggled_user": "evil"}
        w_ass = protocol.CborResponseWrapper.from_bytes(
            b"\x00" + cbor.encode(ass_dec), expected_type=AssertionResponse
        )
        out_ass = cbor.decode(bytes(w_ass)[1:])
        self.assertNotIn("smuggled_cred", out_ass[1])
        self.assertNotIn("smuggled_user", out_ass[4])

        att_dec = cbor.decode(get_response_bytes("MakeCredential")[1:])
        att_dec[3] = dict(att_dec[3], smuggled_stmt=b"evil")
        w_att = protocol.CborResponseWrapper.from_bytes(
            b"\x00" + cbor.encode(att_dec), expected_type=AttestationResponse
        )
        out_att = cbor.decode(bytes(w_att)[1:])
        self.assertNotIn("smuggled_stmt", out_att[3])
