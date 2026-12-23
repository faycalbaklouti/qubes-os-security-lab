#!/usr/bin/env python3
import asyncio
import importlib.machinery
import importlib.util
import os
import struct
import subprocess
import sys
import types

import xcffib
import xcffib.xproto as xproto

WAVE = "<lanes>/qubeswave"
IMGCONV_R44 = f"{WAVE}/trees/r44/qubes-linux-utils/imgconverter"
sys.path.insert(0, IMGCONV_R44)


def start_xvfb() -> tuple[subprocess.Popen, str]:
    r_fd, w_fd = os.pipe()
    os.set_inheritable(w_fd, True)
    proc = subprocess.Popen(
        ["Xvfb", "-displayfd", str(w_fd), "-screen", "0", "640x480x24", "-nolisten", "tcp"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        pass_fds=(w_fd,),
    )
    os.close(w_fd)
    disp_num = b""
    while not disp_num.endswith(b"\n"):
        chunk = os.read(r_fd, 64)
        assert chunk, "Xvfb failed to start"
        disp_num += chunk
    os.close(r_fd)
    return proc, f":{disp_num.decode().strip()}"


class FakeDomains(dict):
    def refresh_cache(self, force: bool = False) -> None:
        pass


def load_icon_receiver_module(branch: str):
    qa_mod = types.ModuleType("qubesadmin")
    qa_mod.__path__ = []
    qa_exc = types.ModuleType("qubesadmin.exc")
    qa_exc.QubesException = Exception
    fake_domains = FakeDomains(
        {
            "untrusted": types.SimpleNamespace(label=types.SimpleNamespace(color="0xcc0000")),
            "work": types.SimpleNamespace(label=types.SimpleNamespace(color="0x0000cc")),
        }
    )
    qa_mod.Qubes = lambda: types.SimpleNamespace(domains=fake_domains)
    qa_mod.exc = qa_exc
    sys.modules["qubesadmin"] = qa_mod
    sys.modules["qubesadmin.exc"] = qa_exc

    path = f"{WAVE}/trees/{branch}/qubes-gui-daemon/window-icon-updater/icon-receiver"
    loader = importlib.machinery.SourceFileLoader(f"icon_receiver_{branch}", path)
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class MemoryWriter:
    def close(self) -> None:
        pass

    async def wait_closed(self) -> None:
        pass


def create_mapped_qubes_window(display: str, vmname: str, remote_id: int) -> tuple[xcffib.Connection, int]:
    c = xcffib.connect(display=display)
    setup = c.get_setup()
    root = setup.roots[0].root
    wid = c.generate_id()
    c.core.CreateWindow(
        setup.roots[0].root_depth,
        wid,
        root,
        0,
        0,
        32,
        32,
        0,
        xproto.WindowClass.InputOutput,
        setup.roots[0].root_visual,
        0,
        [],
    )
    atom_vmname = c.core.InternAtom(False, len("_QUBES_VMNAME"), "_QUBES_VMNAME").reply().atom
    atom_remid = c.core.InternAtom(False, len("_QUBES_VMWINDOWID"), "_QUBES_VMWINDOWID").reply().atom
    atom_clist = c.core.InternAtom(False, len("_NET_CLIENT_LIST"), "_NET_CLIENT_LIST").reply().atom

    vm_bytes = vmname.encode()
    c.core.ChangeProperty(
        xproto.PropMode.Replace, wid, atom_vmname, xproto.Atom.STRING, 8, len(vm_bytes), vm_bytes
    )
    c.core.ChangeProperty(
        xproto.PropMode.Replace, wid, atom_remid, xproto.Atom.WINDOW, 32, 1, struct.pack("=I", remote_id)
    )
    c.core.ChangeProperty(
        xproto.PropMode.Replace, root, atom_clist, xproto.Atom.WINDOW, 32, 1, struct.pack("=I", wid)
    )
    c.flush()
    return c, wid


async def feed_client_stream(rcvd, domain: str, remote_wid: int, w: int, h: int) -> None:
    reader = asyncio.StreamReader()
    hdr = f"qubes.WindowIconUpdater {domain} dom0\0".encode()
    img_hdr = f"{remote_wid}\n{w} {h}\n".encode()
    reader.feed_data(hdr + img_hdr)
    row = b"\x10\x20\x30\xff" * w
    for _ in range(h):
        reader.feed_data(row)
    reader.feed_eof()
    await rcvd.handle_client(reader, MemoryWriter())


def run_branch(branch: str, display: str) -> None:
    os.environ["DISPLAY"] = display
    mod = load_icon_receiver_module(branch)

    helper_conn, local_wid = create_mapped_qubes_window(display, "untrusted", 0x1001)
    try:
        rcvd = mod.IconReceiver()
        max_req_units = rcvd.conn.get_maximum_request_length()

        asyncio.run(feed_client_stream(rcvd, "untrusted", 0x1001, 32, 32))
        icon_reply = helper_conn.core.GetProperty(
            False, local_wid, rcvd.atom_net_wm_icon, xproto.Atom.CARDINAL, 0, 2000
        ).reply()
        print(
            f"[{branch.upper()}_CONTROL_32x32] max_req_units={max_req_units} "
            f"icon_cardinals_set={icon_reply.value_len} conn_has_error={rcvd.conn.has_error()}"
        )
        assert icon_reply.value_len == 32 * 32 + 2 and rcvd.conn.has_error() == 0

        rcvd.cache_icon(("work", 0x9999), b"\x01\x00\x00\x00\x01\x00\x00\x00\xff\xff\xff\xff")
        assert any(k[0] == "work" for k, _ in rcvd.icon_cache)
        for fake_id in range(0xDEAD1, 0xDEAD6):
            asyncio.run(feed_client_stream(rcvd, "untrusted", fake_id, 1, 1))
        work_present = any(k[0] == "work" for k, _ in rcvd.icon_cache)
        print(
            f"[{branch.upper()}_Q43_D_0011_04_CACHE_EVICTION] cache_len={len(rcvd.icon_cache)} "
            f"victim_work_icon_still_cached={work_present}"
        )
        assert len(rcvd.icon_cache) == 5 and not work_present

        rcvd.handle_pending_events()
        orig_refresh = rcvd.refresh_windows_mapping
        refresh_calls = [0]

        def counted_refresh() -> None:
            refresh_calls[0] += 1
            orig_refresh()

        rcvd.refresh_windows_mapping = counted_refresh
        setup = helper_conn.get_setup()
        root = setup.roots[0].root
        burst_wids = []
        for _ in range(10):
            bw = helper_conn.generate_id()
            burst_wids.append(bw)
            helper_conn.core.CreateWindow(
                setup.roots[0].root_depth, bw, root, 0, 0, 1, 1, 0,
                xproto.WindowClass.InputOutput, setup.roots[0].root_visual, 0, []
            )
        helper_conn.flush()
        helper_conn.core.GetInputFocus().reply()
        rcvd.handle_pending_events()
        amp_10 = refresh_calls[0]

        rcvd.refresh_windows_mapping = lambda: None
        for _ in range(600):
            bw = helper_conn.generate_id()
            burst_wids.append(bw)
            helper_conn.core.CreateWindow(
                setup.roots[0].root_depth, bw, root, 0, 0, 1, 1, 0,
                xproto.WindowClass.InputOutput, setup.roots[0].root_visual, 0, []
            )
        helper_conn.flush()
        helper_conn.core.GetInputFocus().reply()

        rec_err = False
        try:
            rcvd.handle_pending_events()
        except RecursionError:
            rec_err = True
        print(
            f"[{branch.upper()}_Q43_D_0011_04_MUTUAL_RECURSION] "
            f"refresh_calls_for_10_CreateNotify={amp_10} "
            f"raised_RecursionError_on_CreateNotify_burst={rec_err}"
        )
        assert amp_10 == 50 and rec_err

        for bw in burst_wids:
            helper_conn.core.DestroyWindow(bw)
        helper_conn.flush()
        helper_conn.core.GetInputFocus().reply()

        rcvd2 = mod.IconReceiver()
        direct_exc = None
        try:
            asyncio.run(feed_client_stream(rcvd2, "untrusted", 0x1001, 2048, 2048))
        except xcffib.ConnectionException as exc:
            direct_exc = type(exc).__name__
        xcb_err_code = rcvd2.conn.has_error()
        next_exc = direct_exc
        if next_exc is None:
            try:
                rcvd2.handle_pending_events()
            except xcffib.ConnectionException as exc:
                next_exc = type(exc).__name__
        print(
            f"[{branch.upper()}_Q43_D_0011_01_2048x2048_BIGREQ] "
            f"needed_units={2048*2048 + 8} max_req_units={max_req_units} "
            f"direct_exc={direct_exc} xcb_has_error={xcb_err_code}(REQ_LEN_EXCEED=4) "
            f"raised_ConnectionException={next_exc}"
        )
        assert xcb_err_code == 4 and next_exc == "ConnectionException"
        rcvd.conn.disconnect()
    finally:
        helper_conn.core.DestroyWindow(local_wid)
        helper_conn.flush()
        helper_conn.disconnect()


def main() -> None:
    xvfb_proc, display = start_xvfb()
    try:
        for br in ("r44", "r43"):
            run_branch(br, display)
    finally:
        xvfb_proc.terminate()
        xvfb_proc.wait(timeout=5)


if __name__ == "__main__":
    main()
