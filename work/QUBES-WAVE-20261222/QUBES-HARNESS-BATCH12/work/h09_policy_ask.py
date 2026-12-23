#!/usr/bin/env python3
import asyncio
import logging
import os
import pathlib
import sys
import tempfile
from unittest import mock

TREES = "<lanes>/qubeswave/trees"


class ListHandler(logging.Handler):
    def __init__(self):
        super().__init__()
        self.messages = []

    def emit(self, record):
        self.messages.append(record.getMessage())


async def run_daemon_roundtrip(qpd, policy_cache, req_bytes: bytes, log):
    server_err = None

    async def client_cb(reader, writer):
        nonlocal server_err
        try:
            await qpd.handle_client_connection(log, policy_cache, reader, writer)
        except Exception as e:
            server_err = e

    with tempfile.TemporaryDirectory(prefix="h09_sock_") as td:
        sock = os.path.join(td, "policy.sock")
        srv = await asyncio.start_unix_server(client_cb, path=sock)
        try:
            r, w = await asyncio.open_unix_connection(sock)
            w.write(req_bytes)
            await w.drain()
            resp = await r.read()
            w.close()
            await w.wait_closed()
            await asyncio.sleep(0.02)
        finally:
            srv.close()
            await srv.wait_closed()
    return resp, server_err


async def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-qrexec"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qrexec" or m.startswith("qrexec."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        import qrexec.client as qclient
        import qrexec.server as qserver
        import qrexec.policy.parser as qparser
        import qrexec.tools.qrexec_policy_exec as qpe
        import qrexec.tools.qrexec_policy_daemon as qpd

        log = logging.getLogger("policy")
        log.handlers.clear()
        log.setLevel(logging.DEBUG)
        lh = ListHandler()
        log.addHandler(lh)

        with tempfile.TemporaryDirectory(prefix=f"h09_{rel}_") as td:
            pdir = pathlib.Path(td) / "policy.d"
            pdir.mkdir()
            (pdir / "90-test.policy").write_text(
                "test.Ask * @anyvm @anyvm ask\n"
                "test.Deny * @anyvm @anyvm deny notify=yes\n"
            )

            class FakeCache:
                def get_policy(self):
                    return qparser.FilePolicy(policy_path=pdir)

            sys_info = {
                "domains": {
                    "dom0": {"type": "AdminVM", "tags": [], "guivm": None, "icon": "adminvm-black", "uuid": "00000000-0000-0000-0000-000000000000", "template_for_dispvms": False, "default_dispvm": None},
                    "sys-gui": {"type": "StandaloneVM", "tags": [], "guivm": None, "icon": "standalonevm-red", "uuid": "11111111-1111-1111-1111-111111111111", "template_for_dispvms": False, "default_dispvm": None},
                    "work": {"type": "AppVM", "tags": ["guivm-sys-gui"], "guivm": "sys-gui", "icon": "appvm-blue", "uuid": "22222222-2222-2222-2222-222222222222", "template_for_dispvms": False, "default_dispvm": None},
                    "dom0-work": {"type": "AppVM", "tags": ["guivm-dom0"], "guivm": "dom0", "icon": "appvm-green", "uuid": "33333333-3333-3333-3333-333333333333", "template_for_dispvms": False, "default_dispvm": None},
                    "vault": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-black", "uuid": "44444444-4444-4444-4444-444444444444", "template_for_dispvms": False, "default_dispvm": None},
                    "relay-vm": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-orange", "uuid": "55555555-5555-5555-5555-555555555555", "template_for_dispvms": False, "default_dispvm": None},
                    "remote-app": {"type": "RemoteVM", "tags": [], "guivm": "sys-gui", "relayvm": "relay-vm", "transport_rpc": "qubes.Remote", "icon": "appvm-purple", "uuid": "66666666-6666-6666-6666-666666666666", "template_for_dispvms": False, "default_dispvm": None},
                }
            }

            def fake_sysinfo():
                return sys_info

            fake_qclient = os.path.join(td, "fake_qrexec_client")
            mode_file = os.path.join(td, "mode")
            with open(fake_qclient, "w") as f:
                f.write(
                    "#!/usr/bin/env python3\n"
                    "import sys\n"
                    f"mode = open({mode_file!r}).read().strip()\n"
                    "if mode == 'nonzero':\n"
                    "    sys.exit(42)\n"
                    "elif mode == 'nonutf8':\n"
                    "    sys.stdout.buffer.write(b'\\xff\\xfe\\x80bad')\n"
                    "    sys.exit(0)\n"
                    "elif mode == 'loginj':\n"
                    "    sys.stdout.buffer.write(b'bogus\\nFAKE_ENTRY allowed to dom0\\x1b[31mRED\\x1b[0m')\n"
                    "    sys.exit(0)\n"
                )
            os.chmod(fake_qclient, 0o755)

            req_ask_remote = (
                b"source=work\nintended_target=vault\nservice_and_arg=test.Ask+\n\n"
            )
            req_ask_local = (
                b"source=dom0-work\nintended_target=vault\nservice_and_arg=test.Ask+\n\n"
            )

            with mock.patch.object(qpe.utils, "get_system_info", side_effect=fake_sysinfo), \
                 mock.patch.object(qclient, "IN_DOM0", True), \
                 mock.patch.object(qclient, "QREXEC_CLIENT_DOM0", fake_qclient):

                open(mode_file, "w").write("nonzero")
                resp1, err1 = await run_daemon_roundtrip(qpd, FakeCache(), req_ask_remote, log)
                print(f"[9A-REMOTE-NONZERO] socket_resp={resp1!r} unhandled={type(err1).__name__ if err1 else None}: {err1}")

                open(mode_file, "w").write("nonutf8")
                resp2, err2 = await run_daemon_roundtrip(qpd, FakeCache(), req_ask_remote, log)
                print(f"[9B-REMOTE-NONUTF8] socket_resp={resp2!r} unhandled={type(err2).__name__ if err2 else None}: {err2}")

                missing_rpc_dir = os.path.join(td, "no_such_rpc_dir")
                with mock.patch.object(qserver, "RPC_PATH", missing_rpc_dir):
                    orig_css = qserver.call_socket_service
                    def css_local_missing(remote_domain, service, source_domain, params, rpc_path=missing_rpc_dir):
                        return orig_css(remote_domain, service, source_domain, params, rpc_path=missing_rpc_dir)
                    with mock.patch.object(qpe, "call_socket_service", side_effect=css_local_missing):
                        resp3, err3 = await run_daemon_roundtrip(qpd, FakeCache(), req_ask_local, log)
                print(f"[9C-LOCAL-AGENT-DOWN] socket_resp={resp3!r} unhandled={type(err3).__name__ if err3 else None}: {err3}")

                lh.messages.clear()
                open(mode_file, "w").write("loginj")
                resp4, err4 = await run_daemon_roundtrip(qpd, FakeCache(), req_ask_remote, log)
                inj_msgs = [m for m in lh.messages if "invalid ask response" in m]
                print(f"[9D-LOG-INJECTION] socket_resp={resp4!r} logged_verbatim={inj_msgs!r}")

                notified = []
                async def rec_notify(guivm, params):
                    notified.append((guivm, dict(params)))

                with mock.patch.object(qpe, "notify", side_effect=rec_notify):
                    req_remote_deny = (
                        b"source=relay-vm\nrequested_source=remote-app\n"
                        b"intended_target=vault\nservice_and_arg=test.Deny+\n\n"
                    )
                    resp5, err5 = await run_daemon_roundtrip(qpd, FakeCache(), req_remote_deny, log)
                    print(f"[9E-REMOTEVM-DENY-MISATTR] socket_resp={resp5!r} notified={notified} (expected guivm='sys-gui', source='remote-app')")

                    req_unknown_src = (
                        b"source=vanished-vm\n"
                        b"intended_target=vault\nservice_and_arg=test.Deny+\n\n"
                    )
                    resp6, err6 = await run_daemon_roundtrip(qpd, FakeCache(), req_unknown_src, log)
                    print(f"[9F-DENY-KEYERROR] socket_resp={resp6!r} unhandled={type(err6).__name__ if err6 else None}: {err6}")
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())
