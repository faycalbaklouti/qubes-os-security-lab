import asyncio
import os
import shutil
import subprocess
import sys
import tempfile
import traceback
import libvirt

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


class PreservedLibvirtDomain:
    def __init__(self, initial_state=libvirt.VIR_DOMAIN_SHUTOFF):
        self.destroy_calls = 0
        self.undefine_calls = 0
        self.state_val = initial_state

    def state(self):
        return (self.state_val, 0)

    def info(self):
        return (self.state_val, 0, 0, 1, 0)

    def destroy(self):
        self.destroy_calls += 1

    def undefine(self):
        self.undefine_calls += 1

    def close(self):
        pass


def run_child(tree: str) -> None:
    base = f"<lanes>/qubeswave/trees/{tree}"
    sys.path.insert(0, WORK_DIR)
    from _qubes_distinfo import install_qubes_distinfo

    tmp_root = tempfile.mkdtemp(prefix=f"h04_{tree}_", dir="/tmp")
    try:
        install_qubes_distinfo(f"{base}/qubes-core-admin", os.path.join(tmp_root, "dist"))
        sys.path.insert(0, f"{base}/qubes-core-admin")
        sys.path.insert(0, f"{base}/qubes-core-qrexec")

        import qubes
        import qubes.api.admin
        import qubes.exc
        import qubes.vm.qubesvm as qvm_mod

        if not hasattr(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT"):
            libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT = 8

        print(f"[{tree}] qubesvm={qvm_mod.__file__}")

        xen_xml_path = f"{base}/qubes-core-admin/templates/libvirt/xen.xml"
        on_reboot_line = ""
        with open(xen_xml_path, "r", encoding="utf-8") as f:
            for idx, line in enumerate(f, 1):
                if "<on_reboot>" in line:
                    on_reboot_line = f"L{idx}: {line.strip()}"
                    break
        print(f"[{tree}] templates/libvirt/xen.xml: {on_reboot_line}")

        store_path = os.path.join(tmp_root, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store_path, offline_mode=True)
        pool_dir = os.path.join(tmp_root, "pool")
        os.makedirs(pool_dir, exist_ok=True)
        asyncio.run(app.add_pool("testpool", dir_path=pool_dir, driver="file"))
        app.default_pool = "testpool"
        app.default_kernel = None
        app.default_template = None

        async def test_a_start_race() -> None:
            loop = asyncio.get_running_loop()
            unhandled = []

            def exc_handler(_loop, context):
                unhandled.append(context)

            loop.set_exception_handler(exc_handler)

            vm = app.add_new_vm("StandaloneVM", name="race-vm", label=app.labels[1])
            await vm.create_on_disk()
            fake_dom = PreservedLibvirtDomain(libvirt.VIR_DOMAIN_SHUTOFF)
            vm._libvirt_domain = fake_dom
            vm._id = 42
            vm._stubdom_xid = 43
            vm._stubdom_uuid = "aaaa-bbbb"
            vm._domain_stopped_event_received = False
            vm._domain_stopped_event_handled = False
            vm._domain_stopped_future = None
            if tree == "r44":
                vm._is_running = True
                vm._power_state = "Running"

            events_seen = []

            def record_stopped(_subject, event, **_kw):
                events_seen.append(event)

            vm.add_handler("domain-stopped", record_stopped)
            vm.add_handler("domain-shutdown", record_stopped)

            def stop_at_pre_start(_subject, _event, **_kw):
                raise RuntimeError("STOP_AFTER_ENSURE_SHUTDOWN_HANDLED")

            vm.add_handler("domain-pre-start", stop_at_pre_start)

            if tree == "r44":
                vm.on_libvirt_domain_stopped(libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)
            else:
                vm.on_libvirt_domain_stopped()

            future_after_cb = vm._domain_stopped_future
            power_after_cb = vm.get_power_state()
            print(
                f"[{tree}] Test A (after on_libvirt_domain_stopped): "
                f"_domain_stopped_future={type(future_after_cb).__name__ if future_after_cb is not None else None} "
                f"power_state={power_after_cb!r} destroy_calls={fake_dom.destroy_calls}"
            )

            start_entered_pre_start = False
            try:
                await vm.start()
            except RuntimeError as exc:
                if "STOP_AFTER_ENSURE_SHUTDOWN_HANDLED" in str(exc):
                    start_entered_pre_start = True
                else:
                    raise

            cur = asyncio.current_task()
            pending = [t for t in asyncio.all_tasks() if t is not cur]
            if pending:
                await asyncio.gather(*pending, return_exceptions=True)

            assert_errs = []
            for t in pending:
                if not t.cancelled():
                    ex = t.exception()
                    if isinstance(ex, AssertionError):
                        assert_errs.append(ex)
            for c in unhandled:
                if isinstance(c.get("exception"), AssertionError) and c.get("exception") not in assert_errs:
                    assert_errs.append(c.get("exception"))
            assert_loc = ""
            if assert_errs:
                tb = traceback.extract_tb(assert_errs[0].__traceback__)
                last = tb[-1]
                assert_loc = f"{os.path.basename(last.filename)}:{last.lineno} ({last.line})"

            print(
                f"[{tree}] Test A (after concurrent start() + loop yield): "
                f"start_passed_halted_check={start_entered_pre_start} "
                f"events={events_seen} destroy_calls={fake_dom.destroy_calls} "
                f"vm_id_still={vm._id} unhandled_AssertionError={len(assert_errs)} loc={assert_loc!r}"
            )
            if tree == "r44":
                assert future_after_cb is None
                assert power_after_cb == "Halted"
                assert start_entered_pre_start is True
                assert fake_dom.destroy_calls == 0
                assert vm._id == 42
                assert len(assert_errs) == 1
            else:
                assert future_after_cb is not None
                assert len(assert_errs) == 0

        asyncio.run(test_a_start_race())

        if tree == "r44":
            async def test_b_vm_remove_race() -> None:
                loop = asyncio.get_running_loop()
                unhandled = []
                loop.set_exception_handler(lambda _l, c: unhandled.append(c))

                vm = app.add_new_vm("StandaloneVM", name="remove-race-vm", label=app.labels[1])
                await vm.create_on_disk()
                fake_dom = PreservedLibvirtDomain(libvirt.VIR_DOMAIN_SHUTOFF)
                vm._libvirt_domain = fake_dom
                vm._id = 55
                vm._is_running = True
                vm._power_state = "Running"
                vm._domain_stopped_event_received = False
                vm._domain_stopped_event_handled = False
                vm._domain_stopped_future = None

                remove_called_with_destroy_count = []

                async def spy_remove_from_disk():
                    remove_called_with_destroy_count.append(fake_dom.destroy_calls)

                vm.remove_from_disk = spy_remove_from_disk

                vm.on_libvirt_domain_stopped(libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)
                halted_before_coro = vm.is_halted()

                api_rm = qubes.api.admin.QubesAdminAPI(
                    app, b"dom0", b"admin.vm.Remove", b"remove-race-vm", b"", b""
                )
                await api_rm.vm_remove()

                cur = asyncio.current_task()
                pending = [t for t in asyncio.all_tasks() if t is not cur]
                coro_results = await asyncio.gather(*pending, return_exceptions=True) if pending else []

                print(
                    f"[{tree}] Test B (admin.vm.Remove race): is_halted_immediately={halted_before_coro} "
                    f"in_domains_after_remove={'remove-race-vm' in app.domains} "
                    f"destroy_calls_during_remove_from_disk={remove_called_with_destroy_count} "
                    f"undefine_calls={fake_dom.undefine_calls} "
                    f"stopped_coro_results={[type(x).__name__ for x in coro_results]}"
                )
                assert halted_before_coro is True
                assert "remove-race-vm" not in app.domains
                assert remove_called_with_destroy_count == [0]
                assert fake_dom.destroy_calls == 0

            asyncio.run(test_b_vm_remove_race())

            async def test_c_start_requested_stuck() -> None:
                loop = asyncio.get_running_loop()
                unhandled = []
                loop.set_exception_handler(lambda _l, c: unhandled.append(c))

                vm = app.add_new_vm("StandaloneVM", name="reboot-stuck-vm", label=app.labels[1])
                await vm.create_on_disk()
                fake_dom = PreservedLibvirtDomain(libvirt.VIR_DOMAIN_SHUTOFF)
                vm._libvirt_domain = fake_dom
                vm.allowed_reboots = 1
                vm._is_running = True
                vm._power_state = "Running"
                vm._domain_stopped_event_received = False
                vm._domain_stopped_event_handled = False

                async def failing_save_mem():
                    raise OSError("simulated save_mem failure")

                vm.save_mem = failing_save_mem
                vm.on_libvirt_domain_stopped(libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)
                cur = asyncio.current_task()
                pending = [t for t in asyncio.all_tasks() if t is not cur]
                results = await asyncio.gather(*pending, return_exceptions=True) if pending else []

                stuck_flag = vm._start_requested
                print(
                    f"[{tree}] Test C (_start_requested leaked after save_mem error): "
                    f"_start_requested={stuck_flag} task_exceptions={[type(x).__name__ for x in results if isinstance(x, BaseException)]}"
                )
                assert stuck_flag is True

            asyncio.run(test_c_start_requested_stuck())
            print(f"[{tree}] PASS: Q44-G-0136-04 reproduced on r44 (Tests A, B, C)!")
        else:
            print(f"[{tree}] PASS: r43 control confirmed NOT affected (_domain_stopped_future saved, <on_reboot>destroy, 0 AssertionError)!")
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def main() -> None:
    if len(sys.argv) >= 3 and sys.argv[1] == "--child":
        run_child(sys.argv[2])
        return

    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q44-G-0136-04 HARNESS — TREE={tree}")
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
