#!/usr/bin/env python3
import asyncio
import logging
import os
import pathlib
import subprocess
import sys
import tempfile

TREES = "<lanes>/qubeswave/trees"


async def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-qrexec"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qrexec" or m.startswith("qrexec."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        import qrexec.policy.parser as qparser
        import qrexec.tools.qrexec_policy_exec as qpe

        script_path = f"{tree}/qubes-rpc-dom0/policy.RegisterArgument"

        with tempfile.TemporaryDirectory(prefix=f"h10_{rel}_") as td:
            pdir = pathlib.Path(td) / "policy.d"
            pdir.mkdir()
            (pdir / "50-config-u2f.policy").write_text(
                "policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0\n"
                "qubes.UnrelatedService * work personal allow\n"
            )
            reg_file = pdir / "60-registered-arguments.policy"
            lock_file = pathlib.Path(td) / "register-argument.lock"
            log_file = pathlib.Path(td) / "policy-register.log"

            sys_info = {
                "domains": {
                    "dom0": {"type": "AdminVM", "tags": [], "guivm": None, "icon": "adminvm-black", "uuid": "00000000-0000-0000-0000-000000000000", "template_for_dispvms": False, "default_dispvm": None},
                    "sys-usb": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-red", "uuid": "11111111-1111-1111-1111-111111111111", "template_for_dispvms": False, "default_dispvm": None},
                    "vault": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-black", "uuid": "22222222-2222-2222-2222-222222222222", "template_for_dispvms": False, "default_dispvm": None, "power_state": "Halted"},
                    "work": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-blue", "uuid": "33333333-3333-3333-3333-333333333333", "template_for_dispvms": False, "default_dispvm": None},
                    "personal": {"type": "AppVM", "tags": [], "guivm": "dom0", "icon": "appvm-yellow", "uuid": "44444444-4444-4444-4444-444444444444", "template_for_dispvms": False, "default_dispvm": None},
                }
            }

            fp = qparser.FilePolicy(policy_path=pdir)

            def invoke_script(env_extra, stdin_bytes):
                env = dict(os.environ, PYTHONPATH=tree)
                env.update(env_extra)
                for k in ("QREXEC_REQUESTED_TARGET", "QREXEC_REQUESTED_TARGET_KEYWORD"):
                    if k not in env_extra and k in env:
                        del env[k]
                runner = (
                    "import importlib.machinery, importlib.util, pathlib, logging\n"
                    f"loader = importlib.machinery.SourceFileLoader('ra', {script_path!r})\n"
                    "spec = importlib.util.spec_from_loader('ra', loader)\n"
                    "m = importlib.util.module_from_spec(spec)\n"
                    "loader.exec_module(m)\n"
                    f"m.POLICY_FILE = pathlib.Path({str(reg_file)!r})\n"
                    f"m.POLICYPATH = pathlib.Path({str(pdir)!r})\n"
                    "orig_fp = m.FilePolicy\n"
                    f"m.FilePolicy = lambda *a, **kw: orig_fp(policy_path=pathlib.Path({str(pdir)!r}))\n"
                    "orig_bc = logging.basicConfig\n"
                    f"logging.basicConfig = lambda **kw: orig_bc(**{{**kw, 'filename': {str(log_file)!r}}})\n"
                    "m.main()\n"
                )
                return subprocess.run(
                    [sys.executable, "-c", runner],
                    input=stdin_bytes,
                    capture_output=True,
                    env=env,
                )

            for probe_name, arg_bytes in [
                ("vault", b"fresh_key_001"),
                ("vault", b"fresh_key_001"),
                ("nonexistent-secret-qube", b"fresh_key_002"),
            ]:
                req = qparser.Request(
                    "policy.RegisterArgument",
                    "+u2f.Authenticate",
                    "sys-usb",
                    probe_name,
                    system_info=sys_info,
                )
                res = fp.evaluate(req)
                res_notify = getattr(res, "notify", None)
                eff_target = str(req.target)
                env_extra = {
                    "QREXEC_REMOTE_DOMAIN": "sys-usb",
                    "QREXEC_SERVICE_ARGUMENT": "u2f.Authenticate",
                }
                if eff_target.startswith("@"):
                    env_extra["QREXEC_REQUESTED_TARGET_KEYWORD"] = eff_target
                else:
                    env_extra["QREXEC_REQUESTED_TARGET"] = eff_target
                p = invoke_script(env_extra, arg_bytes)
                stderr_tail = p.stderr.decode(errors="replace").strip().splitlines()[-1:] or [""]
                print(
                    f"[10A-ORACLE] probe={probe_name!r} arg={arg_bytes.decode()} "
                    f"policy_res={type(res).__name__} notify={res_notify} req_target={eff_target!r} "
                    f"script_rc={p.returncode} stderr_last={stderr_tail[0]!r}"
                )

            reg_before = reg_file.read_bytes()
            trunc_limit = len(reg_before) + 18
            runner_fsize = (
                "import importlib.machinery, importlib.util, pathlib, logging, resource, signal\n"
                "signal.signal(signal.SIGXFSZ, signal.SIG_IGN)\n"
                f"resource.setrlimit(resource.RLIMIT_FSIZE, ({trunc_limit}, {trunc_limit}))\n"
                f"loader = importlib.machinery.SourceFileLoader('ra', {script_path!r})\n"
                "spec = importlib.util.spec_from_loader('ra', loader)\n"
                "m = importlib.util.module_from_spec(spec)\n"
                "loader.exec_module(m)\n"
                f"m.POLICY_FILE = pathlib.Path({str(reg_file)!r})\n"
                f"m.POLICYPATH = pathlib.Path({str(pdir)!r})\n"
                "orig_fp = m.FilePolicy\n"
                f"m.FilePolicy = lambda *a, **kw: orig_fp(policy_path=pathlib.Path({str(pdir)!r}))\n"
                "orig_bc = logging.basicConfig\n"
                f"logging.basicConfig = lambda **kw: orig_bc(**{{**kw, 'filename': {str(log_file)!r}}})\n"
                "m.main()\n"
            )
            env_t = dict(
                os.environ,
                PYTHONPATH=tree,
                QREXEC_REMOTE_DOMAIN="sys-usb",
                QREXEC_REQUESTED_TARGET="work",
                QREXEC_SERVICE_ARGUMENT="u2f.Authenticate",
            )
            p_trunc = subprocess.run(
                [sys.executable, "-c", runner_fsize],
                input=b"fresh_key_003",
                capture_output=True,
                env=env_t,
            )
            reg_after = reg_file.read_text(errors="replace")

            class _Cache:
                def get_policy(self):
                    return qparser.FilePolicy(policy_path=pdir)

            try:
                qparser.FilePolicy(policy_path=pdir)
                fp_err = "NONE"
            except Exception as e:
                fp_err = f"{type(e).__name__}: {e}"

            unrelated_result = await qpe.handle_request(
                "work",
                "personal",
                "qubes.UnrelatedService+",
                logging.getLogger("policy"),
                policy_cache=_Cache(),
                system_info=sys_info,
            )
            print(
                f"[10B-NONATOMIC] trunc_rc={p_trunc.returncode} "
                f"file_tail={reg_after.splitlines()[-1]!r} "
                f"reload_err={fp_err!r} "
                f"unrelated_allowed_call_now={unrelated_result!r}"
            )
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())
