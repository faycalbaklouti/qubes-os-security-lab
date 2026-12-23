import asyncio
import json
import logging
import os
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import libvirt

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


class FakeLibvirtDomain:
    def __init__(self, vm, tree: str, domid: int):
        self.vm = vm
        self.tree = tree
        self.domid = domid
        self.state_val = libvirt.VIR_DOMAIN_RUNNING
        self.pmsuspend_calls = 0
        self.pmwakeup_calls = 0
        self.suspend_calls = 0

    def ID(self):
        return self.domid if self.isActive() else -1

    def isActive(self):
        return self.state_val != libvirt.VIR_DOMAIN_SHUTOFF

    def state(self):
        return (self.state_val, 0)

    def info(self):
        return (self.state_val, 0, 0, 1, 0)

    def pMSuspendForDuration(self, target, duration, flags):
        self.pmsuspend_calls += 1
        self.state_val = libvirt.VIR_DOMAIN_PMSUSPENDED
        if self.tree == "r44":
            self.vm._power_state = "Suspended"
            self.vm.end_lifecycle_waiter(event="PMSUSPENDED")

    def pMWakeup(self):
        self.pmwakeup_calls += 1
        self.state_val = libvirt.VIR_DOMAIN_RUNNING
        if self.tree == "r44":
            self.vm._power_state = "Running"
            self.vm._is_running = True
            self.vm.end_lifecycle_waiter(event="STARTED")

    def suspend(self):
        self.suspend_calls += 1
        self.state_val = libvirt.VIR_DOMAIN_PAUSED
        if self.tree == "r44":
            self.vm._power_state = "Paused"
            self.vm.end_lifecycle_waiter(event="SUSPENDED")


def run_child(tree: str) -> None:
    base = f"<lanes>/qubeswave/trees/{tree}"
    sys.path.insert(0, WORK_DIR)
    from _qubes_distinfo import install_qubes_distinfo

    tmp_root = tempfile.mkdtemp(prefix=f"h07_{tree}_", dir="/tmp")
    try:
        install_qubes_distinfo(f"{base}/qubes-core-admin", os.path.join(tmp_root, "dist"))
        sys.path.insert(0, f"{base}/qubes-core-admin")
        sys.path.insert(0, f"{base}/qubes-core-qrexec")

        import qubes
        import qubes.api.internal as internal_mod
        import qubes.config
        import qubes.exc
        import qubes.vm.qubesvm as qvm_mod

        print(f"[{tree}] qubesvm={qvm_mod.__file__}")
        print(f"[{tree}] internal={internal_mod.__file__}")

        store_path = os.path.join(tmp_root, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store_path, offline_mode=True)
        pool_dir = os.path.join(tmp_root, "pool")
        os.makedirs(pool_dir, exist_ok=True)
        asyncio.run(app.add_pool("testpool", dir_path=pool_dir, driver="file"))
        app.default_pool = "testpool"
        app.default_kernel = None
        app.default_template = None

        internal_mod.PREVIOUSLY_PAUSED = os.path.join(tmp_root, "previously-paused")

        async def test_part_a_disconnected_qrexec() -> None:
            vm = app.add_new_vm("StandaloneVM", name="disconnected-vm", label=app.labels[1])
            vm.features["qrexec"] = True
            fake_dom = FakeLibvirtDomain(vm, tree, 15)
            vm._libvirt_domain = fake_dom
            vm._id = 15
            vm._start_time = 1.0
            app.vmm._offline_mode = False
            if tree == "r44":
                vm._is_running = True
                vm._power_state = "Running"

            qrexec_running = vm.is_qrexec_running()
            assert qrexec_running is False

            a1_exc = None
            try:
                await vm.suspend()
            except qubes.exc.QubesVMError as exc:
                a1_exc = f"{type(exc).__name__}: {exc}"
            print(
                f"[{tree}] Part A1 (vm.suspend with qrexec disconnected): "
                f"is_qrexec_running={qrexec_running} raised={a1_exc!r} "
                f"pMSuspend_calls={fake_dom.pmsuspend_calls} pause_calls={fake_dom.suspend_calls} "
                f"power_state={vm.get_power_state()!r}"
            )
            assert a1_exc is not None and "qrexec not connected" in a1_exc
            assert fake_dom.pmsuspend_calls == 0 and fake_dom.suspend_calls == 0
            assert vm.is_running() is True
            assert vm.get_power_state() == ("Running" if tree == "r44" else "Transient")

            a2_exc = None
            api_pre = internal_mod.QubesInternalAPI(
                app, b"dom0", b"internal.SuspendPre", b"dom0", b"", b""
            )
            try:
                await api_pre.execute(untrusted_payload=b"")
            except qubes.exc.QubesException as exc:
                a2_exc = f"{type(exc).__name__}: {exc}"
            print(
                f"[{tree}] Part A2 (internal.SuspendPre with disconnected guest): "
                f"raised={a2_exc!r} pMSuspend_calls={fake_dom.pmsuspend_calls} "
                f"power_state={vm.get_power_state()!r}"
            )
            assert a2_exc is not None and "Failed to suspend some qubes" in a2_exc
            assert fake_dom.pmsuspend_calls == 0

            fake_dom.state_val = libvirt.VIR_DOMAIN_PMSUSPENDED
            if tree == "r44":
                vm._power_state = "Suspended"
            resumed_events = []
            vm.add_handler("domain-resumed", lambda _s, ev, **_kw: resumed_events.append(ev))

            a3_exc = None
            try:
                await vm.resume()
            except qubes.exc.QubesVMError as exc:
                a3_exc = f"{type(exc).__name__}: {exc}"
            print(
                f"[{tree}] Part A3 (vm.resume with disconnected guest): "
                f"pmwakeup_calls={fake_dom.pmwakeup_calls} raised={a3_exc!r} "
                f"domain_resumed_events={resumed_events}"
            )
            assert fake_dom.pmwakeup_calls == 1
            assert a3_exc is not None and "qrexec not connected" in a3_exc
            assert resumed_events == []

            fake_dom.state_val = libvirt.VIR_DOMAIN_PMSUSPENDED
            if tree == "r44":
                vm._power_state = "Suspended"
            api_post = internal_mod.QubesInternalAPI(
                app, b"dom0", b"internal.SuspendPost", b"dom0", b"", b""
            )
            post_exc = None
            try:
                await api_post.execute(untrusted_payload=b"")
            except Exception as exc:
                post_exc = f"{type(exc).__name__}: {exc}"
            print(
                f"[{tree}] Part A4 (internal.SuspendPost swallows vm.resume QubesVMError): "
                f"suspend_post_raised={post_exc!r} domain_resumed_events={resumed_events}"
            )
            assert post_exc is None
            assert resumed_events == []

            fake_dom.state_val = libvirt.VIR_DOMAIN_SHUTOFF
            if tree == "r44":
                vm._is_running = False
                vm._power_state = "Halted"

        asyncio.run(test_part_a_disconnected_qrexec())

        async def test_part_b_subprocess_leak() -> None:
            release_fifo = os.path.join(tmp_root, "release_clients.fifo")
            os.mkfifo(release_fifo, 0o600)
            release_fd = os.open(release_fifo, os.O_RDWR)
            pid_log = os.path.join(tmp_root, "spawned_clients.jsonl")

            fake_client = os.path.join(tmp_root, "fake_qrexec_client")
            shebang = "#!" + "/usr/bin/env python3\n"
            with open(fake_client, "w", encoding="utf-8") as f:
                f.write(
                    shebang
                    + "import json, os, sys\n"
                    + f"with open({pid_log!r}, 'a', encoding='utf-8') as lf:\n"
                    + "    lf.write(json.dumps({'pid': os.getpid(), 'argv': sys.argv[1:]}) + '\\n')\n"
                    + f"with open({release_fifo!r}, 'r', encoding='utf-8') as rf:\n"
                    + "    rf.read(1)\n"
                )
            os.chmod(fake_client, 0o755)

            orig_client = qubes.config.system_path["qrexec_client_path"]
            orig_timeout = qubes.config.suspend_timeout
            qubes.config.system_path["qrexec_client_path"] = fake_client
            qubes.config.suspend_timeout = 0.08

            spawned_procs = []
            orig_create_subproc = asyncio.create_subprocess_exec

            async def tracking_create_subproc(*args, **kwargs):
                p = await orig_create_subproc(*args, **kwargs)
                spawned_procs.append((p, args))
                return p

            asyncio.create_subprocess_exec = tracking_create_subproc

            log_records = []

            class CaptureHandler(logging.Handler):
                def emit(self, record):
                    log_records.append(record.getMessage())

            cap_h = CaptureHandler()
            app.log.addHandler(cap_h)

            try:
                app.vmm._offline_mode = True
                vm = app.add_new_vm("StandaloneVM", name="hanging-vm", label=app.labels[1])
                vm.features["qrexec"] = True
                vm.log.addHandler(cap_h)
                fake_dom = FakeLibvirtDomain(vm, tree, 16)
                vm._libvirt_domain = fake_dom
                vm._id = 16
                vm._start_time = 1.0
                app.vmm._offline_mode = False
                if tree == "r44":
                    vm._is_running = True
                    vm._power_state = "Running"
                vm.is_qrexec_running = lambda stubdom=False: True

                def count_alive():
                    alive = []
                    for p, a in spawned_procs:
                        if p.returncode is None:
                            try:
                                os.kill(p.pid, 0)
                                alive.append((p.pid, a[-1]))
                            except OSError:
                                pass
                    return alive

                cycle_counts = []
                for cycle in (1, 2):
                    api_pre = internal_mod.QubesInternalAPI(
                        app, b"dom0", b"internal.SuspendPre", b"dom0", b"", b""
                    )
                    await api_pre.execute(untrusted_payload=b"")
                    alive_after_pre = count_alive()

                    api_post = internal_mod.QubesInternalAPI(
                        app, b"dom0", b"internal.SuspendPost", b"dom0", b"", b""
                    )
                    await api_post.execute(untrusted_payload=b"")
                    alive_after_post = count_alive()
                    cycle_counts.append((cycle, len(alive_after_pre), len(alive_after_post)))

                leaked = count_alive()
                services = [svc.split("QUBESRPC ", 1)[-1].split()[0] for _, svc in leaked]
                timeout_msgs = [m for m in log_records if "timed out" in m]
                print(
                    f"[{tree}] Part B (2 suspend/resume cycles, timeout=0.08s): "
                    f"cycle_alive_counts={cycle_counts} (cycle, after_pre, after_post) "
                    f"total_leaked_alive_pids={len(leaked)} "
                    f"leaked_services={services} "
                    f"timeout_warnings={len(timeout_msgs)}"
                )
                assert cycle_counts == [(1, 2, 4), (2, 6, 8)]
                assert len(leaked) == 8
                assert services.count("qubes.SuspendPreAll") == 2
                assert services.count("qubes.SuspendPre") == 2
                assert services.count("qubes.SuspendPost") == 2
                assert services.count("qubes.SuspendPostAll") == 2
            finally:
                asyncio.create_subprocess_exec = orig_create_subproc
                qubes.config.system_path["qrexec_client_path"] = orig_client
                qubes.config.suspend_timeout = orig_timeout
                app.log.removeHandler(cap_h)
                os.write(release_fd, b"X" * 32)
                for p, _ in spawned_procs:
                    if p.returncode is None:
                        try:
                            p.terminate()
                        except ProcessLookupError:
                            pass
                        await p.wait()
                os.close(release_fd)

        asyncio.run(test_part_b_subprocess_leak())
        print(f"[{tree}] PASS: Q44-G-0137-02 + Q43-D-0056-02 (and run_service_for_stdio sibling) reproduced end-to-end!")
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def main() -> None:
    if len(sys.argv) >= 3 and sys.argv[1] == "--child":
        run_child(sys.argv[2])
        return

    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q44-G-0137-02 + Q43-D-0056-02 HARNESS — TREE={tree}")
        print("=" * 72)
        res = subprocess.run(
            [sys.executable, os.path.abspath(__file__), "--child", tree],
            capture_output=True,
            text=True,
        )
        print(res.stdout, end="")
        if res.returncode != 0:
            print("STDERR:\n" + res.stderr)
            sys.exit(res.returncode)


if __name__ == "__main__":
    main()
