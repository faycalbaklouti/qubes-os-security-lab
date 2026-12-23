import asyncio, logging, os, shutil, signal, sys, tempfile, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.api.admin
import qubes.backup
import qubes.config
import qubes.exc
import qubes.vm.qubesvm

print(f"Loaded admin.py from: {qubes.api.admin.__file__}")
print(f"Loaded backup.py from: {qubes.backup.__file__}")

work_tmp = tempfile.mkdtemp(prefix=f"h09_{rel}_", dir="<lanes>/QUBES-HARNESS-BATCH7/work")
fake_xml = os.path.join(work_tmp, "qubes.xml")
with open(fake_xml, "w") as f:
    f.write("<qubes/>")

async def call_no_payload(fn):
    if rel == "r43":
        return await fn(b"")
    return await fn()

async def test_part_a():
    prof_dir = os.path.join(work_tmp, "profiles")
    os.makedirs(prof_dir, exist_ok=True)
    with open(os.path.join(prof_dir, "testprof.conf"), "w") as f:
        f.write("include:\n  - work\ndestination_vm: dom0\ndestination_path: /tmp\npassphrase_vm: vault-pass\n")
    orig_prof_dir = qubes.config.backup_profile_dir
    qubes.config.backup_profile_dir = prof_dir

    pass_started = asyncio.Event()
    pass_release = asyncio.Event()
    pass_calls = 0

    class HangingPassVM:
        name = "vault-pass"
        async def run_service_for_stdio(self, svc, **kw):
            nonlocal pass_calls
            pass_calls += 1
            pass_started.set()
            await pass_release.wait()
            return (b"   \n", b"")

    class DummyDomains(dict):
        def __iter__(self):
            return iter(self.values())

    dom0 = types.SimpleNamespace(name="dom0", qid=0)
    work = types.SimpleNamespace(name="work", qid=2, include_in_backups=True, is_running=lambda: False, volumes={})
    app = types.SimpleNamespace(domains=DummyDomains(), fire_event=lambda *a, **kw: None, store=fake_xml)
    app.domains["dom0"] = dom0
    app.domains["work"] = work
    app.domains["vault-pass"] = HangingPassVM()

    def mk_api(method_name):
        api = qubes.api.admin.QubesAdminAPI.__new__(qubes.api.admin.QubesAdminAPI)
        api.app = app
        api.src = dom0
        api.dest = dom0
        api.arg = "testprof"
        api.method = method_name
        api.fire_event_for_permission = lambda **kw: []
        return api

    try:
        exec_task1 = asyncio.create_task(call_no_payload(mk_api("admin.backup.Execute").backup_execute))
        await asyncio.wait_for(pass_started.wait(), timeout=5)
        try:
            await call_no_payload(mk_api("admin.backup.Cancel").backup_cancel)
            raise AssertionError("Expected backup_cancel to fail while stuck in _load_backup_profile")
        except qubes.exc.QubesException as e:
            print(f"A1. admin.backup.Cancel while passphrase_vm hangs -> {type(e).__name__}: {e} (running_backups={list(app.api_admin_running_backups.keys())})")
            assert "not running" in str(e)

        exec_task2 = asyncio.create_task(call_no_payload(mk_api("admin.backup.Execute").backup_execute))
        await asyncio.sleep(0.05)
        print(f"A2. Concurrent second backup_execute NOT blocked by BackupAlreadyRunningError -> pass_calls={pass_calls}")
        assert pass_calls == 2

        exec_task1.cancel()
        exec_task2.cancel()
        await asyncio.gather(exec_task1, exec_task2, return_exceptions=True)

        async def fake_run_service(self_vm, *a, **kw):
            return await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import sys; sys.stdout.buffer.write(b'P' * (8*1024*1024))",
                stdin=kw.get("stdin"), stdout=kw.get("stdout"), stderr=kw.get("stderr")
            )
        dummy_vm = types.SimpleNamespace(run_service=types.MethodType(fake_run_service, object()))
        out, _ = await qubes.vm.qubesvm.QubesVM.run_service_for_stdio(dummy_vm, "qubes.BackupPassphrase+testprof")
        print(f"A3. passphrase_vm unbounded stdout buffered {len(out)} bytes in qubesd RAM")
        assert len(out) == 8 * 1024 * 1024

        pt = os.path.join(work_tmp, "plain.bin")
        ct = os.path.join(work_tmp, "enc.bin")
        dt = os.path.join(work_tmp, "dec.bin")
        with open(pt, "wb") as f:
            f.write(b"QUBES-DOMAIN-SEP-TEST")

        p_enc = await qubes.backup.launch_scrypt("enc", pt, ct, b"backup-header!ignored\x15REAL")
        rc = await asyncio.wait_for(p_enc.wait(), timeout=15)
        p_enc.pty.close()
        assert rc == 0
        p_dec = await qubes.backup.launch_scrypt("dec", ct, dt, b"REAL")
        rc2 = await asyncio.wait_for(p_dec.wait(), timeout=15)
        p_dec.pty.close()
        assert rc2 == 0 and open(dt, "rb").read() == b"QUBES-DOMAIN-SEP-TEST"
        print("A4. Real /usr/bin/scrypt PTY VKILL (0x15) CONFIRMED: 'backup-header!ignored\\x15REAL' decrypted cleanly with bare 'REAL'!")

        ct_susp = os.path.join(work_tmp, "enc_susp.bin")
        p_susp = await qubes.backup.launch_scrypt("enc", pt, ct_susp, b"abc\x1adef")
        try:
            await asyncio.wait_for(p_susp.wait(), timeout=1.0)
            raise AssertionError("Expected SIGTSTP hang on 0x1a")
        except asyncio.TimeoutError:
            print(f"A4. Real /usr/bin/scrypt PTY VSUSP (0x1a) CONFIRMED: scrypt pid={p_susp.pid} suspended and hung past timeout!")
        finally:
            try:
                os.kill(p_susp.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            await p_susp.wait()
            p_susp.pty.close()
    finally:
        qubes.config.backup_profile_dir = orig_prof_dir

async def test_part_b():
    spawned_procs = []

    class StalledTargetVM:
        name = "sys-usb-evil"
        async def run_service(self, svc, stdin=None, stdout=None, stderr=None, **kw):
            p = await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import time; time.sleep(60)",
                stdin=stdin, stdout=stdout, stderr=stderr,
            )
            spawned_procs.append(p)
            return p

    b = qubes.backup.Backup.__new__(qubes.backup.Backup)
    b.app = types.SimpleNamespace(save=lambda: None, domains={}, store=fake_xml)
    b.log = logging.getLogger("backup")
    b.target_vm = StalledTargetVM()
    b.target_dir = "/mnt/backup"
    b.compressed = False
    b.compression_filter = "gzip"
    b.passphrase = "testpass"
    b.passphrase_binary = b"testpass"
    b.encrypted = False
    b.hmac_algorithm = "sha512"
    b.crypto_algorithm = "aes-256-cbc"
    b.progress_callback = None
    b.total_backup_bytes = 1024
    b.vms_for_backup = []
    b.tmpdir = None
    b._files_to_backup = {}

    async def fake_prepare_header(self_b, output_queue=None):
        p = os.path.join(self_b.tmpdir, "backup-header")
        with open(p, "wb") as f:
            f.write(b"HEADER")
        return ["backup-header"]

    async def fake_wrap_and_send(self_b, files, output_queue):
        for idx in range(12):
            fn = f"chunk_{idx:02d}"
            with open(os.path.join(self_b.tmpdir, fn), "wb") as f:
                f.write(b"C" * 131072)
            await output_queue.put(fn)

    b._prepare_backup_header = types.MethodType(fake_prepare_header, b)
    b._wrap_and_send_files = types.MethodType(fake_wrap_and_send, b)
    b.write_backup_header = lambda path: open(path, "wb").write(b"HDR")
    b.get_files_to_backup = lambda: {}

    backup_task = asyncio.create_task(b.backup_do())
    await asyncio.sleep(0.5)
    tmpdir_path = b.tmpdir
    chunks_before = sorted(os.listdir(tmpdir_path)) if tmpdir_path and os.path.exists(tmpdir_path) else []

    backup_task.cancel()
    try:
        await asyncio.wait_for(asyncio.shield(backup_task), timeout=1.5)
        raise AssertionError("Expected backup_do to stay hung after single admin.backup.Cancel")
    except asyncio.TimeoutError:
        tmpdir_exists = os.path.exists(tmpdir_path)
        chunks_after = sorted(os.listdir(tmpdir_path)) if tmpdir_exists else []
        print(f"B1. Stalled target_vm CONFIRMED: backup_do() stayed HUNG after admin.backup.Cancel! tmpdir_exists={tmpdir_exists}, pinned_files={len(chunks_after)} (before={len(chunks_before)})")
        assert tmpdir_exists and len(chunks_after) > 0
    finally:
        for p in spawned_procs:
            try:
                p.kill()
            except ProcessLookupError:
                pass
        try:
            await asyncio.wait_for(backup_task, timeout=3.0)
        except BaseException:
            pass
        if tmpdir_path and os.path.exists(tmpdir_path):
            shutil.rmtree(tmpdir_path, ignore_errors=True)

    class EarlyExitTargetVM:
        name = "sys-usb-early-exit"
        async def run_service(self, svc, stdin=None, stdout=None, stderr=None, **kw):
            p = await asyncio.create_subprocess_exec(
                sys.executable, "-c", "import sys; sys.exit(0)",
                stdin=stdin, stdout=stdout, stderr=stderr,
            )
            await p.wait()
            return p

    b2 = qubes.backup.Backup.__new__(qubes.backup.Backup)
    b2.app = types.SimpleNamespace(save=lambda: None, domains={}, store=fake_xml)
    b2.log = logging.getLogger("backup2")
    b2.target_vm = EarlyExitTargetVM()
    b2.target_dir = "/mnt/backup"
    b2.compressed = False
    b2.passphrase = "testpass"
    b2.encrypted = False
    b2.progress_callback = None
    b2.total_backup_bytes = 0
    b2.vms_for_backup = []
    b2.tmpdir = None
    b2._files_to_backup = {}
    b2._prepare_backup_header = types.MethodType(fake_prepare_header, b2)
    b2.write_backup_header = lambda path: open(path, "wb").write(b"HDR")
    b2.get_files_to_backup = lambda: {}
    try:
        await b2.backup_do()
        raise AssertionError("Expected BrokenPipeError on early target_vm exit")
    except BrokenPipeError as e:
        leaked = b2.tmpdir and os.path.exists(b2.tmpdir)
        print(f"B2. Early target_vm exit CONFIRMED: unhandled BrokenPipeError ({e}), tmpdir leaked on disk={leaked}")
        assert leaked
        if leaked:
            shutil.rmtree(b2.tmpdir, ignore_errors=True)

async def main():
    try:
        await test_part_a()
        await test_part_b()
    finally:
        shutil.rmtree(work_tmp, ignore_errors=True)

asyncio.run(main())
print(f"PASS [{rel}]: Q43-D-0055-02 + Q43-D-0042-02 REPRODUCED")
