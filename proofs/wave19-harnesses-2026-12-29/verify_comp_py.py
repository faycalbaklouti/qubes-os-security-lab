#!/usr/bin/env python3
import asyncio
import fcntl
import importlib.machinery
import importlib.util
import logging
import os
import struct
import sys
import tempfile
from types import SimpleNamespace

REPOS = "./repos"
sys.path.insert(0, os.path.join(REPOS, "qubes-core-qrexec"))
sys.path.insert(0, os.path.join(REPOS, "qubes-core-admin"))

from qrexec.policy import parser as qrexec_parser
from qrexec.tools import qrexec_policy_exec, qrexec_policy_daemon
import qubes.api


class StaticPolicyCache:
    def __init__(self, policy_text: str):
        self._policy = qrexec_parser.StringPolicy(policy=policy_text)

    def get_policy(self):
        return self._policy


def make_system_info():
    work_uuid = "11111111-2222-3333-4444-555555555555"
    sys_gui_uuid = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
    vault_uuid = "99999999-8888-7777-6666-555555555555"
    dom0_uuid = "00000000-0000-0000-0000-000000000000"

    domains = {
        "dom0": {
            "tags": [],
            "type": "AdminVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "power_state": "Running",
            "icon": "dom0",
            "label": "black",
            "guivm": None,
            "uuid": dom0_uuid,
            "name": "dom0",
        },
        "sys-gui": {
            "tags": [],
            "type": "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "power_state": "Running",
            "icon": "appvm-black",
            "label": "black",
            "guivm": "dom0",
            "uuid": sys_gui_uuid,
            "name": "sys-gui",
        },
        "work": {
            "tags": ["guivm-sys-gui"],
            "type": "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "power_state": "Running",
            "icon": "appvm-green",
            "label": "green",
            "guivm": "sys-gui",
            "uuid": work_uuid,
            "name": "work",
        },
        "vault": {
            "tags": ["guivm-sys-gui"],
            "type": "AppVM",
            "template_for_dispvms": False,
            "default_dispvm": None,
            "power_state": "Running",
            "icon": "appvm-black",
            "label": "black",
            "guivm": "sys-gui",
            "uuid": vault_uuid,
            "name": "vault",
        },
    }
    for name, entry in list(domains.items()):
        domains["uuid:" + entry["uuid"]] = entry
    return {"domains": domains}


async def test_p1_w19_3_01_unnormalized_uuid_requested_target():
    sys_info = make_system_info()
    work_uuid_tok = "uuid:11111111-2222-3333-4444-555555555555"
    cache = StaticPolicyCache(
        "admin.vm.Console * sys-gui @tag:guivm-sys-gui allow target=dom0\n"
    )
    log = logging.getLogger("verify_w19_3")

    res_by_name = await qrexec_policy_exec.handle_request(
        source="sys-gui",
        intended_target="work",
        service_and_arg="admin.vm.Console+",
        log=log,
        policy_cache=cache,
        system_info=sys_info,
    )
    res_by_uuid = await qrexec_policy_exec.handle_request(
        source="sys-gui",
        intended_target=work_uuid_tok,
        service_and_arg="admin.vm.Console+",
        log=log,
        policy_cache=cache,
        system_info=sys_info,
    )

    kv_name = dict(line.split("=", 1) for line in res_by_name.splitlines())
    kv_uuid = dict(line.split("=", 1) for line in res_by_uuid.splitlines())
    assert kv_name["result"] == "allow" and kv_uuid["result"] == "allow"
    assert kv_name["target"] == "dom0" and kv_uuid["target"] == "dom0"
    assert kv_name["requested_target"] == "work"
    assert kv_uuid["requested_target"] == work_uuid_tok

    import uuid as uuid_mod

    class MockDomains(dict):
        def __getitem__(self, key):
            if isinstance(key, uuid_mod.UUID):
                for v in self.values():
                    if v.uuid == key:
                        return v
                raise KeyError(key)
            return super().__getitem__(key)

    work_obj = SimpleNamespace(
        name="work",
        uuid=uuid_mod.UUID("11111111-2222-3333-4444-555555555555"),
    )
    domains = MockDomains({"work": work_obj})
    assert qubes.api.decode_vm(b"work", domains) is work_obj
    assert qubes.api.decode_vm(work_uuid_tok.encode("ascii"), domains) is work_obj

    with tempfile.TemporaryDirectory() as tmpdir:
        lock_name = os.path.join(tmpdir, f"{kv_name['requested_target']}.terminal.lock")
        lock_uuid = os.path.join(tmpdir, f"{kv_uuid['requested_target']}.terminal.lock")
        assert lock_name != lock_uuid
        fd1 = os.open(lock_name, os.O_CREAT | os.O_RDWR, 0o600)
        fd2 = os.open(lock_uuid, os.O_CREAT | os.O_RDWR, 0o600)
        try:
            fcntl.flock(fd1, fcntl.LOCK_EX | fcntl.LOCK_NB)
            fd1_dup = os.open(lock_name, os.O_CREAT | os.O_RDWR, 0o600)
            try:
                blocked = False
                try:
                    fcntl.flock(fd1_dup, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    blocked = True
                assert blocked, "same-name flock must block"
            finally:
                os.close(fd1_dup)
            fcntl.flock(fd2, fcntl.LOCK_EX | fcntl.LOCK_NB)
        finally:
            os.close(fd1)
            os.close(fd2)

    print("[PASS] P1 (W19-3-01): AllowResolution.execute() leaves requested_target=uuid:<uuid> unnormalized, bypassing admin.vm.Console exclusive flock while decode_vm() resolves same VM")


async def test_p2_w19_3_02_clipboard_paste_arg_policy_mismatch():
    sys_info = make_system_info()
    log = logging.getLogger("verify_w19_3")

    policy_user_plus_deny = StaticPolicyCache(
        "qubes.ClipboardPaste + work vault deny\n"
        "qubes.ClipboardPaste * @adminvm @anyvm ask\n"
        "qubes.ClipboardPaste * @anyvm @anyvm ask\n"
    )
    r43_res = await qrexec_policy_exec.handle_request(
        source="work",
        intended_target="vault",
        service_and_arg="qubes.ClipboardPaste",
        assume_yes_for_ask=True,
        just_evaluate=True,
        log=log,
        policy_cache=policy_user_plus_deny,
        system_info=sys_info,
    )
    r44_res = await qrexec_policy_exec.handle_request(
        source="work",
        intended_target="vault",
        service_and_arg="qubes.ClipboardPaste+text",
        assume_yes_for_ask=True,
        just_evaluate=True,
        log=log,
        policy_cache=policy_user_plus_deny,
        system_info=sys_info,
    )
    assert r43_res == "result=deny"
    assert r44_res == "result=allow"

    policy_sys_gui = StaticPolicyCache(
        "qubes.ClipboardPaste + sys-gui @tag:guivm-sys-gui allow\n"
        "qubes.ClipboardPaste * @anyvm @anyvm deny\n"
    )
    sys_gui_r43 = await qrexec_policy_exec.handle_request(
        source="sys-gui",
        intended_target="work",
        service_and_arg="qubes.ClipboardPaste",
        assume_yes_for_ask=True,
        just_evaluate=True,
        log=log,
        policy_cache=policy_sys_gui,
        system_info=sys_info,
    )
    sys_gui_r44 = await qrexec_policy_exec.handle_request(
        source="sys-gui",
        intended_target="work",
        service_and_arg="qubes.ClipboardPaste+text",
        assume_yes_for_ask=True,
        just_evaluate=True,
        log=log,
        policy_cache=policy_sys_gui,
        system_info=sys_info,
    )
    assert sys_gui_r43 == "result=allow"
    assert sys_gui_r44 == "result=deny"
    print("[PASS] P2 (W19-3-02): Protocol 1.9 qubes.ClipboardPaste+text/+image mismatches explicit '+' deny rules and sys-gui template-gui.jinja line 21")


def test_p3_w19_3_07_icon_sender_mask_and_truncated_net_wm_icon():
    icon_sender_path = os.path.join(
        REPOS, "qubes-gui-agent-linux/window-icon-updater/icon-sender"
    )
    try:
        import xcffib
        _ = xcffib
    except ImportError:
        xcffib_stub = SimpleNamespace(
            connect=lambda: None,
            xproto=SimpleNamespace(
                CW=SimpleNamespace(EventMask=1),
                EventMask=SimpleNamespace(PropertyChange=1, SubstructureNotify=2),
                Atom=SimpleNamespace(CARDINAL=6, WM_HINTS=35),
                GetPropertyType=SimpleNamespace(Any=0),
                ImageFormat=SimpleNamespace(ZPixmap=2),
                BadWindow=Exception,
                WindowError=Exception,
                AccessError=Exception,
                DrawableError=Exception,
                CreateNotifyEvent=type("CreateNotifyEvent", (), {}),
                MapNotifyEvent=type("MapNotifyEvent", (), {}),
                PropertyNotifyEvent=type("PropertyNotifyEvent", (), {}),
            ),
        )
        sys.modules["xcffib"] = xcffib_stub
        sys.modules["xcffib.xproto"] = xcffib_stub.xproto

    loader = importlib.machinery.SourceFileLoader("icon_sender_mod", icon_sender_path)
    spec = importlib.util.spec_from_loader("icon_sender_mod", loader)
    icon_sender = importlib.util.module_from_spec(spec)
    loader.exec_module(icon_sender)

    class MockCookie:
        def __init__(self, val):
            self._val = val

        def reply(self):
            return self._val

    class MockCoreLegacy:
        def GetProperty(self, delete, w, prop, typ, offset, length):
            if prop == 999:
                return MockCookie(SimpleNamespace(format=0))
            flags = (1 << 2) | (1 << 5)
            atoms = [flags, 0, 0, 101, 0, 0, 0, 102, 0]
            return MockCookie(
                SimpleNamespace(
                    value_len=len(atoms),
                    value=SimpleNamespace(to_atoms=lambda: atoms),
                )
            )

        def GetGeometry(self, drawable):
            depth = 24 if drawable == 101 else 1
            return MockCookie(SimpleNamespace(depth=depth, width=16, height=32))

        def GetImage(self, fmt, drawable, x, y, w, h, mask):
            if drawable == 101:
                raw = b"\x11\x22\x33\x00" * (w * h)
            else:
                raw = b"\xff\xff\x00\x00" * h
            return MockCookie(SimpleNamespace(data=SimpleNamespace(raw=raw)))

    ret = object.__new__(icon_sender.IconRetriever)
    ret.atom_net_wm_icon = 999
    ret.conn = SimpleNamespace(core=MockCoreLegacy())

    got_index_error = False
    try:
        ret.get_icons(0x2001)
    except IndexError:
        got_index_error = True
    assert got_index_error, "16x32 legacy icon mask must hit IndexError on x + y * height"

    truncated_words = [64, 64, 0xFF112233, 0xFF445566, 0xFF778899, 0xFFAABBCC]
    raw_buf = struct.pack(f"{len(truncated_words)}I", *truncated_words)

    class MockCoreNetWmIcon:
        def GetProperty(self, delete, w, prop, typ, offset, length):
            return MockCookie(
                SimpleNamespace(
                    format=32,
                    bytes_after=0,
                    value_len=len(truncated_words),
                    value=SimpleNamespace(buf=lambda: raw_buf),
                )
            )

    ret2 = object.__new__(icon_sender.IconRetriever)
    ret2.atom_net_wm_icon = 999
    ret2.conn = SimpleNamespace(core=MockCoreNetWmIcon())
    payload = ret2.describe_icon(0x3001)
    lines = payload.split(b"\n", 2)
    assert lines[0] == b"12289"
    assert lines[1] == b"64 64"
    assert len(lines[2]) == 16
    print("[PASS] P3 (W19-3-07): icon-sender non-square 1-bit mask hits IndexError and truncated _NET_WM_ICON emits short 16/16384-byte frame")


async def test_p4_w19_3_clean_03_eval_simple_wire_framing():
    cache = StaticPolicyCache("qubes.ClipboardPaste * @anyvm @anyvm ask\n")
    log = logging.getLogger("verify_w19_3")
    sys_info = make_system_info()

    orig_gsi = qrexec_policy_daemon.get_system_info
    qrexec_policy_daemon.get_system_info = lambda: sys_info
    try:
        reader = asyncio.StreamReader()
        prelude = b"policy.EvalSimple+qubes.ClipboardPaste+text dom0 keyword adminvm\0"
        body = b"work\0vault"
        reader.feed_data(prelude + body)
        reader.feed_eof()

        captured = bytearray()

        class MemWriter:
            def write(self, data):
                captured.extend(data)

            async def drain(self):
                pass

            def close(self):
                pass

        await qrexec_policy_daemon.handle_qrexec_connection(
            reader,
            MemWriter(),
            log=log,
            policy_cache=cache,
            check_gui=False,
            service_name=b"policy.EvalSimple",
        )
        assert bytes(captured) == b"result=allow\n"
    finally:
        qrexec_policy_daemon.get_system_info = orig_gsi
    print("[PASS] P4 (W19-3-CLEAN-03): evaluate_clipboard_policy_dom0 <-> qrexec_policy_daemon wire framing verified")


async def main():
    await test_p1_w19_3_01_unnormalized_uuid_requested_target()
    await test_p2_w19_3_02_clipboard_paste_arg_policy_mismatch()
    test_p3_w19_3_07_icon_sender_mask_and_truncated_net_wm_icon()
    await test_p4_w19_3_clean_03_eval_simple_wire_framing()
    print("ALL PYTHON COMPOSITIONAL INVARIANT TESTS PASSED")


if __name__ == "__main__":
    asyncio.run(main())
