#!/usr/bin/env python3
import sys, os, io, time, signal, asyncio, logging, pathlib, tempfile, importlib.machinery, importlib.util, unittest.mock

def test_tree(label, qrexec_root):
    sys.path.insert(0, qrexec_root)
    import qrexec.client
    import qrexec.server
    from qrexec.tools import qrexec_policy_exec
    from qrexec.policy import parser

    async def test_11a():
        with tempfile.TemporaryDirectory() as td:
            burst = os.path.join(td, "qrexec_client_burst.py")
            with open(burst, "w") as f:
                f.write("#!/usr/bin/env python3\nimport sys\nsys.stdin.read()\nsys.stdout.buffer.write(b'allow:target-vm\\n' + b'A'*(16*1024*1024))\n")
            os.chmod(burst, 0o755)

            hang = os.path.join(td, "qrexec_client_hang.py")
            pidfile = os.path.join(td, "hang.pid")
            with open(hang, "w") as f:
                f.write(f"#!/usr/bin/env python3\nimport os, time\nwith open({pidfile!r}, 'w') as fh:\n    fh.write(str(os.getpid()))\n    fh.flush()\ntime.sleep(30)\n")
            os.chmod(hang, 0o755)

            with unittest.mock.patch.object(qrexec.client, "IN_DOM0", True), \
                 unittest.mock.patch.object(qrexec.client, "QREXEC_CLIENT_DOM0", burst):
                resp = await qrexec.server.call_socket_service("sys-gui", "policy.Ask", "dom0", {"source": "a", "service": "s", "targets": ["target-vm"]})
                print(f"[{label}] 11a call_socket_service(guivm='sys-gui', 'policy.Ask') buffered unbounded bytes={len(resp)}")
                assert len(resp) > 16 * 1024 * 1024

                await qrexec_policy_exec.notify("sys-gui", {"resolution": "deny", "source": "a", "service": "s", "target": "b"})
                print(f"[{label}] 11a notify(guivm='sys-gui') completed after buffering 16 MiB without size cap")

            with unittest.mock.patch.object(qrexec.client, "IN_DOM0", True), \
                 unittest.mock.patch.object(qrexec.client, "QREXEC_CLIENT_DOM0", hang):
                task = asyncio.create_task(qrexec_policy_exec.notify("sys-gui", {"resolution": "deny", "source": "a", "service": "s", "target": "b"}))
                await asyncio.sleep(0.4)
                still_wedged = not task.done()
                print(f"[{label}] 11a notify(guivm='sys-gui') with hanging endpoint at t=0.4s: still_wedged={still_wedged}")
                assert still_wedged is True
                task.cancel()
                try:
                    await task
                except asyncio.CancelledError:
                    pass
                if os.path.exists(pidfile):
                    try:
                        os.kill(int(open(pidfile).read().strip()), signal.SIGKILL)
                    except ProcessLookupError:
                        pass

    asyncio.run(test_11a())

    with tempfile.TemporaryDirectory() as td:
        td_path = pathlib.Path(td)
        pol_file = td_path / "60-registered-arguments.policy"
        log_file = td_path / "policy-register.log"
        reg_path = pathlib.Path(qrexec_root) / "qubes-rpc-dom0" / "policy.RegisterArgument"

        loader = importlib.machinery.SourceFileLoader("policy_reg_arg", str(reg_path))
        spec = importlib.util.spec_from_loader(loader.name, loader)
        mod = importlib.util.module_from_spec(spec)
        loader.exec_module(mod)

        mod.POLICYPATH = td_path
        mod.POLICY_FILE = pol_file
        orig_basicConfig = logging.basicConfig
        def patched_basicConfig(**_kw):
            return orig_basicConfig(level=logging.WARNING, filename=str(log_file), format="%(asctime)s %(message)s", force=True)

        count = 20
        arg_len = mod.MAX_ARGUMENT_LEN
        t0 = time.monotonic()
        for i in range(count):
            prefix = f"k{i:04d}-"
            payload = (prefix + "a" * (arg_len - len(prefix))).encode("ascii")
            assert len(payload) == arg_len
            env_patch = {
                "QREXEC_REMOTE_DOMAIN": "sys-usb",
                "QREXEC_REQUESTED_TARGET": "work",
                "QREXEC_SERVICE_ARGUMENT": "u2f.Authenticate",
            }
            fake_stdin = type("S", (), {"buffer": io.BytesIO(payload)})()
            with unittest.mock.patch.dict(os.environ, env_patch):
                with unittest.mock.patch.object(mod.sys, "stdin", fake_stdin):
                    with unittest.mock.patch.object(mod, "FilePolicy", side_effect=lambda: parser.FilePolicy(policy_path=td_path)):
                        with unittest.mock.patch.object(mod.logging, "basicConfig", side_effect=patched_basicConfig):
                            mod.main()
        elapsed_reg = time.monotonic() - t0
        pol_size = pol_file.stat().st_size
        log_size = log_file.stat().st_size

        t1 = time.monotonic()
        fp = parser.FilePolicy(policy_path=td_path)
        elapsed_parse = time.monotonic() - t1

        print(f"[{label}] 11b policy.RegisterArgument x{count} (MAX_ARGUMENT_LEN={arg_len}B): policy_file={pol_size} bytes ({len(fp.rules)} rules), log_file={log_size} bytes, reg_time={elapsed_reg:.3f}s, FilePolicy_reparse={elapsed_parse:.4f}s")
        assert len(fp.rules) == count
        assert pol_size > count * arg_len
        assert log_size > count * arg_len
        print(f"[{label}] PASS: reproduced 11a (unbounded read + no timeout) and 11b (unbounded policy/log growth, MAX_ARGUMENT_LEN={arg_len})")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2])
