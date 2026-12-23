import asyncio, sys

sys.path.insert(0, "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg2")
import splitgpg2

class CaptureTransport(asyncio.Transport):
    def __init__(self):
        super().__init__()
        self.buf = bytearray()
    def write(self, data):
        self.buf.extend(data)
    def close(self):
        pass
    def is_closing(self):
        return False

class DummyProto(asyncio.StreamReaderProtocol):
    async def _drain_helper(self):
        return None

async def test_sexp(label, sexp_bytes):
    loop = asyncio.get_running_loop()
    cr = asyncio.StreamReader(loop=loop)
    cw = asyncio.StreamWriter(CaptureTransport(), DummyProto(cr, loop=loop), cr, loop)
    ar = asyncio.StreamReader(loop=loop)
    at = CaptureTransport()
    aw = asyncio.StreamWriter(at, DummyProto(ar, loop=loop), ar, loop)

    srv = splitgpg2.GpgServer(cr, cw, "untrusted-client")
    srv.config_loaded = True
    srv.allow_keygen = True
    srv.agent_reader = ar
    srv.agent_writer = aw

    try:
        res = await srv.inquire_command_D_KEYGEN(untrusted_args=sexp_bytes)
        forwarded = bytes(at.buf)
        print(f"[{label}] ACCEPTED res={res} forwarded_to_agent={forwarded!r}")
        return True, forwarded
    except splitgpg2.Filtered as e:
        print(f"[{label}] REJECTED Filtered({e.gpg_message!r}) forwarded_len={len(at.buf)}")
        return False, b""

async def main():
    ok_ctrl, _ = await test_sexp("control_NIST_P192_comp", b"(6:genkey(3:ecc(5:curve10:NIST P-192)(5:flags4:comp)))")
    ok_p192, fwd1 = await test_sexp("bypass_NIST_P192_nocomp", b"(6:genkey(3:ecc(5:curve10:NIST P-192)(5:flags6:nocomp)))")
    ok_arb, fwd2 = await test_sexp("bypass_ARBITRARY_CURVE_nocomp", b"(6:genkey(3:ecc(5:curve19:EVIL_UNLISTED_CURVE)(5:flags6:nocomp)))")
    ok_ed, fwd3 = await test_sexp("bypass_Ed25519_nocomp", b"(6:genkey(3:ecc(5:curve7:Ed25519)(5:flags6:nocomp)))")

    assert not ok_ctrl
    assert ok_p192 and b"NIST P-192" in fwd1
    assert ok_arb and b"EVIL_UNLISTED_CURVE" in fwd2
    assert ok_ed and b"Ed25519" in fwd3 and b"nocomp" in fwd3
    print("VERDICT_0170_02: REPRODUCED (flags==[b'nocomp'] bypassed elliptic-curve allowlist and forwarded NIST P-192, unlisted curve, and uncompressed Ed25519 verbatim to agent_writer)")

asyncio.run(main())
