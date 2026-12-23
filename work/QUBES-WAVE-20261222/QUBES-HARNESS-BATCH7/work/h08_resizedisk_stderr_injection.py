import asyncio, inspect, logging, subprocess, sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.api
import qubes.storage
import qubes.utils
import qubes.vm.qubesvm

print(f"Loaded storage/__init__.py from: {qubes.storage.__file__}")

sig = inspect.signature(qubes.vm.qubesvm.QubesVM.run_service)
print(f"1. QubesVM.run_service filter_esc default = {sig.parameters['filter_esc'].default!r}")
assert sig.parameters["filter_esc"].default is False

payload = b"\x1b]0;PWNED\x07\x1b[31mFAKE\x1b[0m\x00INJECTED_FIELD\r\n%s"
called_kwargs = {}

class FakeVol:
    name = "private"
    def __str__(self):
        return "private"
    async def resize(self, size):
        self.size = size

class FakeVM:
    def __init__(self):
        self.volumes = {"private": FakeVol()}
        self.log = logging.getLogger("vm")
    def is_running(self):
        return True
    async def run_service_for_stdio(self, service, **kwargs):
        called_kwargs.update(kwargs)
        raise subprocess.CalledProcessError(1, [service], output=b"", stderr=payload)

async def main():
    vm = FakeVM()
    st = qubes.storage.Storage(vm)
    try:
        await st.resize("private", 2048)
        raise AssertionError("Expected StoragePoolException")
    except qubes.storage.StoragePoolException as exc:
        msg = str(exc)
        print(f"2. run_service_for_stdio kwargs={called_kwargs} (filter_esc omitted -> False)")
        print(f"3. StoragePoolException repr={msg!r}")
        assert "filter_esc" not in called_kwargs
        assert "\x1b]0;PWNED\x07" in msg
        assert "\x00INJECTED_FIELD" in msg
        assert "%" not in msg

        captured = []
        proto = qubes.api.QubesDaemonProtocol.__new__(qubes.api.QubesDaemonProtocol)
        proto.transport = types.SimpleNamespace(
            write=lambda data: captured.append(data),
            write_eof=lambda: None,
            close=lambda: None,
        )
        proto.debug = False
        proto.send_exception(exc)
        wire = b"".join(captured)
        nul_fields = wire.split(b"\x00")
        print(f"4. Admin API send_exception wire={wire!r}")
        print(f"5. NUL-delimited field count={len(nul_fields)} (expected 4 for clean message, got {len(nul_fields)} due to injected NUL)")
        assert wire.startswith(b"2\x00StoragePoolException\x00")
        assert b"\x1b]0;PWNED\x07" in wire
        assert len(nul_fields) > 4

        san = qubes.utils.sanitize_stderr_for_log(payload)
        print(f"6. Existing helper sanitize_stderr_for_log(payload)={san!r}")
        assert "\x1b" not in san and "\x00" not in san

asyncio.run(main())
print(f"PASS [{rel}]: Q43-D-0064-01 REPRODUCED")
