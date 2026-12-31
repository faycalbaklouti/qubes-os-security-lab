#!/usr/bin/env python3
"""Restore a v4 backup that lost files, and one whose imports fail.

Usage: backup_restore_integrity.py TREE

TREE holds qubes-core-admin-client. Real encrypted v4 archives are restored
with the real BackupRestore and ExtractWorker3. The qubes.xml of the backup
lists private.img and firewall.xml for the qube. In the first case both files
are removed from the archive, in the second case both are there and both
imports fail. Exit code 1 means a restore ended without an error in at least
one case, 0 means both restores failed.
"""
import io
import logging
import os
import subprocess
import sys
import tarfile
import tempfile

tree = os.path.abspath(sys.argv[1])
sys.path.insert(0, os.path.join(tree, "qubes-core-admin-client"))

import qubesadmin.backup.restore as restore_mod  # noqa: E402
import qubesadmin.exc  # noqa: E402
import qubesadmin.firewall  # noqa: E402

assert restore_mod.__file__.startswith(tree), restore_mod.__file__

QUBES_XML_V4 = (
    '<?xml version="1.0" encoding="utf-8" ?>\n'
    '<qubes version="3.0">\n'
    '  <labels><label id="label-1" color="0xcc0000">red</label></labels>\n'
    '  <properties>\n'
    '    <property name="default_netvm">sys-firewall</property>\n'
    '    <property name="default_template">fedora-41</property>\n'
    '  </properties>\n'
    '  <domains>\n'
    '    <domain id="domain-0" class="AdminVM">\n'
    '      <properties>\n'
    '        <property name="qid">0</property>\n'
    '        <property name="label">red</property>\n'
    '      </properties>\n'
    '      <features><feature name="backup-content">False</feature></features>\n'
    '      <tags/>\n'
    '    </domain>\n'
    '    <domain id="domain-1" class="AppVM">\n'
    '      <properties>\n'
    '        <property name="qid">1</property>\n'
    '        <property name="name">vault-restricted</property>\n'
    '        <property name="label">red</property>\n'
    '        <property name="template">fedora-41</property>\n'
    '        <property name="netvm">sys-firewall</property>\n'
    '      </properties>\n'
    '      <features>\n'
    '        <feature name="backup-content">True</feature>\n'
    '        <feature name="backup-path">vm1/</feature>\n'
    '        <feature name="backup-size">4096</feature>\n'
    '        <feature name="backup-files">private.img firewall.xml</feature>\n'
    '      </features>\n'
    '      <tags/>\n'
    '      <volume-config>\n'
    '        <volume name="private" pool="lvm" vid="qubes_dom0/vm-vault-private"\n'
    '                rw="True" save_on_stop="True" size="2147483648" />\n'
    '      </volume-config>\n'
    '    </domain>\n'
    '  </domains>\n'
    '</qubes>\n'
)

FIREWALL_DROP_XML = (
    b"<QubesFirewallRules><rules><rule><properties>"
    b'<property name="action">drop</property>'
    b"</properties></rule></rules></QubesFirewallRules>\n"
)


def scrypt_encrypt(plaintext: bytes, out_path: str, passphrase: str) -> None:
    proc, pty = restore_mod.launch_proc_with_pty(
        ["scrypt", "enc", "--logN", "10", "-r", "8", "-p", "1", "-", out_path],
        stdin=subprocess.PIPE,
        stdout=None,
        stderr=subprocess.PIPE,
        echo=False,
    )
    for prompt in (b"Please enter passphrase: ", b"Please confirm passphrase: "):
        assert proc.stderr is not None
        actual = proc.stderr.read(len(prompt))
        if actual != prompt:
            raise RuntimeError(f"Unexpected scrypt prompt: {actual!r}")
        pty.write(passphrase.encode("utf-8") + b"\n")
        pty.flush()
    _, err = proc.communicate(plaintext)
    pty.close()
    if proc.returncode != 0:
        raise RuntimeError(f"scrypt enc failed: {err!r}")


def make_inner_tar(member_name: str, content: bytes, compressed: bool = True) -> bytes:
    raw = io.BytesIO()
    mode = "w:gz" if compressed else "w"
    with tarfile.open(fileobj=raw, mode=mode) as tf:
        ti = tarfile.TarInfo(member_name)
        ti.size = len(content)
        tf.addfile(ti, io.BytesIO(content))
    return raw.getvalue()


def build_v4_outer_archive(
    work_dir: str,
    outer_tar_path: str,
    passphrase: str,
    backup_id: str,
    *,
    include_firewall: bool,
    include_private: bool,
) -> None:
    chunk_dir = os.path.join(work_dir, "chunks")
    os.makedirs(chunk_dir, exist_ok=True)
    header_bytes = (
        "version=4\n"
        "hmac-algorithm=scrypt\n"
        "encrypted=True\n"
        "compressed=True\n"
        "compression-filter=gzip\n"
        f"backup-id={backup_id}\n"
    ).encode("ascii")

    hdr_path = os.path.join(chunk_dir, "backup-header")
    with open(hdr_path, "wb") as fh:
        fh.write(header_bytes)
    scrypt_encrypt(header_bytes, hdr_path + ".hmac", f"backup-header!{passphrase}")

    xml_tar = make_inner_tar("qubes.xml", QUBES_XML_V4.encode("utf-8"))
    xml_enc = os.path.join(chunk_dir, "qubes.xml.000.enc")
    scrypt_encrypt(xml_tar, xml_enc, f"{backup_id}!qubes.xml.000!{passphrase}")

    members = [
        ("backup-header", hdr_path),
        ("backup-header.hmac", hdr_path + ".hmac"),
        ("qubes.xml.000.enc", xml_enc),
    ]

    os.makedirs(os.path.join(chunk_dir, "vm1"), exist_ok=True)
    if include_private:
        priv_tar = make_inner_tar("vm1/private.img", b"P" * 4096)
        priv_enc = os.path.join(chunk_dir, "vm1", "private.img.000.enc")
        scrypt_encrypt(priv_tar, priv_enc, f"{backup_id}!vm1/private.img.000!{passphrase}")
        members.append(("vm1/private.img.000.enc", priv_enc))
    else:
        notes_tar = make_inner_tar("vm1/notes.txt", b"restored note")
        notes_enc = os.path.join(chunk_dir, "vm1", "notes.txt.000.enc")
        scrypt_encrypt(notes_tar, notes_enc, f"{backup_id}!vm1/notes.txt.000!{passphrase}")
        members.append(("vm1/notes.txt.000.enc", notes_enc))

    if include_firewall:
        fw_tar = make_inner_tar("vm1/firewall.xml", FIREWALL_DROP_XML)
        fw_enc = os.path.join(chunk_dir, "vm1", "firewall.xml.000.enc")
        scrypt_encrypt(fw_tar, fw_enc, f"{backup_id}!vm1/firewall.xml.000!{passphrase}")
        members.append(("vm1/firewall.xml.000.enc", fw_enc))

    with open(outer_tar_path, "wb") as out_fh:
        for rel_name, _ in members:
            subprocess.run(
                ["tar", "-cO", "--posix", "-C", chunk_dir, rel_name],
                stdout=out_fh,
                check=True,
            )


class FakeDefaultAllowFirewall:
    def __init__(self, fail_on_set: bool = False) -> None:
        self._rules = [qubesadmin.firewall.Rule(None, action="accept")]
        self.fail_on_set = fail_on_set

    @property
    def rules(self):
        return self._rules

    @rules.setter
    def rules(self, new_rules):
        if self.fail_on_set:
            raise RuntimeError("simulated admin.vm.firewall.Set failure")
        self._rules = list(new_rules)


class FakeVolume:
    def __init__(self, name: str, save_on_stop: bool = True, fail_import: bool = False) -> None:
        self.name = name
        self.save_on_stop = save_on_stop
        self.fail_import = fail_import
        self.imported_bytes: bytes | None = None

    def import_data_with_size(self, stream, size: int) -> None:
        data = stream.read()
        if self.fail_import:
            raise RuntimeError(f"simulated ImportWithSize failure ({len(data)}/{size})")
        self.imported_bytes = data

    def import_data(self, stream) -> None:
        data = stream.read()
        if self.fail_import:
            raise RuntimeError("simulated Import failure")
        self.imported_bytes = data


class FakeRestoredVM:
    def __init__(self, name: str, klass: str = "AppVM", fail_fw: bool = False, fail_vol: bool = False) -> None:
        self.name = name
        self.klass = klass
        self.provides_network = klass != "AppVM"
        self.template_for_dispvms = False
        self.features: dict[str, object] = {}
        self.tags: set[str] = set()
        self.devices: dict[str, dict] = {}
        self.firewall = FakeDefaultAllowFirewall(fail_on_set=fail_fw)
        self.volumes = {
            "private": FakeVolume("private", save_on_stop=True, fail_import=fail_vol),
            "root": FakeVolume("root", save_on_stop=False),
        }
        self.notes = ""
        self.netvm = "sys-firewall"
        self.log = logging.getLogger(f"fake.{name}")

    def set_notes(self, notes: str) -> None:
        self.notes = notes


class FakeApp:
    def __init__(self, fail_fw: bool = False, fail_vol: bool = False) -> None:
        self.log = logging.getLogger("fake.app")
        self.fail_fw = fail_fw
        self.fail_vol = fail_vol
        self.default_template = FakeRestoredVM("fedora-41", klass="TemplateVM")
        self.default_netvm = FakeRestoredVM("sys-firewall", klass="AppVM")
        self.default_netvm.provides_network = True
        self.domains: dict[str, FakeRestoredVM] = {
            "dom0": FakeRestoredVM("dom0", klass="AdminVM"),
            "fedora-41": self.default_template,
            "sys-firewall": self.default_netvm,
        }

    def add_new_vm(self, klass: str, name: str, label: str, **kwargs) -> FakeRestoredVM:
        vm = FakeRestoredVM(name, klass=klass, fail_fw=self.fail_fw, fail_vol=self.fail_vol)
        self.domains[name] = vm
        return vm


def restore(include_files, fail_imports):
    with tempfile.TemporaryDirectory() as work:
        archive = os.path.join(work, "backup.tar")
        restore_tmp = os.path.join(work, "restore-tmp")
        os.makedirs(restore_tmp)
        build_v4_outer_archive(
            work,
            archive,
            passphrase="passphrase",
            backup_id="20261231T000000-1234",
            include_firewall=include_files,
            include_private=include_files,
        )
        app = FakeApp(fail_fw=fail_imports, fail_vol=fail_imports)
        restoring = restore_mod.BackupRestore(
            app, archive, None, "passphrase", tmpdir=restore_tmp
        )
        restoring.options.dom0_home = False
        restoring.check_disk_space = lambda: None
        restoring.restore_do(restoring.get_restore_info())
        return app.domains["vault-restricted"]


status = 0
for what, include_files, fail_imports in (
    ("files removed from the archive", False, False),
    ("firewall and volume imports fail", True, True),
):
    try:
        qube = restore(include_files, fail_imports)
    except qubesadmin.exc.QubesException as err:
        print("OK: %s: restore failed: %s" % (what, err))
    else:
        rules = [str(rule.action) for rule in qube.firewall.rules]
        print("FAIL: %s: restore succeeded, firewall rules %s" % (what, rules))
        status = 1
sys.exit(status)
