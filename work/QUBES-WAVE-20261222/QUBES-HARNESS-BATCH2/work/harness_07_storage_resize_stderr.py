#!/usr/bin/env python3
import asyncio
import inspect
import subprocess
import sys
import tracemalloc
import types

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import qubes.api
import qubes.storage
import qubes.vm.qubesvm


class CaptureTransport:
    def __init__(self):
        self.buf = bytearray()

    def write(self, data):
        self.buf.extend(data)


def qubesadmin_parse_0x32(response_data):
    assert response_data[:2] == b"\x32\x00"
    (_, exc_type, _traceback, format_string, args) = response_data.split(b"\x00", 4)
    decoded_args = [arg.decode() for arg in args.split(b"\x00")[:-1]]
    fmt_str = format_string.decode("utf-8")
    exc_name = exc_type.decode("ascii")
    formatted = fmt_str % tuple(decoded_args) if decoded_args else fmt_str
    return exc_name, fmt_str, decoded_args, formatted


async def run_tests():
    print("=== Q44-G-0116-01 + Q44-G-0116-02: Storage.resize stderr injection, NUL framing, OOM & hang ===")

    class DummyVolume:
        name = "private"

        def resize(self, size):
            return None

        def __str__(self):
            return "varlibqubes:appvms/victim/private"

    def make_storage(stderr_bytes):
        async def fake_run_service_for_stdio(service, input=b"", user="root"):
            raise subprocess.CalledProcessError(1, [service], output=b"", stderr=stderr_bytes)

        vm = types.SimpleNamespace(
            is_running=lambda: True,
            run_service_for_stdio=fake_run_service_for_stdio,
        )
        st = object.__new__(qubes.storage.Storage)
        st.vm = vm
        st.get_volume = lambda name: DummyVolume()
        return st

    def encode_exception(exc):
        proto = object.__new__(qubes.api.QubesDaemonProtocol)
        proto.debug = False
        proto.transport = CaptureTransport()
        proto.write = lambda header, data: proto.transport.write(bytes([header, 0]) + data)
        proto.send_exception(exc)
        return bytes(proto.transport.buf)

    st_esc = make_storage(b"\x1b[31mFAKE_DOM0_PROMPT\x1b[0m\r\n")
    esc_ok = False
    try:
        await st_esc.resize("private", 4096)
    except qubes.storage.StoragePoolException as exc:
        wire = encode_exception(exc)
        esc_ok = (b"\x1b[31m" in wire) and (b"\r\n" in wire)
        print(f"[0116-01 ESC] StoragePoolException repr={str(exc)!r}")
        print(f"[0116-01 ESC] raw ESC in 0x32 wire={esc_ok!r}, wire_tail={wire[-48:]!r}")

    st_nul = make_storage(b"disk_full\x00extra_arg_from_guest")
    nul_ok = False
    try:
        await st_nul.resize("private", 4096)
    except qubes.storage.StoragePoolException as exc:
        wire = encode_exception(exc)
        nul_count = wire.count(b"\x00")
        print(f"[0116-01 NUL] 0x32 frame NUL count={nul_count} (expected 4 for clean frame), wire={wire!r}")
        try:
            parsed = qubesadmin_parse_0x32(wire)
            print(f"[0116-01 NUL] UNEXPECTED client parse succeeded: {parsed}")
        except TypeError as te:
            nul_ok = True
            print(f"[0116-01 NUL] qubesadmin 0x32 client decode crashed: {type(te).__name__}: {te}")

    spawned_procs = []

    class StubVM(qubes.vm.qubesvm.QubesVM):
        def __init__(self, py_snippet):
            self._py_snippet = py_snippet

        def is_running(self):
            return True

        async def run_service(self, service, **kwargs):
            proc = await asyncio.create_subprocess_exec(
                sys.executable,
                "-c",
                self._py_snippet,
                stdin=kwargs.get("stdin", subprocess.PIPE),
                stdout=kwargs.get("stdout", subprocess.PIPE),
                stderr=kwargs.get("stderr", subprocess.PIPE),
            )
            spawned_procs.append(proc)
            return proc

    vm_oom = StubVM("import sys; sys.stdout.buffer.write(b'A' * (8 * 1024 * 1024)); sys.stdout.buffer.flush()")
    st_oom = object.__new__(qubes.storage.Storage)
    st_oom.vm = vm_oom
    st_oom.get_volume = lambda name: DummyVolume()

    tracemalloc.start()
    await st_oom.resize("private", 4096)
    _, peak_oom = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    oom_ok = peak_oom >= 8 * 1024 * 1024
    print(f"[0116-02 OOM] unused guest stdout 8.00 MiB buffered in Storage.resize: tracemalloc peak={peak_oom/1048576:.2f} MiB")

    saved = False
    vm_hang = StubVM("import time; time.sleep(30)")
    st_hang = object.__new__(qubes.storage.Storage)
    st_hang.vm = vm_hang
    st_hang.get_volume = lambda name: DummyVolume()

    async def admin_resize_with_save():
        nonlocal saved
        try:
            await st_hang.resize("private", 4096)
        finally:
            saved = True

    hang_ok = False
    task = asyncio.create_task(admin_resize_with_save())
    try:
        await asyncio.wait_for(asyncio.shield(task), timeout=1.0)
        print("[0116-02 HANG] UNEXPECTED: resize completed within 1.0s")
    except asyncio.TimeoutError:
        hang_ok = not saved
        print(f"[0116-02 HANG] Storage.resize hung past 1.0s (no internal timeout); finally app.save() reached={saved!r}")
    finally:
        for p in spawned_procs:
            if p.returncode is None:
                p.kill()
                await p.wait()
        task.cancel()
        try:
            await task
        except asyncio.CancelledError:
            pass

    src_resize = inspect.getsource(qubes.storage.Storage.resize)
    print(
        f"[SOURCE] Storage.resize uses sanitize_stderr_for_log={'sanitize_stderr_for_log' in src_resize}, "
        f"filter_esc={'filter_esc' in src_resize}, wait_for={'wait_for' in src_resize}, DEVNULL={'DEVNULL' in src_resize}"
    )

    ok = esc_ok and nul_ok and oom_ok and hang_ok
    print(f"RESULT: {'REPRODUCED' if ok else 'FAILED'}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(asyncio.run(run_tests()))
