#!/usr/bin/env python3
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
