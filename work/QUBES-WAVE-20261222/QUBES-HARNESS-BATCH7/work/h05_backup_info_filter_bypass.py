import sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.backup
import qubes.api.admin

print(f"Loaded backup.py from: {qubes.backup.__file__}")
print(f"backup_info api_method_scope={getattr(qubes.api.admin.QubesAdminAPI.backup_info, 'api_method_scope', None)!r}")

class FakeVol:
    snapshots_disabled = False

class FakeVM:
    def __init__(self, qid, name, running=False, updateable=False):
        self.qid = qid
        self.name = name
        self._running = running
        self.updateable = updateable
        self.volumes = {"private": FakeVol()}
    def is_running(self):
        return self._running

allowed_vm = FakeVM(2, "allowed-vm", running=False)
secret_vault = FakeVM(3, "secret-vault", running=True)
unselected_allowed = FakeVM(4, "unselected-allowed", running=False)
unselected_secret = FakeVM(5, "unselected-secret", running=False)

b = qubes.backup.Backup.__new__(qubes.backup.Backup)
b.tmpdir = None
b.vms_for_backup = [allowed_vm, secret_vault]
b.total_backup_bytes = 10 * 1024 * 1024 + 500 * 1024 * 1024
b._files_to_backup = {
    2: qubes.backup.Backup.VMToBackup(allowed_vm, [types.SimpleNamespace(size=10 * 1024 * 1024)], 10 * 1024 * 1024),
    3: qubes.backup.Backup.VMToBackup(secret_vault, [types.SimpleNamespace(size=500 * 1024 * 1024)], 500 * 1024 * 1024),
}

filtered_domains = [allowed_vm, unselected_allowed]
summary = b.get_backup_summary(filtered_domains=filtered_domains)
print(summary)

assert "secret-vault" in summary
assert "The VM is running" in summary
assert "510.0 MiB" in summary
assert "unselected-allowed" in summary
assert "unselected-secret" not in summary
print(f"CONFIRMED: secret-vault (name, size 500.0 MiB, running state, 510.0 MiB total) leaked despite exclusion from filtered_domains!")
print(f"PASS [{rel}]: Q43-D-0041-02 REPRODUCED")
