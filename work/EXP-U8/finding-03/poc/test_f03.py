#!/usr/bin/env python3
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
