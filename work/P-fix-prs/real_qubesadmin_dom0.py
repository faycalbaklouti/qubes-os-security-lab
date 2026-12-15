"""qubes.GetDate with the real qubesadmin (core-admin-client main) and clockvm=dom0.

Only qubesd_call is replaced, with the answers qubesd gives in a dom0 with
three qubes (admin.vm.List addressed to dom0 lists every qube, see
qubes/api/admin.py vm_list).
"""
import importlib.machinery
import importlib.util
import os
import sys
from unittest import mock

sys.path.insert(0, sys.argv[1])
import qubesadmin  # noqa: E402

LIST = (
    b"dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000\n"
    b"sys-net class=AppVM state=Running uuid=11111111-1111-1111-1111-111111111111\n"
    b"work class=AppVM state=Running uuid=22222222-2222-2222-2222-222222222222\n"
)


def qubesd_call(dest, method, arg=None, payload=None, *_a, **_kw):
    if method == "admin.property.Get" and arg == "clockvm":
        return b"default=False type=vm dom0"
    if method == "admin.vm.List":
        return LIST if dest == "dom0" else LIST.splitlines(True)[1]
    if method == "admin.vm.CurrentState":
        return b"mem=0 mem_static_max=0 cputime=0 power_state=Running"
    raise AssertionError(f"unexpected call {dest} {method} {arg}")


for path in sys.argv[2:]:
    loader = importlib.machinery.SourceFileLoader("getdate", path)
    mod = importlib.util.module_from_spec(
        importlib.util.spec_from_loader("getdate", loader)
    )
    loader.exec_module(mod)
    with (
        mock.patch.object(qubesadmin, "Qubes", qubesadmin.app.QubesLocal),
        mock.patch.object(qubesadmin.app.QubesLocal, "qubesd_call", side_effect=qubesd_call),
        mock.patch.object(sys, "argv", ["qubes.GetDate", "nanoseconds"]),
        mock.patch.object(os, "execve") as execve,
    ):
        try:
            mod.main(sys.argv) if mod.main.__code__.co_argcount else mod.main()
            print(f"{path}: OK, execs {execve.call_args[0][1] if execve.called else None}")
        except AssertionError as e:
            import traceback
            tb = traceback.extract_tb(e.__traceback__)[-1]
            print(f"{path}: AssertionError at {os.path.basename(tb.filename)}:{tb.lineno} `{tb.line}`")
