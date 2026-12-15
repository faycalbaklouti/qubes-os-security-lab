import io
import os
import pathlib
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile

base = pathlib.Path("/srv/qubes-lab/runs/EXP-U8")
src = base / "src"
work3 = base / "work" / "f03_build"
work4 = base / "work" / "f04_build"
out3 = base / "out" / "finding-03"
out4 = base / "out" / "finding-04"

for p in [work3, work4, out3, out4]:
    if p.exists():
        shutil.rmtree(p)
shutil.copytree(src / "qubes-core-admin-client", work3)
shutil.copytree(src / "qubes-core-admin-client", work4)
dist_meta = base / "work" / "dist_meta"
(dist_meta / "qubesadmin-4.3.36.dist-info").mkdir(parents=True, exist_ok=True)
(dist_meta / "qubesadmin-4.3.36.dist-info" / "METADATA").write_text("Metadata-Version: 2.1\nName: qubesadmin\nVersion: 4.3.36\n")
for out in [out3, out4]:
    (out / "poc").mkdir(parents=True)
    (out / "patch").mkdir(parents=True)

# Write standalone verification script for Finding 03 (local outer-tar symlink/FIFO safety in --verify-only & pre-auth)
test_f03 = out3 / "poc" / "test_f03.py"
test_f03.write_text(r'''#!/usr/bin/env python3
import io
import os
import pathlib
import pty
import shutil
import subprocess
import sys
import tarfile
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0, str(REPO))

import qubesadmin.backup.restore as restore_mod
from qubesadmin.exc import QubesException

def scrypt_enc(plaintext: bytes, passphrase: str) -> bytes:
    with tempfile.TemporaryDirectory() as td:
        in_p = os.path.join(td, "in")
        out_p = os.path.join(td, "out")
        pathlib.Path(in_p).write_bytes(plaintext)
        subprocess.run(
            ["scrypt", "enc", "-P", "-t", "0.05", in_p, out_p],
            input=passphrase.encode("utf-8") + b"\n",
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        return pathlib.Path(out_p).read_bytes()

def make_inner_tar_gz(arcname: str, data: bytes) -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tf:
        ti = tarfile.TarInfo(arcname)
        ti.size = len(data)
        tf.addfile(ti, io.BytesIO(data))
    return buf.getvalue()

class DummyVolume:
    def __init__(self, name):
        self.name = name
        self.save_on_stop = True
    def import_data(self, stream):
        stream.read()
    def import_data_with_size(self, stream, size):
        stream.read()

class DummyVM:
    def __init__(self, name, klass="AppVM", label="red", template=None):
        self.name = name
        self.klass = klass
        self.label = label
        self.template = template
        self.template_for_dispvms = False
        self.provides_network = (name == "sys-firewall")
        self.volumes = {"private": DummyVolume("private")}
        self.features = {}
        self.tags = set()
        self.devices = {"pci": {}, "block": {}, "usb": {}}
        self.firewall = type("FW", (), {"rules": []})()
        self.log = __import__("logging").getLogger("dummyvm")
    def set_notes(self, txt):
        pass

class DummyApp:
    def __init__(self):
        self.domains = {
            "dom0": DummyVM("dom0", klass="AdminVM", label="black"),
            "fedora-41-xfce": DummyVM("fedora-41-xfce", klass="TemplateVM", label="black"),
            "sys-firewall": DummyVM("sys-firewall", klass="AppVM", label="green"),
        }
        self.default_template = self.domains["fedora-41-xfce"]
        self.default_dispvm = None
        self.default_netvm = self.domains["sys-firewall"]
        self.log = __import__("logging").getLogger("dummyapp")
    def add_new_vm(self, klass, name, label, pool=None, **kwargs):
        vm = DummyVM(name, klass=klass, label=label, template=kwargs.get("template"))
        self.domains[name] = vm
        return vm

QUXML = b"""<?xml version="1.0" encoding="utf-8" ?>
<qubes version="3">
  <labels><label id="label-1" color="#cc0000">red</label><label id="label-0" color="#000000">black</label></labels>
  <properties><property name="default_template">fedora-41-xfce</property></properties>
  <domains>
    <domain id="domain-0" class="AdminVM">
      <properties><property name="label">label-0</property></properties>
      <features><feature name="backup-content">False</feature></features>
      <tags/>
    </domain>
    <domain id="domain-1" class="AppVM">
      <properties>
        <property name="name">test-restore-vm</property>
        <property name="label">label-1</property>
        <property name="template">fedora-41-xfce</property>
        <property name="netvm">sys-firewall</property>
      </properties>
      <features>
        <feature name="backup-content">1</feature>
        <feature name="backup-path">vm1/</feature>
        <feature name="backup-size">4096</feature>
      </features>
      <tags/>
      <volume-config>
        <volume name="private" pool="lvm" size="10485760" save_on_stop="True" rw="True"/>
      </volume-config>
    </domain>
  </domains>
</qubes>
"""

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as work_td:
        # Bypass 1GB free space check if tmpfs is small
        restore_mod.BackupRestore.check_disk_space = lambda self: None

        # T1: --verify-only symlink overwrite test
        sentinel = pathlib.Path(work_td) / "dom0_sentinel.txt"
        sentinel.write_bytes(b"ORIGINAL_DOM0_FILE_CONTENT\n")

        passphrase = "<redacted>"
        backup_id = "20261212T150000-1234"
        hdr_bytes = (
            f"version=4\nhmac-algorithm=scrypt\nencrypted=True\n"
            f"compressed=True\ncompression-filter=gzip\nbackup-id={backup_id}\n"
        ).encode("ascii")
        hdr_hmac = scrypt_enc(hdr_bytes, f"backup-header!{passphrase}")
        qxml_enc = scrypt_enc(make_inner_tar_gz("qubes.xml", QUXML), f"{backup_id}!qubes.xml.000!{passphrase}")
        priv_enc = scrypt_enc(make_inner_tar_gz("vm1/private.img", b"A" * 512), f"{backup_id}!vm1/private.img.000!{passphrase}")
        # Crafted chunk whose decrypted output will be written to vm1/pwn.000 (which outer tar pre-populated as a symlink to sentinel!)
        pwn_enc = scrypt_enc(b"OVERWRITTEN_DURING_VERIFY_ONLY\n", f"{backup_id}!vm1/pwn.000!{passphrase}")

        archive_t1 = pathlib.Path(work_td) / "verify_symlink.tar"
        with tarfile.open(archive_t1, "w") as tf:
            for name, data in [
                ("backup-header", hdr_bytes),
                ("backup-header.hmac", hdr_hmac),
                ("qubes.xml.000.enc", qxml_enc),
                ("vm1/private.img.000.enc", priv_enc),
            ]:
                ti = tarfile.TarInfo(name)
                ti.size = len(data)
                tf.addfile(ti, io.BytesIO(data))
            # Put vm1/pwn.000.enc BEFORE symlink vm1/pwn.000 -> sentinel:
            # GNU tar extracts both immediately; _restore_vm_data reads nextfile="vm1/pwn.000"
            # while processing filename="vm1/pwn.000.enc", calling scrypt dec -> vm1/pwn.000!
            ti_pwn = tarfile.TarInfo("vm1/pwn.000.enc")
            ti_pwn.size = len(pwn_enc)
            tf.addfile(ti_pwn, io.BytesIO(pwn_enc))
            sym = tarfile.TarInfo("vm1/pwn.000")
            sym.type = tarfile.SYMTYPE
            sym.linkname = str(sentinel)
            tf.addfile(sym)
            ti_end = tarfile.TarInfo("vm1/notes.txt.000.enc")
            notes_enc = scrypt_enc(make_inner_tar_gz("vm1/notes.txt", b"hi"), f"{backup_id}!vm1/notes.txt.000!{passphrase}")
            ti_end.size = len(notes_enc)
            tf.addfile(ti_end, io.BytesIO(notes_enc))

        tmpdir1 = pathlib.Path(work_td) / "tmp1"
        tmpdir1.mkdir()
        app = DummyApp()
        try:
            br = restore_mod.BackupRestore(app, str(archive_t1), None, passphrase, tmpdir=str(tmpdir1))
            br.options.verify_only = True
            ri = br.get_restore_info()
            br.restore_do(ri)
        except QubesException:
            pass

        after_bytes = sentinel.read_bytes()
        if after_bytes == b"ORIGINAL_DOM0_FILE_CONTENT\n":
            print("[PASS] T1_verify_only_no_symlink_overwrite: sentinel untouched")
        else:
            failures += 1
            print(f"[FAIL] T1_verify_only_no_symlink_overwrite: sentinel overwritten with {after_bytes!r}")

        # T2: Pre-authentication FIFO in outer tar (attacker does NOT know passphrase!)
        archive_t2 = pathlib.Path(work_td) / "preauth_fifo.tar"
        with tarfile.open(archive_t2, "w") as tf:
            fifo_ti = tarfile.TarInfo("backup-header")
            fifo_ti.type = tarfile.FIFOTYPE
            tf.addfile(fifo_ti)
            hm_ti = tarfile.TarInfo("backup-header.hmac")
            hm_ti.size = 12
            tf.addfile(hm_ti, io.BytesIO(b"not_scrypt!!"))

        tmpdir2 = pathlib.Path(work_td) / "tmp2"
        tmpdir2.mkdir()
        # Run in child process with 2.5s timeout to prove whether open() hangs on unauthenticated FIFO
        code = (
            f"import sys; sys.path.insert(0, {str(REPO)!r}); "
            f"import qubesadmin.backup.restore as r; "
            f"from qubesadmin.exc import QubesException;\n"
            f"try:\n"
            f"    r.BackupRestore(None, {str(archive_t2)!r}, None, 'wrong-pass', tmpdir={str(tmpdir2)!r})\n"
            f"except QubesException as e:\n"
            f"    print('REJECTED:', e)\n"
        )
        try:
            p2 = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True, timeout=2.5)
            if p2.returncode == 0 and "REJECTED:" in p2.stdout:
                print(f"[PASS] T2_preauth_fifo_rejected_immediately: {p2.stdout.strip()}")
            else:
                failures += 1
                print(f"[FAIL] T2_preauth_fifo_rejected_immediately: rc={p2.returncode} out={p2.stdout!r} err={p2.stderr!r}")
        except subprocess.TimeoutExpired:
            failures += 1
            print("[FAIL] T2_preauth_fifo_rejected_immediately: HUNG >2.5s opening unauthenticated FIFO in backup-header!")

        # T3: Regression - valid format-v4 archive passes --verify-only and full restore
        archive_t3 = pathlib.Path(work_td) / "valid_v4.tar"
        with tarfile.open(archive_t3, "w") as tf:
            for name, data in [
                ("backup-header", hdr_bytes),
                ("backup-header.hmac", hdr_hmac),
                ("qubes.xml.000.enc", qxml_enc),
                ("vm1/private.img.000.enc", priv_enc),
            ]:
                ti = tarfile.TarInfo(name)
                ti.size = len(data)
                tf.addfile(ti, io.BytesIO(data))

        tmpdir3 = pathlib.Path(work_td) / "tmp3"
        tmpdir3.mkdir()
        app3 = DummyApp()
        try:
            br3 = restore_mod.BackupRestore(app3, str(archive_t3), None, passphrase, tmpdir=str(tmpdir3))
            br3.options.verify_only = True
            br3.restore_do(br3.get_restore_info())
            br3b = restore_mod.BackupRestore(app3, str(archive_t3), None, passphrase, tmpdir=str(tmpdir3))
            br3b.restore_do(br3b.get_restore_info())
            assert "test-restore-vm" in app3.domains
            print("[PASS] T3_regression_valid_v4_verify_and_restore: both verify_only and full restore succeeded")
        except Exception as exc:
            failures += 1
            print(f"[FAIL] T3_regression_valid_v4_verify_and_restore: {exc!r}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
''')

# Write standalone verification script for Finding 04 (import_process exitcode & _handle_volume_data error propagation, EVEN WITH PR #545)
test_f04 = out4 / "poc" / "test_f04.py"
test_f04.write_text(r'''#!/usr/bin/env python3
import io
import os
import pathlib
import pty
import subprocess
import sys
import tarfile
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0, str(REPO))

import qubesadmin.backup.restore as restore_mod
from qubesadmin.exc import QubesException

def scrypt_enc(plaintext: bytes, passphrase: str) -> bytes:
    with tempfile.TemporaryDirectory() as td:
        in_p = os.path.join(td, "in")
        out_p = os.path.join(td, "out")
        pathlib.Path(in_p).write_bytes(plaintext)
        subprocess.run(
            ["scrypt", "enc", "-P", "-t", "0.05", in_p, out_p],
            input=passphrase.encode("utf-8") + b"\n",
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        return pathlib.Path(out_p).read_bytes()

def make_inner_tar_raw(arcname: str, data: bytes) -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w") as tf:
        ti = tarfile.TarInfo(arcname)
        ti.size = len(data)
        tf.addfile(ti, io.BytesIO(data))
    return buf.getvalue()

class FailingVolume:
    record_file = None
    def __init__(self, name, should_fail=False):
        self.name = name
        self.save_on_stop = True
        self.should_fail = should_fail
    def import_data(self, stream):
        data = stream.read()
        if self.should_fail:
            raise QubesException("Storage pool thin-pool out of space during import")
        if self.record_file is not None:
            self.record_file.write_text(str(len(data)))
    def import_data_with_size(self, stream, size):
        self.import_data(stream)

class DummyVM:
    def __init__(self, name, klass="AppVM", label="red", template=None, fail_vol=False):
        self.name = name
        self.klass = klass
        self.label = label
        self.template = template
        self.template_for_dispvms = False
        self.provides_network = (name == "sys-firewall")
        self.volumes = {"private": FailingVolume("private", should_fail=fail_vol)}
        self.features = {}
        self.tags = set()
        self.devices = {"pci": {}, "block": {}, "usb": {}}
        self.firewall = type("FW", (), {"rules": []})()
        self.log = __import__("logging").getLogger("dummyvm")
    def set_notes(self, txt):
        pass

class DummyApp:
    def __init__(self, fail_vol=False):
        self.fail_vol = fail_vol
        self.domains = {
            "dom0": DummyVM("dom0", klass="AdminVM", label="black"),
            "fedora-41-xfce": DummyVM("fedora-41-xfce", klass="TemplateVM", label="black"),
            "sys-firewall": DummyVM("sys-firewall", klass="AppVM", label="green"),
        }
        self.default_template = self.domains["fedora-41-xfce"]
        self.default_dispvm = None
        self.default_netvm = self.domains["sys-firewall"]
        self.log = __import__("logging").getLogger("dummyapp")
    def add_new_vm(self, klass, name, label, pool=None, **kwargs):
        vm = DummyVM(name, klass=klass, label=label, template=kwargs.get("template"), fail_vol=self.fail_vol)
        self.domains[name] = vm
        return vm

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as work_td:
        restore_mod.BackupRestore.check_disk_space = lambda self: None
        fake_home = pathlib.Path(work_td) / "dom0_user_home"
        fake_home.mkdir()
        local_user = "testuser"

        # Patch _handle_dom0's pwd/grp/sudo chown lookup so _handle_dom0 extracts into fake_home without needing sudo
        orig_grp = restore_mod.grp.getgrnam
        orig_pwd = restore_mod.pwd.getpwnam
        orig_call = restore_mod.subprocess.call
        restore_mod.grp.getgrnam = lambda name: type("G", (), {"gr_mem": [local_user]})()
        restore_mod.pwd.getpwnam = lambda name: type("P", (), {"pw_dir": str(fake_home)})()
        def safe_call(cmd, *a, **kw):
            if cmd and cmd[0] == "sudo":
                return 0
            return orig_call(cmd, *a, **kw)
        restore_mod.subprocess.call = safe_call

        passphrase = "<redacted>"
        backup_id = "20261212T151000-5678"
        hdr_bytes = (
            f"version=4\nhmac-algorithm=scrypt\nencrypted=True\n"
            f"compressed=False\ncompression-filter=gzip\nbackup-id={backup_id}\n"
        ).encode("ascii")
        hdr_hmac = scrypt_enc(hdr_bytes, f"backup-header!{passphrase}")

        quxml_dom0 = f"""<?xml version="1.0" encoding="utf-8" ?>
<qubes version="3">
  <labels><label id="label-1" color="#cc0000">red</label><label id="label-0" color="#000000">black</label></labels>
  <properties><property name="default_template">fedora-41-xfce</property></properties>
  <domains>
    <domain id="domain-0" class="AdminVM">
      <properties><property name="label">label-0</property></properties>
      <features>
        <feature name="backup-content">1</feature>
        <feature name="backup-path">dom0-home/{local_user}</feature>
        <feature name="backup-size">65536</feature>
      </features>
      <tags/>
    </domain>
    <domain id="domain-1" class="AppVM">
      <properties>
        <property name="name">app-vm1</property>
        <property name="label">label-1</property>
        <property name="template">fedora-41-xfce</property>
        <property name="netvm">sys-firewall</property>
      </properties>
      <features>
        <feature name="backup-content">1</feature>
        <feature name="backup-path">vm1/</feature>
        <feature name="backup-size">8192</feature>
      </features>
      <tags/>
      <volume-config>
        <volume name="private" pool="lvm" size="10485760" save_on_stop="True" rw="True"/>
      </volume-config>
    </domain>
  </domains>
</qubes>
""".encode("utf-8")

        qxml_enc = scrypt_enc(make_inner_tar_raw("qubes.xml", quxml_dom0), f"{backup_id}!qubes.xml.000!{passphrase}")
        home_tar = make_inner_tar_raw(f"{local_user}/important.txt", b"IMPORTANT_SECRET_DATA_" * 1500)
        # Split home_tar across 2 chunks (.000.enc and .001.enc)
        half = len(home_tar) // 2
        home_c0 = scrypt_enc(home_tar[:half], f"{backup_id}!dom0-home/{local_user}.000!{passphrase}")
        home_c1 = scrypt_enc(home_tar[half:], f"{backup_id}!dom0-home/{local_user}.001!{passphrase}")
        priv_enc = scrypt_enc(make_inner_tar_raw("vm1/private.img", b"V" * 4096), f"{backup_id}!vm1/private.img.000!{passphrase}")

        # T1: Attacker without passphrase deletes dom0-home/testuser.001.enc (truncating multi-chunk dom0-home)
        trunc_tar = pathlib.Path(work_td) / "truncated_dom0_home.tar"
        with tarfile.open(trunc_tar, "w") as tf:
            for name, data in [
                ("backup-header", hdr_bytes),
                ("backup-header.hmac", hdr_hmac),
                ("qubes.xml.000.enc", qxml_enc),
                (f"dom0-home/{local_user}.000.enc", home_c0),
                # .001.enc intentionally omitted!
                ("vm1/private.img.000.enc", priv_enc),
            ]:
                ti = tarfile.TarInfo(name)
                ti.size = len(data)
                tf.addfile(ti, io.BytesIO(data))

        tmp1 = pathlib.Path(work_td) / "tmp1"
        tmp1.mkdir()
        app1 = DummyApp(fail_vol=False)
        raised_t1 = False
        try:
            br1 = restore_mod.BackupRestore(app1, str(trunc_tar), None, passphrase, tmpdir=str(tmp1))
            br1.restore_do(br1.get_restore_info())
        except QubesException as e:
            raised_t1 = True
            print(f"[PASS] T1_truncated_multichunk_dom0_home_detected: raised {e}")
        if not raised_t1:
            failures += 1
            print("[FAIL] T1_truncated_multichunk_dom0_home_detected: restore_do() exited 0 silently on truncated dom0-home!")

        # T2: Storage volume import failure during restore_do()
        full_tar = pathlib.Path(work_td) / "full_valid.tar"
        with tarfile.open(full_tar, "w") as tf:
            for name, data in [
                ("backup-header", hdr_bytes),
                ("backup-header.hmac", hdr_hmac),
                ("qubes.xml.000.enc", qxml_enc),
                (f"dom0-home/{local_user}.000.enc", home_c0),
                (f"dom0-home/{local_user}.001.enc", home_c1),
                ("vm1/private.img.000.enc", priv_enc),
            ]:
                ti = tarfile.TarInfo(name)
                ti.size = len(data)
                tf.addfile(ti, io.BytesIO(data))

        tmp2 = pathlib.Path(work_td) / "tmp2"
        tmp2.mkdir()
        app2 = DummyApp(fail_vol=True)
        raised_t2 = False
        try:
            br2 = restore_mod.BackupRestore(app2, str(full_tar), None, passphrase, tmpdir=str(tmp2))
            br2.options.dom0_home = False
            br2.restore_do(br2.get_restore_info())
        except QubesException as e:
            raised_t2 = True
            print(f"[PASS] T2_volume_import_failure_detected: raised {e}")
        if not raised_t2:
            failures += 1
            print("[FAIL] T2_volume_import_failure_detected: restore_do() exited 0 silently when volume.import_data failed!")

        # T3: Regression - complete 2-chunk dom0-home + VM volume restore succeeds cleanly
        fake_home3 = pathlib.Path(work_td) / "dom0_user_home_t3"
        fake_home3.mkdir()
        restore_mod.pwd.getpwnam = lambda name: type("P", (), {"pw_dir": str(fake_home3)})()
        tmp3 = pathlib.Path(work_td) / "tmp3"
        tmp3.mkdir()
        vol_rec = pathlib.Path(work_td) / "vol_bytes.txt"
        FailingVolume.record_file = vol_rec
        app3 = DummyApp(fail_vol=False)
        try:
            br3 = restore_mod.BackupRestore(app3, str(full_tar), None, passphrase, tmpdir=str(tmp3))
            br3.restore_do(br3.get_restore_info())
            assert vol_rec.exists() and int(vol_rec.read_text()) == 4096
            restored_files = list(fake_home3.rglob("important.txt"))
            assert any(p.read_bytes() == b"IMPORTANT_SECRET_DATA_" * 1500 for p in restored_files)
            print("[PASS] T3_regression_full_2chunk_restore: both dom0-home (2 chunks) and VM volume restored intact")
        except Exception as exc:
            failures += 1
            print(f"[FAIL] T3_regression_full_2chunk_restore: {exc!r}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
''')

# Run PRE-FIX for Finding 03 (stock qubes-core-admin-client)
print("=== FINDING 03 PRE-FIX ===")
pre3 = subprocess.run([sys.executable, str(test_f03), str(work3)], capture_output=True, text=True)
print(pre3.stdout)
if pre3.stderr:
    print("STDERR:", pre3.stderr)
assert pre3.returncode != 0 and "TOTAL_FAILURES=" in pre3.stdout, "Expected F03 pre-fix failure!"
(out3 / "poc" / "pre-fix.log").write_text(f"$ python3 test_f03.py qubes-core-admin-client\n{pre3.stdout}{pre3.stderr}EXIT_CODE={pre3.returncode}\n")

# Apply Finding 03 fix to work3/qubesadmin/backup/restore.py
def replace_exact(path: pathlib.Path, old: str, new: str):
    txt = path.read_text()
    assert old in txt, f"Block not found in {path}:\n{old}"
    path.write_text(txt.replace(old, new, 1))

r3 = work3 / "qubesadmin" / "backup" / "restore.py"
replace_exact(
    r3,
    """            tar1_command = ['tar',
                            '-ixv',
                            '--checkpoint=10000',
                            '--checkpoint-action=exec=' + checkpoint_command,
                            '--occurrence=1',
                            '-C', self.tmpdir] + filelist""",
    """            tar1_command = ['tar',
                            '-ixv',
                            '--no-same-owner',
                            '--no-same-permissions',
                            '--checkpoint=10000',
                            '--checkpoint-action=exec=' + checkpoint_command,
                            '--occurrence=1',
                            '-C', self.tmpdir] + filelist""",
)

replace_exact(
    r3,
    """    def _verify_hmac(self, filename: str, hmacfile: str,
                     algorithm: str | None=None) -> bool:""",
    """    def _ensure_regular_in_tmpdir(self, relpath: str,
                                  max_size: int | None=None) -> str:
        '''Ensure *relpath* inside :py:attr:`tmpdir` is a regular non-symlink
        file (not a symlink, FIFO, or device node extracted by outer tar).'''
        base = os.path.realpath(self.tmpdir)
        full = os.path.join(self.tmpdir, relpath)
        norm = os.path.normpath(full)
        if norm != base and not norm.startswith(base + os.sep):
            raise QubesException(f'Path escapes temporary directory: {relpath}')
        cur = base
        for part in os.path.relpath(norm, base).split(os.sep):
            cur = os.path.join(cur, part)
            try:
                st = os.lstat(cur)
            except OSError as err:
                raise QubesException(
                    f'Invalid file in backup archive {relpath}: {err}') from err
            if stat.S_ISLNK(st.st_mode):
                raise QubesException(
                    f'Refusing symlink in outer backup archive: {relpath}')
        if not stat.S_ISREG(st.st_mode):
            raise QubesException(
                f'Refusing non-regular file in outer backup archive: {relpath}')
        if max_size is not None and st.st_size > max_size:
            raise QubesException(
                f'File {relpath} in outer backup archive is too large')
        return norm

    def _verify_hmac(self, filename: str, hmacfile: str,
                     algorithm: str | None=None) -> bool:""",
)

replace_exact(
    r3,
    """        if os.stat(os.path.join(self.tmpdir, hmacfile)).st_size > \\
                HMAC_MAX_SIZE:
            raise QubesException('HMAC file {} too large'.format(
                hmacfile))""",
    """        self._ensure_regular_in_tmpdir(hmacfile, max_size=HMAC_MAX_SIZE)
        max_plain = HEADER_QUBES_XML_MAX_SIZE if filename == HEADER_FILENAME else None
        self._ensure_regular_in_tmpdir(filename, max_size=max_plain)""",
)

replace_exact(
    r3,
    """        fullname = os.path.join(self.tmpdir, filename)
        (origname, _) = os.path.splitext(filename)
        if output:
            fulloutput = os.path.join(self.tmpdir, output)
        else:
            fulloutput = os.path.join(self.tmpdir, origname)""",
    """        fullname = self._ensure_regular_in_tmpdir(filename)
        (origname, _) = os.path.splitext(filename)
        out_rel = output if output else origname
        fulloutput = os.path.join(self.tmpdir, out_rel)
        # Remove any pre-existing file or symlink at fulloutput before scrypt
        # opens it for writing, so outer tar cannot redirect output via symlink.
        if os.path.lexists(fulloutput):
            if os.path.isdir(fulloutput) and not os.path.islink(fulloutput):
                shutil.rmtree(fulloutput)
            else:
                os.unlink(fulloutput)""",
)

replace_exact(
    r3,
    "import shutil\n",
    "import shutil\nimport stat\n",
)

print("=== FINDING 03 POST-FIX + UPSTREAM BACKUP UNIT TESTS ===")
post3 = subprocess.run([sys.executable, str(test_f03), str(work3)], capture_output=True, text=True)
print(post3.stdout)
if post3.stderr:
    print("STDERR:", post3.stderr)
assert post3.returncode == 0, "Expected F03 post-fix pass!"

ut_env = {**os.environ, "PYTHONPATH": f".:{dist_meta}"}
ut3 = subprocess.run([sys.executable, "-m", "unittest", "discover", "-s", "qubesadmin/tests/backup", "-p", "*.py"], cwd=str(work3), env=ut_env, capture_output=True, text=True)
print(ut3.stdout)
assert ut3.returncode == 0, f"Upstream backup tests failed: {ut3.stdout}\n{ut3.stderr}"

(out3 / "poc" / "post-fix.log").write_text(
    f"$ python3 test_f03.py qubes-core-admin-client\n{post3.stdout}{post3.stderr}EXIT_CODE={post3.returncode}\n\n"
    f"$ pytest -q qubesadmin/tests/backup\n{ut3.stdout}{ut3.stderr}EXIT_CODE={ut3.returncode}\n"
)
(out3 / "patch" / "qubes-core-admin-client-outer-tar-safety.patch").write_text(
    subprocess.check_output(["git", "-C", str(work3), "diff"], text=True)
)

# Now test Finding 04: first run PRE-FIX on stock (and note PR #545 has identical cleanup_tar2 / _handle_volume_data gap!)
print("=== FINDING 04 PRE-FIX ===")
pre4 = subprocess.run([sys.executable, str(test_f04), str(work4)], capture_output=True, text=True)
print(pre4.stdout)
if pre4.stderr:
    print("STDERR:", pre4.stderr)
assert pre4.returncode != 0 and "TOTAL_FAILURES=" in pre4.stdout, "Expected F04 pre-fix failure!"
(out4 / "poc" / "pre-fix.log").write_text(f"$ python3 test_f04.py qubes-core-admin-client\n{pre4.stdout}{pre4.stderr}EXIT_CODE={pre4.returncode}\n")

r4 = work4 / "qubesadmin" / "backup" / "restore.py"
replace_exact(
    r4,
    """        self.tar2_stderr = []
        self.compression_filter = compression_filter""",
    """        self.tar2_stderr = []
        self.compression_filter = compression_filter
        self.failed_files: list[str | None] = []""",
)

replace_exact(
    r4,
    """        try:
            _fix_threading_after_fork()
            self.__run__()
        except Exception:""",
    """        try:
            _fix_threading_after_fork()
            self.__run__()
            if self.failed_files:
                raise QubesException('Failed to extract: {}'.format(', '.join(
                    str(f) for f in dict.fromkeys(self.failed_files))))
        except Exception:""",
)

replace_exact(
    r4,
    """        if wait:
            self.tar2_process.wait()
            if self.import_process is not None:
                self.import_process.join()
        elif self.tar2_process.poll() is None:
            return
        self.collect_tar_output()
        if self.tar2_process.stderr:
            self.tar2_process.stderr.close()
        if self.tar2_process.returncode != 0:
            self.log.error(
                "ERROR: unable to extract files for %s, tar "
                "output:\\n  %s",
                    self.tar2_current_file,
                    "\\n  ".join(self.tar2_stderr))
        else:
            # Finished extracting the tar file
            # if that was whole-directory archive, handle
            # relocated files now
            assert self.tar2_current_file is not None
            inner_name = self.tar2_current_file.rsplit('.', 1)[0] \\
                .replace(self.base_dir + '/', '')
            if os.path.basename(inner_name) == '.':
                self.handle_dir(
                    os.path.dirname(inner_name))
            self.tar2_current_file = None
        self.tar2_process = None""",
    """        import_failed = False
        if wait:
            self.tar2_process.wait()
            if self.import_process is not None:
                self.import_process.join()
                import_failed = self.import_process.exitcode != 0
                self.import_process = None
        elif self.tar2_process.poll() is None:
            return
        elif self.import_process is not None:
            self.import_process.join()
            import_failed = self.import_process.exitcode != 0
            self.import_process = None
        self.collect_tar_output()
        if self.tar2_process.stderr:
            self.tar2_process.stderr.close()
        if self.tar2_process.returncode != 0 or import_failed:
            self.log.error(
                "ERROR: unable to extract files for %s (tar=%s, import_failed=%s), tar "
                "output:\\n  %s",
                    self.tar2_current_file,
                    self.tar2_process.returncode,
                    import_failed,
                    "\\n  ".join(self.tar2_stderr))
            if not terminate:
                self.failed_files.append(self.tar2_current_file)
        else:
            # Finished extracting the tar file
            # if that was whole-directory archive, handle
            # relocated files now
            assert self.tar2_current_file is not None
            inner_name = self.tar2_current_file.rsplit('.', 1)[0] \\
                .replace(self.base_dir + '/', '')
            if os.path.basename(inner_name) == '.':
                self.handle_dir(
                    os.path.dirname(inner_name))
            self.tar2_current_file = None
        self.tar2_process = None""",
)

replace_exact(
    r4,
    """            self.log.error('Error while processing \\'%s\\': %s',
                self.tar2_current_file, details)
            self.cleanup_tar2(wait=True, terminate=True)""",
    """            self.log.error('Error while processing \\'%s\\': %s',
                self.tar2_current_file, details)
            self.failed_files.append(self.tar2_current_file)
            self.cleanup_tar2(wait=True, terminate=True)""",
)

replace_exact(
    r4,
    """        except Exception as err:  # pylint: disable=broad-except
            self.log.error('Failed to restore volume %s (size %s) of VM %s: %s',
                volume.name, file_size, vm.name, err)""",
    """        except Exception as err:  # pylint: disable=broad-except
            self.log.error('Failed to restore volume %s (size %s) of VM %s: %s',
                volume.name, file_size, vm.name, err)
            raise""",
)

print("=== FINDING 04 POST-FIX + UPSTREAM BACKUP UNIT TESTS ===")
post4 = subprocess.run([sys.executable, str(test_f04), str(work4)], capture_output=True, text=True)
print(post4.stdout)
if post4.stderr:
    print("STDERR:", post4.stderr)
assert post4.returncode == 0, "Expected F04 post-fix pass!"

ut4 = subprocess.run([sys.executable, "-m", "unittest", "discover", "-s", "qubesadmin/tests/backup", "-p", "*.py"], cwd=str(work4), env=ut_env, capture_output=True, text=True)
print(ut4.stdout)
assert ut4.returncode == 0, f"Upstream backup tests failed: {ut4.stdout}\n{ut4.stderr}"

(out4 / "poc" / "post-fix.log").write_text(
    f"$ python3 test_f04.py qubes-core-admin-client\n{post4.stdout}{post4.stderr}EXIT_CODE={post4.returncode}\n\n"
    f"$ pytest -q qubesadmin/tests/backup\n{ut4.stdout}{ut4.stderr}EXIT_CODE={ut4.returncode}\n"
)
(out4 / "patch" / "qubes-core-admin-client-import-exitcode.patch").write_text(
    subprocess.check_output(["git", "-C", str(work4), "diff"], text=True)
)
print("FINDINGS 03 AND 04 VERIFIED CLEANLY!")
