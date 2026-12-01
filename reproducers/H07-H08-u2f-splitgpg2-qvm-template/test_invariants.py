import asyncio
import ctypes
import os
import pathlib
import random
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

# Point sys.path at READ-ONLY upstream snapshots (with PYTHONDONTWRITEBYTECODE=1)
UPSTREAM = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src"
sys.path.insert(0, f"{UPSTREAM}/qubes-app-linux-split-gpg2")
sys.path.insert(0, f"{UPSTREAM}/qubes-app-u2f")

import splitgpg2
from splitgpg2 import GpgServer, Filtered, MAX_LINE_LENGTH, KeyInfo

from fido2 import cbor
from fido2.ctap import CtapError
from fido2.ctap1 import APDU
from fido2.ctap2.base import Ctap2, args as ctap_args
from fido2.ctap2.pin import ClientPin

from qubesctap import const, ctap1, ctap2, protocol, util
from qubesctap.client import hidemu, qctap_proxy
from qubesctap.sys_usb import qctap_client_pin, qctap_get_assertion, qctap_get_info, qctap_make_credential
from qubesctap.tests.conftest import mocked_stdio, get_response_bytes


class RecordingWriter:
    def __init__(self):
        self.writes = []
        self._closing = False

    def write(self, data: bytes):
        self.writes.append(data)

    def close(self):
        self._closing = True

    def is_closing(self):
        return self._closing

    async def drain(self):
        pass

    async def wait_closed(self):
        pass


class TestSplitGpg2Invariants(unittest.TestCase):
    def setUp(self):
        self.loop = asyncio.new_event_loop()
        asyncio.set_event_loop(self.loop)
        mock.patch.object(GpgServer, "notify").start()
        self.addCleanup(mock.patch.stopall)
        self.addCleanup(self.loop.close)

    def test_qsb124_overlong_d_line_blocked(self):
        """Verify post-QSB-124: D line expansion via % / CR / LF / sexpr serialization cannot exceed MAX_LINE_LENGTH."""
        reader = asyncio.StreamReader(loop=self.loop)
        c_writer = RecordingWriter()
        a_writer = RecordingWriter()
        srv = GpgServer(reader, c_writer, "work")
        srv.agent_writer = a_writer

        with self.assertRaises(Filtered):
            self.loop.run_until_complete(
                srv.inquire_command_D_CIPHERTEXT(
                    untrusted_args=b"(7:enc-val(3:rsa(1:a10:%%%%%%%%%%)))"
                )
            )

        payload = b"\r" * 400
        sexp = b"(7:enc-val(3:rsa(1:a400:" + payload + b")))"
        assert len(b"D " + sexp + b"\n") <= MAX_LINE_LENGTH
        with self.assertRaises(AssertionError):
            self.loop.run_until_complete(
                srv.inquire_command_D_CIPHERTEXT(untrusted_args=sexp)
            )
        self.assertEqual(a_writer.writes, [])

    def test_d_line_fuzz_never_emits_embedded_newline_or_overlong_line(self):
        """Deterministic fuzzing of inquire_command_D_CIPHERTEXT: any accepted line is <= 1000 bytes with single trailing LF."""
        rng = random.Random(0x517692)
        for _ in range(500):
            reader = asyncio.StreamReader(loop=self.loop)
            c_writer = RecordingWriter()
            a_writer = RecordingWriter()
            srv = GpgServer(reader, c_writer, "work")
            srv.agent_writer = a_writer

            mpi_len = rng.randint(1, 450)
            raw_mpi = bytes(rng.choice([0x00, 0x0a, 0x0d, 0x25, 0x28, 0x29, 0x41, 0xff]) for _ in range(mpi_len))
            sexp = b"(7:enc-val(3:rsa(1:a%d:%s)))" % (len(raw_mpi), raw_mpi)
            wire = sexp.replace(b"%", b"%25").replace(b"\n", b"%0A").replace(b"\r", b"%0D")
            if len(b"D " + wire + b"\n") > MAX_LINE_LENGTH:
                continue
            try:
                self.loop.run_until_complete(
                    srv.inquire_command_D_CIPHERTEXT(untrusted_args=wire)
                )
            except (Filtered, AssertionError):
                self.assertEqual(a_writer.writes, [])
                continue

            self.assertEqual(len(a_writer.writes), 1)
            sent = a_writer.writes[0]
            self.assertLessEqual(len(sent), MAX_LINE_LENGTH)
            self.assertTrue(sent.endswith(b"\n"))
            self.assertNotIn(b"\n", sent[:-1])
            self.assertNotIn(b"\r", sent)

    def test_unescape_d_rejects_lowercase_and_malformed_hex(self):
        for bad in [b"%0a", b"%0d", b"%", b"%0", b"%GG", b"abc%1"]:
            with self.assertRaises(ValueError):
                GpgServer.unescape_D(bad)
        self.assertEqual(GpgServer.unescape_D(b"%25%0A%0D "), b"%\n\r ")

    def test_option_filtering_invariants(self):
        """Verify only OPTION agent-awareness=2.1.0 ever reaches gpg-agent; loopback/unknown options filtered or faked."""
        for line, expect_filtered, expect_agent in [
            (b"OPTION agent-awareness=2.1.0\n", False, [b"OPTION agent-awareness=2.1.0\n"]),
            (b"OPTION pinentry-mode=ask\n", False, []),
            (b"OPTION pinentry-mode=loopback\n", False, []),
            (b"OPTION --pinentry-mode=loopback\n", True, []),
            (b"OPTION pinentry-mode loopback\n", True, []),
            (b"OPTION allow-external-password-cache\n", True, []),
            (b"PRESET_PASSPHRASE 1234\n", True, []),
        ]:
            reader = asyncio.StreamReader(loop=self.loop)
            reader._transport = mock.Mock()
            reader.feed_data(line)
            reader.feed_eof()
            c_writer = RecordingWriter()
            a_writer = RecordingWriter()
            srv = GpgServer(reader, c_writer, "work")
            srv.agent_writer = a_writer
            a_reader = asyncio.StreamReader(loop=self.loop)
            a_reader.feed_data(b"OK\n")
            srv.agent_reader = a_reader
            self.loop.run_until_complete(srv.handle_command())
            self.assertEqual(a_writer.writes, expect_agent)
            if expect_filtered:
                self.assertTrue(c_writer.is_closing())

    def test_estream_unescape_single_hex_digit_bug(self):
        """Verify splitgpg2/__init__.py:873 non-QSB bug: int(char[1:2], 16) drops second hex nibble."""
        actual = GpgServer.estream_unescape(rb"User\x3aRole")
        self.assertEqual(actual, b"User\x03Role")

    def test_genkey_nocomp_bypass_unknown_curve(self):
        """Verify splitgpg2/__init__.py:1283 non-QSB bug: [bnocomp] skips curve allowlist when allow_keygen=True."""
        reader = asyncio.StreamReader(loop=self.loop)
        c_writer = RecordingWriter()
        a_writer = RecordingWriter()
        srv = GpgServer(reader, c_writer, "work")
        srv.agent_writer = a_writer
        srv.allow_keygen = True
        sexp = b"(6:genkey(3:ecc(5:curve13:unknown-curve)(5:flags6:nocomp)))"
        self.loop.run_until_complete(srv.inquire_command_D_KEYGEN(untrusted_args=sexp))
        self.assertEqual(len(a_writer.writes), 1)
        self.assertIn(b"unknown-curve", a_writer.writes[0])

    def test_setkeydesc_overlong_uid_raises_assertion(self):
        """Verify splitgpg2/__init__.py:849,1090 non-QSB usability bug: >950-byte UID triggers AssertionError."""
        reader = asyncio.StreamReader(loop=self.loop)
        c_writer = RecordingWriter()
        a_writer = RecordingWriter()
        srv = GpgServer(reader, c_writer, "work")
        srv.agent_writer = a_writer
        srv.agent_reader = asyncio.StreamReader(loop=self.loop)
        grip = b"A" * 40
        ki = KeyInfo(b"s")
        ki.fingerprint = b"B" * 40
        ki.keygrip = grip
        ki.first_uid = b"U" * 980
        srv.keygrip_map[grip] = ki
        with self.assertRaises(AssertionError):
            self.loop.run_until_complete(srv.setkeydesc(grip))


class TestQubesCtapInvariants(unittest.TestCase):
    def test_cbor_duplicate_keys_cannot_bypass_allowlist(self):
        """Verify CBOR duplicate map keys cannot smuggle an unauthorized credential past allow_list filtering."""
        auth_id = b"\x11" * 32
        unauth_id = b"\x22" * 32
        auth_hash = util.qrexec_arg(auth_id)

        def raw_get_assertion_dup_allowlist(first_id: bytes, second_id: bytes) -> bytes:
            m = (
                b"\xa4"
                + cbor.encode(1) + cbor.encode("example.com")
                + cbor.encode(2) + cbor.encode(b"\x00" * 32)
                + cbor.encode(3) + cbor.encode([{"type": "public-key", "id": first_id}])
                + cbor.encode(3) + cbor.encode([{"type": "public-key", "id": second_id}])
            )
            return b"\x02" + m

        req1 = protocol.RequestWrapper.from_bytes(
            raw_get_assertion_dup_allowlist(unauth_id, auth_id),
            expected_type=(ctap1.Authenticate, ctap2.GetAssertion),
            credential_id_hash=auth_hash,
        )
        self.assertIsInstance(req1.data, ctap2.GetAssertion)
        self.assertEqual([c["id"] for c in req1.data.allow_list], [auth_id])
        self.assertNotIn(unauth_id, bytes(req1))

        req2 = protocol.RequestWrapper.from_bytes(
            raw_get_assertion_dup_allowlist(auth_id, unauth_id),
            expected_type=(ctap1.Authenticate, ctap2.GetAssertion),
            credential_id_hash=auth_hash,
        )
        self.assertIsInstance(req2.data, protocol.InvalidRequest)

    def test_cbor_duplicate_descriptor_id_keys_collapsed(self):
        """Verify duplicate id keys inside a single PublicKeyCredentialDescriptor cannot diverge."""
        auth_id = b"\x11" * 32
        unauth_id = b"\x22" * 32
        auth_hash = util.qrexec_arg(auth_id)

        desc = (
            b"\xa3"
            + cbor.encode("type") + cbor.encode("public-key")
            + cbor.encode("id") + cbor.encode(auth_id)
            + cbor.encode("id") + cbor.encode(unauth_id)
        )
        payload = (
            b"\x02\xa3"
            + cbor.encode(1) + cbor.encode("example.com")
            + cbor.encode(2) + cbor.encode(b"\x00" * 32)
            + cbor.encode(3) + b"\x81" + desc
        )
        req = protocol.RequestWrapper.from_bytes(
            payload,
            expected_type=(ctap1.Authenticate, ctap2.GetAssertion),
            credential_id_hash=auth_hash,
        )
        self.assertIsInstance(req.data, protocol.InvalidRequest)

    def test_cbor_indefinite_length_and_trailing_bytes_rejected(self):
        auth_id = b"\x11" * 32
        auth_hash = util.qrexec_arg(auth_id)
        valid = b"\x02" + cbor.encode({
            1: "example.com",
            2: b"\x00" * 32,
            3: [{"type": "public-key", "id": auth_id}],
        })
        for bad in [
            valid + b"\x00",
            b"\x02\xbf" + cbor.encode(1) + cbor.encode("example.com") + b"\xff",
            b"\x02" + cbor.encode({1: "example.com", 2: b"\x00" * 32}),
            b"\x02" + cbor.encode({1: "example.com", 2: b"\x00" * 32, 3: []}),
        ]:
            req = protocol.RequestWrapper.from_bytes(
                bad,
                expected_type=(ctap1.Authenticate, ctap2.GetAssertion),
                credential_id_hash=auth_hash,
            )
            self.assertIsInstance(req.data, protocol.InvalidRequest)

    def test_qsb120_cross_service_command_enforcement(self):
        """Verify post-QSB-120: each qrexec service rejects commands of other CTAP types."""
        auth_id = b"\x11" * 32
        get_assertion_bytes = b"\x02" + cbor.encode({
            1: "example.com",
            2: b"\x00" * 32,
            3: [{"type": "public-key", "id": auth_id}],
        })
        for mod in (qctap_get_info, qctap_client_pin, qctap_make_credential):
            seen = []

            async def fake_mux(req):
                seen.append(req)
                return protocol.CborResponseWrapper(CtapError(1))

            with mocked_stdio(get_assertion_bytes):
                mod.main(mux=fake_mux)
            self.assertEqual(len(seen), 1)
            self.assertIsInstance(seen[0].data, protocol.InvalidRequest)

    def test_client_pin_allows_set_pin_change_pin_and_key_mismatch(self):
        """Verify qctap_client_pin forwards SET_PIN (0x03) and CHANGE_PIN (0x04), plus CBOR key 7/8 vs 9/10 bug."""
        fake_key_agreement = {1: 2, 3: -25, -1: 1, -2: b"\x01" * 32, -3: b"\x02" * 32}

        for sub_cmd in (int(ClientPin.CMD.SET_PIN), int(ClientPin.CMD.CHANGE_PIN)):
            raw_req = b"\x06" + cbor.encode(ctap_args(
                1,
                sub_cmd,
                fake_key_agreement,
                b"\xaa" * 16,
                b"\xbb" * 64,
                b"\xcc" * 16 if sub_cmd == int(ClientPin.CMD.CHANGE_PIN) else None,
            ))
            forwarded = []

            async def fake_mux(req):
                forwarded.append(req)

            with mocked_stdio(raw_req):
                qctap_client_pin.main(mux=fake_mux)

            self.assertEqual(len(forwarded), 1)
            self.assertIsInstance(forwarded[0].data, ctap2.ClientPIN)
            self.assertEqual(forwarded[0].data.sub_cmd, sub_cmd)
            self.assertEqual(forwarded[0].data.new_pin_enc, b"\xbb" * 64)

        # Standard CTAP 2.1 request uses CBOR keys 9 (permissions) and 10 (rpId):
        std_ctap21_req = b"\x06" + cbor.encode(ctap_args(
            2,
            int(ClientPin.CMD.GET_TOKEN_USING_PIN),
            fake_key_agreement,
            None,
            None,
            b"\xcc" * 32,
            None,
            None,
            0x02,
            "example.com",
        ))
        parsed_std = protocol.RequestWrapper.from_bytes(std_ctap21_req, expected_type=ctap2.ClientPIN)
        # Bug: ClientPIN.from_dict looks at keys 7 and 8, silently dropping CTAP 2.1 keys 9 and 10!
        self.assertIsNone(parsed_std.data.permissions)
        self.assertIsNone(parsed_std.data.permissions_rpid)

        # Conversely, non-standard keys 7 and 8 over qrexec ARE populated into permissions (e.g. 0x3F admin flags)
        # and then re-emitted at CTAP 2.1 keys 9 and 10 by ClientPIN.execute()!
        crafted_qrexec_req = b"\x06" + cbor.encode({
            1: 2,
            2: int(ClientPin.CMD.GET_TOKEN_USING_PIN),
            3: fake_key_agreement,
            6: b"\xcc" * 32,
            7: 0x3F,
            8: "example.com",
        })
        parsed_crafted = protocol.RequestWrapper.from_bytes(crafted_qrexec_req, expected_type=ctap2.ClientPIN)
        self.assertEqual(parsed_crafted.data.permissions, 0x3F)
        self.assertEqual(parsed_crafted.data.permissions_rpid, "example.com")

    def test_modify_info_raw_ok_bypass_and_keyerror(self):
        """Verify _modify_info fails to strip 0x06 from wire bytes due to _raw_ok, and crashes if 0x06 absent."""
        dev = qctap_proxy.CTAPHIDQrexecDevice("sys-usb", name="test")

        raw_info = get_response_bytes("GetInfo")
        wrapped = protocol.CborResponseWrapper.from_bytes(raw_info, expected_type=ctap2.Info)
        self.assertTrue(wrapped.is_ok)
        self.assertEqual(wrapped.data.pin_uv_protocols, [1])

        dev._modify_info(wrapped)
        self.assertIsNone(wrapped.data.pin_uv_protocols)
        wire_decoded = cbor.decode(bytes(wrapped)[1:])
        self.assertIn(0x06, wire_decoded)
        self.assertEqual(wire_decoded[0x06], [1])

        info_no_pin = b"\x00" + cbor.encode({
            0x01: ["U2F_V2", "FIDO_2_0"],
            0x03: b"\x00" * 16,
        })
        wrapped_no_pin = protocol.CborResponseWrapper.from_bytes(info_no_pin, expected_type=ctap2.Info)
        with self.assertRaises(KeyError):
            dev._modify_info(wrapped_no_pin)

    def test_ctap1_and_ctap2_both_disabled_elif_bug(self):
        """Verify protocol.py:426 elif bug: when both ctap1-disable and ctap2-disable exist, CTAP2 stays enabled."""
        with mock.patch.object(pathlib.Path, "exists", return_value=True):
            req = protocol.RequestWrapper.from_bytes(b"\x04", expected_type=ctap2.GetInfo)
            self.assertIsInstance(req.data, ctap2.GetInfo)

    def test_cbor_response_wrapper_passes_unknown_keys_from_sys_usb(self):
        raw_with_extra = b"\x00" + cbor.encode({
            0x01: ["U2F_V2", "FIDO_2_0"],
            0x03: b"\x00" * 16,
            0x63: "extra-unfiltered-from-sys-usb",
        })
        wrapped = protocol.CborResponseWrapper.from_bytes(raw_with_extra, expected_type=ctap2.Info)
        self.assertTrue(wrapped.is_ok)
        self.assertEqual(bytes(wrapped), raw_with_extra)


if __name__ == "__main__":
    unittest.main()
