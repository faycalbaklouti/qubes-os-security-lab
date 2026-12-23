#!/usr/bin/env python3
import sys, os, signal, asyncio, subprocess, tempfile, unittest.mock

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.config
    import qubes.exc
    import qubes.vm.qubesvm
    import qubes.backup

    async def run():
        with tempfile.TemporaryDirectory() as td:
            emitter = os.path.join(td, "fake_qrexec_client_burst.py")
            with open(emitter, "w") as f:
                f.write("#!/usr/bin/env python3\nimport sys\nsys.stdout.buffer.write(b'A' * (16 * 1024 * 1024))\nsys.stderr.buffer.write(b'E' * (4 * 1024 * 1024))\n")
            os.chmod(emitter, 0o755)

            sleeper = os.path.join(td, "fake_qrexec_client_hang.py")
            pidfile = os.path.join(td, "hang.pid")
            with open(sleeper, "w") as f:
                f.write(f"#!/usr/bin/env python3\nimport os, time\nwith open({pidfile!r}, 'w') as fh:\n    fh.write(str(os.getpid()))\n    fh.flush()\ntime.sleep(30)\n")
            os.chmod(sleeper, 0o755)

            vm = qubes.vm.qubesvm.QubesVM.__new__(qubes.vm.qubesvm.QubesVM)
            vm.events_enabled = False
            vm.name = "victim-guest"
            vm.get_default_user = lambda: "user"
            vm.is_paused = lambda: False
            vm.is_running = lambda: True
            vm.is_qrexec_running = lambda stubdom=False: True
            vm.get_power_state = lambda: "Running"

            with unittest.mock.patch.dict(qubes.config.system_path, {"qrexec_client_path": emitter}):
                out, err = await vm.run_service_for_stdio("qubes.SuspendPre", user="root")
                print(f"[{label}] 9a run_service_for_stdio buffered unbounded stdout={len(out)} bytes, stderr={len(err)} bytes")
                assert len(out) == 16 * 1024 * 1024
                assert len(err) == 4 * 1024 * 1024

                out2, err2 = await vm.run_for_stdio("true", user="user")
                print(f"[{label}] 9a run_for_stdio buffered unbounded stdout={len(out2)} bytes, stderr={len(err2)} bytes")
                assert len(out2) == 16 * 1024 * 1024

            with unittest.mock.patch.dict(qubes.config.system_path, {"qrexec_client_path": sleeper}):
                timed_out = False
                try:
                    await asyncio.wait_for(vm.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=0.3)
                except asyncio.TimeoutError:
                    timed_out = True
                assert timed_out
                await asyncio.sleep(0.1)
                orphan_pid = int(open(pidfile).read().strip())
                alive = True
                try:
                    os.kill(orphan_pid, 0)
                except ProcessLookupError:
                    alive = False
                print(f"[{label}] 9a cancel leak: after asyncio.wait_for timeout, child pid={orphan_pid} still_alive={alive}")
                if alive:
                    os.kill(orphan_pid, signal.SIGKILL)
                assert alive is True

            ctrl_proc = await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import sys; sys.stderr.buffer.write(b'X'*1024); sys.exit(1)",
                stdout=subprocess.DEVNULL, stderr=subprocess.PIPE
            )
            ctrl_err = None
            try:
                await asyncio.wait_for(qubes.backup.Backup._monitor_process(ctrl_proc, "backup failed"), timeout=1.0)
            except qubes.exc.QubesException as exc:
                ctrl_err = str(exc)
            print(f"[{label}] 9b control (1 KiB stderr): exited cleanly with QubesException len={len(ctrl_err)}")
            assert ctrl_err is not None

            deadlock_proc = await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import sys; sys.stderr.buffer.write(b'X'*(512*1024)); sys.stderr.buffer.flush(); sys.exit(1)",
                stdout=subprocess.DEVNULL, stderr=subprocess.PIPE
            )
            mon_task = asyncio.create_task(qubes.backup.Backup._monitor_process(deadlock_proc, "backup failed"))
            await asyncio.sleep(0.5)
            mid_done = mon_task.done()
            mid_rc = deadlock_proc.returncode
            print(f"[{label}] 9b deadlock (512 KiB stderr at t=0.5s): monitor_done={mid_done}, proc_returncode={mid_rc}")
            assert mid_done is False and mid_rc is None
            mon_task.cancel()
            try:
                await mon_task
            except asyncio.CancelledError:
                pass
            try:
                deadlock_proc.kill()
            except ProcessLookupError:
                pass
            if getattr(deadlock_proc, "_transport", None):
                deadlock_proc._transport.close()
            print(f"[{label}] PASS: reproduced 9a (unbounded stdio + cancel orphan) and 9b (Backup._monitor_process stderr PIPE deadlock)")

    asyncio.run(run())

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
