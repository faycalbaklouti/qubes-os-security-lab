import sys, os, asyncio, subprocess, tempfile, struct, types, threading, time, importlib.machinery, importlib.util

def start_xvfb():
    r_fd, w_fd = os.pipe()
    proc = subprocess.Popen(
        ["Xvfb", "-displayfd", str(w_fd), "-screen", "0", "800x600x24", "-nolisten", "tcp"],
        pass_fds=(w_fd,),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )
    os.close(w_fd)
    data = b""
    while b"\n" not in data:
        chunk = os.read(r_fd, 64)
        if not chunk:
            break
        data += chunk
    os.close(r_fd)
    disp_num = data.decode().strip()
    if not disp_num:
        proc.kill()
        raise RuntimeError(f"Xvfb failed: {proc.stderr.read().decode()}")
    return proc, f":{disp_num}"

def run_tree(rel):
    img_path = f"<lanes>/qubeswave/trees/{rel}/qubes-linux-utils/imgconverter"
    ir_path = f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon/window-icon-updater/icon-receiver"
    sys.path.insert(0, img_path)

    xvfb_proc, display = start_xvfb()
    os.environ["DISPLAY"] = display
    try:
        import xcffib
        from xcffib import xproto

        qa_mod = types.ModuleType("qubesadmin")
        qa_mod.__path__ = []
        class _Label:
            def __init__(self, c): self.color = c
        class _Dom:
            def __init__(self, c): self.label = _Label(c)
        class _Qubes:
            def __init__(self):
                self.domains = {"attacker": _Dom("0xff0000"), "victim": _Dom("0x00ff00")}
        qa_mod.Qubes = _Qubes
        qa_exc = types.ModuleType("qubesadmin.exc")
        qa_exc.QubesException = Exception
        sys.modules["qubesadmin"] = qa_mod
        sys.modules["qubesadmin.exc"] = qa_exc

        loader = importlib.machinery.SourceFileLoader("icon_receiver_mod", ir_path)
        spec = importlib.util.spec_from_loader("icon_receiver_mod", loader)
        ir_mod = importlib.util.module_from_spec(spec)
        loader.exec_module(ir_mod)

        xclient = xcffib.connect(display)
        setup = xclient.get_setup()
        root = setup.roots[0].root
        visual = setup.roots[0].root_visual

        def intern(name):
            return xclient.core.InternAtom(False, len(name), name).reply().atom

        atom_vmname = intern("_QUBES_VMNAME")
        atom_winid = intern("_QUBES_VMWINDOWID")

        def create_qube_window(parent, vmname, remote_id):
            wid = xclient.generate_id()
            xclient.core.CreateWindow(
                setup.roots[0].root_depth, wid, parent, 0, 0, 50, 50, 0,
                xproto.WindowClass.InputOutput, visual, 0, []
            )
            xclient.core.ChangeProperty(
                xproto.PropMode.Replace, wid, atom_vmname, xproto.Atom.STRING, 8,
                len(vmname), vmname.encode("ascii")
            )
            xclient.core.ChangeProperty(
                xproto.PropMode.Replace, wid, atom_winid, xproto.Atom.WINDOW, 32,
                1, struct.pack("=I", remote_id)
            )
            xclient.core.MapWindow(wid)
            xclient.flush()
            return wid

        atk_wid = create_qube_window(root, "attacker", 1001)
        vic_wid = create_qube_window(root, "victim", 2002)
        xclient.core.GetInputFocus().reply()

        async def scenario():
            rcvd = ir_mod.IconReceiver()
            rcvd.get_color = lambda dom: "0xff0000" if dom == "attacker" else "0x00ff00"

            loop_exc = []
            def exc_handler(loop, ctx):
                e = ctx.get("exception")
                loop_exc.append(f"{type(e).__name__}: {e}" if e else ctx.get("message"))
            loop = asyncio.get_running_loop()
            loop.set_exception_handler(exc_handler)

            with tempfile.TemporaryDirectory() as td:
                sock_path = os.path.join(td, "icon-receiver.sock")
                ev_task = asyncio.create_task(rcvd.handle_events())
                server = await asyncio.start_unix_server(rcvd.handle_client, sock_path)

                atk_r, atk_w = await asyncio.open_unix_connection(sock_path)
                vic_r, vic_w = await asyncio.open_unix_connection(sock_path)
                atk_w.write(b"qubes.WindowIconUpdater attacker\x00")
                vic_w.write(b"qubes.WindowIconUpdater victim\x00")
                await atk_w.drain()
                await vic_w.drain()
                await asyncio.sleep(0.05)

                frame_1x1 = b"1 1\n" + (b"\xff\x00\x00\xff")
                atk_w.write(b"1001\n" + frame_1x1)
                vic_w.write(b"2002\n" + frame_1x1)
                await atk_w.drain()
                await vic_w.drain()
                await asyncio.sleep(0.05)
                print(
                    f"BASELINE: mapped_attacker={('attacker', 1001) in rcvd.remote2local_window_map} "
                    f"mapped_victim={('victim', 2002) in rcvd.remote2local_window_map} "
                    f"loop_exc={loop_exc}"
                )

                bad_icon = struct.pack("II", 1, 1) + b"\xff\x00\x00\xff"
                xclient.core.DestroyWindow(atk_wid)
                xclient.core.GetInputFocus().reply()
                for _ in range(60):
                    rcvd.set_icon_for_window(atk_wid, bad_icon)
                time.sleep(0.02)
                await asyncio.sleep(0.1)
                exc_before_vic = len(loop_exc)
                print(f"TEST_A_60_CHANGEPROP_ON_DEAD_WIN: add_reader_WindowErrors={exc_before_vic} (remaining stranded in libxcb queue!)")

                vic_w.write(b"2002\n" + frame_1x1)
                await vic_w.drain()
                await asyncio.sleep(0.1)
                try:
                    eof_check = await asyncio.wait_for(vic_r.read(1), timeout=0.2)
                    vic_closed = (eof_check == b"")
                except asyncio.TimeoutError:
                    vic_closed = False
                print(
                    f"TEST_A_VICTIM_AFTER_BURST: victim_disconnected={vic_closed} "
                    f"total_WindowErrors={len(loop_exc)} sample={loop_exc[:3]}"
                )

                drained = 0
                while True:
                    try:
                        ev = rcvd.conn.poll_for_event()
                        if ev is None:
                            break
                    except xproto.WindowError:
                        drained += 1
                print(f"TEST_A_STRANDED_ERRORS_STILL_IN_LIBXCB_QUEUE_AFTER_VICTIM_DEATH: {drained}")

                loop_exc.clear()
                vic_r2, vic_w2 = await asyncio.open_unix_connection(sock_path)
                vic_w2.write(b"qubes.WindowIconUpdater victim\x00")
                await vic_w2.drain()
                await asyncio.sleep(0.05)

                xc2 = xcffib.connect(display)
                race_hits = 0
                vic2_disconnected = False
                for i in range(1, 31):
                    rid = 3000 + i
                    w_i = create_qube_window(root, "attacker", rid)
                    xclient.core.GetInputFocus().reply()
                    atk_w.write(f"{rid}\n".encode() + frame_1x1)
                    await atk_w.drain()
                    await asyncio.sleep(0.02)
                    def _destroy_now(wid=w_i, delay=0.0002 * (i % 5)):
                        if delay:
                            time.sleep(delay)
                        xc2.core.DestroyWindow(wid)
                        xc2.flush()
                    t = threading.Thread(target=_destroy_now)
                    t.start()
                    atk_w.write((f"{rid}\n".encode() + frame_1x1) * 40)
                    await atk_w.drain()
                    t.join()
                    await asyncio.sleep(0.08)
                    if loop_exc:
                        race_hits += 1
                        vic_w2.write(b"2002\n" + frame_1x1)
                        await vic_w2.drain()
                        await asyncio.sleep(0.08)
                        try:
                            e2 = await asyncio.wait_for(vic_r2.read(1), timeout=0.1)
                            if e2 == b"":
                                vic2_disconnected = True
                                break
                        except asyncio.TimeoutError:
                            pass

                print(
                    f"TEST_B_PURE_SOCKET_RACE (up to 30 attempts): race_hits={race_hits} "
                    f"vic2_disconnected={vic2_disconnected} excs={loop_exc[:5]}"
                )

                xc2.disconnect()
                atk_w.close()
                vic_w.close()
                vic_w2.close()
                server.close()
                await server.wait_closed()
                ev_task.cancel()

        asyncio.run(scenario())
        xclient.disconnect()
    finally:
        xvfb_proc.terminate()
        try:
            xvfb_proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            xvfb_proc.kill()

if __name__ == "__main__":
    if len(sys.argv) == 2:
        run_tree(sys.argv[1])
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
