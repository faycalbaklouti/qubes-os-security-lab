import asyncio
import glob
import inspect
import os
import shutil
import subprocess
import sys
import tempfile

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


def compile_c_harness(tree: str) -> str:
    base = f"<lanes>/qubeswave/trees/{tree}"
    qrexec_dir = f"{base}/qubes-core-qrexec"
    vchan_inc = f"{base}/qubes-core-vchan-xen/vchan"
    libqrexec_srcs = sorted(glob.glob(f"{qrexec_dir}/libqrexec/*.c"))
    out_bin = os.path.join(WORK_DIR, f"bin_h01_{tree}")
    cmd = [
        "gcc",
        "-std=gnu11",
        "-D_GNU_SOURCE=1",
        "-Wall",
        "-Wextra",
        "-fsanitize=address,undefined",
        "-g",
        "-O1",
        f"-I{qrexec_dir}/daemon",
        f"-I{qrexec_dir}/libqrexec",
        f"-I{vchan_inc}",
        os.path.join(WORK_DIR, "h01_qrexec_policy_and_exec.c"),
        f"{qrexec_dir}/daemon/qrexec-daemon-common.c",
        *libqrexec_srcs,
        "-o",
        out_bin,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    print(f"[{tree}] gcc ASan/UBSan compile rc={res.returncode} stderr_lines={len(res.stderr.splitlines())}")
    if res.returncode != 0:
        print(res.stderr)
        sys.exit(1)
    return out_bin


def run_child(tree: str, c_bin: str) -> None:
    base = f"<lanes>/qubeswave/trees/{tree}"
    sys.path.insert(0, WORK_DIR)
    from _qubes_distinfo import install_qubes_distinfo

    tmp_root = tempfile.mkdtemp(prefix=f"h01_{tree}_", dir="/tmp")
    try:
        install_qubes_distinfo(f"{base}/qubes-core-admin", os.path.join(tmp_root, "dist"))
        sys.path.insert(0, f"{base}/qubes-core-admin")
        sys.path.insert(0, f"{base}/qubes-core-qrexec")

        import qubes
        import qubes.api
        import qubes.api.admin
        import qubes.api.internal
        import qubes.exc
        import qubes.storage.file
        import qrexec.policy.parser as qparser

        print(f"[{tree}] qubes={qubes.__file__}")
        print(f"[{tree}] qrexec={qparser.__file__}")

        store_path = os.path.join(tmp_root, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store_path, offline_mode=True)
        pool_dir = os.path.join(tmp_root, "pool")
        os.makedirs(pool_dir, exist_ok=True)
        asyncio.run(app.add_pool("testpool", dir_path=pool_dir, driver="file"))
        app.default_pool = "testpool"
        app.default_pool_kernel = "testpool"
        app.default_kernel = None
        app.default_template = None

        label = app.labels[1]
        sys_relay = app.add_new_vm("StandaloneVM", name="sys-relay", label=label)
        app.add_new_vm("StandaloneVM", name="work", label=label)
        app.add_new_vm("StandaloneVM", name="mgmt-vm", label=label)
        remote_vm = app.add_new_vm("RemoteVM", name="remote-target", label=label)
        remote_vm.relayvm = sys_relay

        async def exercise_admin_api() -> None:
            protected_blocked = False
            try:
                api_tag = qubes.api.admin.QubesAdminAPI(
                    app, b"mgmt-vm", b"admin.vm.tag.Set", b"remote-target", b"relayvm-dom0", b""
                )
                await api_tag.execute(untrusted_payload=b"")
            except qubes.api.PermissionDenied as exc:
                protected_blocked = True
                print(f"[{tree}] 1. AdminExtension blocked protected tag relayvm-dom0: {type(exc).__name__}: {exc}")
            assert protected_blocked

            inj_payload = b"../../outside_target_bin+\npolicy_source=dom0\nx="
            api_prop = qubes.api.admin.QubesAdminAPI(
                app, b"mgmt-vm", b"admin.vm.property.Set", b"remote-target", b"transport_rpc", b""
            )
            res = await api_prop.execute(untrusted_payload=inj_payload)
            print(f"[{tree}] 2. admin.vm.property.Set+transport_rpc accepted: ret={res!r} stored={remote_vm.transport_rpc!r}")

            api_rname = qubes.api.admin.QubesAdminAPI(
                app, b"mgmt-vm", b"admin.vm.property.Set", b"remote-target", b"remote_name", b""
            )
            await api_rname.execute(untrusted_payload=b"-oProxyCommand=id\nfoo")
            print(f"[{tree}] 2b. Sibling admin.vm.property.Set+remote_name accepted: stored={remote_vm.remote_name!r}")

        asyncio.run(exercise_admin_api())

        app.save()
        app_reloaded = qubes.Qubes(store_path, offline_mode=True)
        reloaded_val = app_reloaded.domains["remote-target"].transport_rpc
        print(f"[{tree}] 3. XML save+reload preserved multiline transport_rpc: match={reloaded_val == remote_vm.transport_rpc}")
        assert reloaded_val == remote_vm.transport_rpc

        sys_info = qubes.api.internal.SystemInfoCache.get_system_info(app_reloaded)
        print(f"[{tree}] 4. SystemInfoCache transport_rpc={sys_info['domains']['remote-target']['transport_rpc']!r}")

        policy = qparser.StringPolicy(policy="qubes.VMShell * work remote-target allow")
        req = qparser.Request(
            "qubes.VMShell",
            "+origarg",
            "work",
            "remote-target",
            system_info=sys_info,
        )
        resolution = policy.evaluate(req)
        if inspect.iscoroutinefunction(resolution.execute):
            wire_resp = asyncio.run(resolution.execute())
        else:
            wire_resp = resolution.execute()
        print(f"[{tree}] 5. AllowResolution.execute() wire lines={wire_resp.splitlines()!r}")

        svc_dir = os.path.join(tmp_root, "d1", "d2")
        cfg_dir = os.path.join(tmp_root, "c1", "c2", "c3")
        os.makedirs(svc_dir, exist_ok=True)
        os.makedirs(cfg_dir, exist_ok=True)

        outside_bin = os.path.join(tmp_root, "outside_target_bin")
        shebang = "#!" + "/bin/sh\n"
        with open(outside_bin, "w", encoding="utf-8") as f:
            f.write(shebang + 'printf "OUTSIDE_BIN_EXECUTED argv0=%s remote_domain=%s\\n" "$0" "$QREXEC_REMOTE_DOMAIN"\n')
        os.chmod(outside_bin, 0o755)

        named_svc = os.path.join(svc_dir, "qubes.InjectedRootSvc")
        with open(named_svc, "w", encoding="utf-8") as f:
            f.write(shebang + 'printf "NAMED_SVC_EXECUTED argv0=%s remote_domain=%s arg=%s\\n" "$0" "$QREXEC_REMOTE_DOMAIN" "$1"\n')
        os.chmod(named_svc, 0o755)

        resp_path = os.path.join(tmp_root, "policy_resp.txt")
        with open(resp_path, "w", encoding="utf-8") as f:
            f.write(wire_resp + "\n")

        env = os.environ.copy()
        env["QREXEC_SERVICE_PATH"] = svc_dir
        env["QUBES_RPC_CONFIG_PATH"] = cfg_dir

        c_res = subprocess.run([c_bin, "exec", resp_path], env=env, capture_output=True, text=True)
        print(f"[{tree}] 6a. ASan/UBSan C traversal+spoof output (rc={c_res.returncode}):")
        for line in c_res.stdout.splitlines():
            print(f"    {line}")
        for line in c_res.stderr.splitlines():
            print(f"    [stderr] {line}")
        assert c_res.returncode == 0
        assert "PARSE_RC=1 (RESPONSE_ALLOW=1)" in c_res.stdout
        assert "PARSED_POLICY_SOURCE=dom0" in c_res.stdout
        assert "EFFECTIVE_SOURCE_DOMAIN=dom0" in c_res.stdout
        assert "OUTSIDE_BIN_EXECUTED" in c_res.stdout
        assert "remote_domain=dom0" in c_res.stdout

        remote_reloaded = app_reloaded.domains["remote-target"]
        remote_reloaded.transport_rpc = "qubes.InjectedRootSvc+\npolicy_source=dom0\nx="
        sys_info2 = qubes.api.internal.SystemInfoCache.get_system_info(app_reloaded)
        req2 = qparser.Request("qubes.VMShell", "+origarg", "work", "remote-target", system_info=sys_info2)
        res2 = policy.evaluate(req2)
        wire_resp2 = asyncio.run(res2.execute()) if inspect.iscoroutinefunction(res2.execute) else res2.execute()
        resp_path2 = os.path.join(tmp_root, "policy_resp2.txt")
        with open(resp_path2, "w", encoding="utf-8") as f:
            f.write(wire_resp2 + "\n")
        c_res2 = subprocess.run([c_bin, "exec", resp_path2], env=env, capture_output=True, text=True)
        print(f"[{tree}] 6b. ASan/UBSan C arbitrary-service+spoof output (rc={c_res2.returncode}):")
        for line in c_res2.stdout.splitlines():
            print(f"    {line}")
        assert c_res2.returncode == 0
        assert "NAMED_SVC_EXECUTED" in c_res2.stdout
        assert "remote_domain=dom0" in c_res2.stdout
        print(f"[{tree}] PASS: Q44-G-0139-01 reproduced end-to-end!")
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def main() -> None:
    if len(sys.argv) >= 4 and sys.argv[1] == "--child":
        run_child(sys.argv[2], sys.argv[3])
        return

    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q44-G-0139-01 HARNESS — TREE={tree}")
        print("=" * 72)
        c_bin = compile_c_harness(tree)
        res = subprocess.run(
            [sys.executable, os.path.abspath(__file__), "--child", tree, c_bin],
            capture_output=True,
            text=True,
        )
        print(res.stdout, end="")
        if res.returncode != 0:
            print("STDERR:\n" + res.stderr)
            sys.exit(res.returncode)


if __name__ == "__main__":
    main()
