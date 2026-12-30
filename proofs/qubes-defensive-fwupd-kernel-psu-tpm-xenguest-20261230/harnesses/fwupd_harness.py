#!/usr/bin/env python3
"""Checks of the qubes-fwupd fixes against a fwupd source tree with the patches applied.

VM_TREE    source tree with the patches of the Debian package (debian/patches/series)
DOM0_TREE  source tree with the patches of the RPM spec

Each test fails on the tree without the fix and passes with it.
"""
import errno
import importlib
import os
import pty
import shutil
import stat
import subprocess
import sys
import tempfile
import textwrap
import unittest
from unittest import mock

VM_TREE = os.environ["VM_TREE"]
DOM0_TREE = os.environ["DOM0_TREE"]
SRC = os.path.join(DOM0_TREE, "contrib/qubes/src")
VM_SRC = os.path.join(VM_TREE, "contrib/qubes/src/vms")
sys.path[:0] = [SRC, VM_SRC]
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

import fwupd_download_updates  # noqa: E402
import fwupd_receive_updates  # noqa: E402
import qubes_fwupd_update  # noqa: E402

import importlib.util  # noqa: E402

_spec = importlib.util.spec_from_file_location(
    "qubes_fwupdmgr", os.path.join(SRC, "qubes_fwupdmgr.py")
)
qfwupdmgr = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(qfwupdmgr)


def script(path, text):
    with open(path, "w") as f:
        f.write("#!/bin/sh\n" + textwrap.dedent(text))
    os.chmod(path, 0o755)


def openssl(*args, **kw):
    return subprocess.run(["openssl", *args], check=True, capture_output=True, **kw)


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="fwupd-harness-")
        self.addCleanup(shutil.rmtree, self.tmp)
        self.bin = os.path.join(self.tmp, "bin")
        os.mkdir(self.bin)
        env = mock.patch.dict(os.environ, {"PATH": self.bin + ":" + os.environ["PATH"]})
        env.start()
        self.addCleanup(env.stop)


class JcatDuplicateNames(Base):
    """the Debian VM package must survive two .p7b entries."""

    def test_duplicate_p7b_in_jcat(self):
        meta = os.path.join(self.tmp, "meta")
        os.mkdir(meta)
        script(os.path.join(self.bin, "curl"), """
            while [ "$1" != -o ]; do shift; done
            echo data > "$2"
            """)
        script(os.path.join(self.bin, "jcat-tool"), f"""
            if [ "$1" = info ]; then echo "ID: firmware.xml.gz"; exit 0; fi
            echo data > {meta}/firmware-id.xml.gz.p7b
            echo "Wrote {meta}/firmware-id.xml.gz.p7b"
            echo "Wrote {meta}/firmware-id.xml.gz.p7b"
            """)
        with mock.patch.object(fwupd_download_updates, "FWUPD_VM_METADATA_DIR", meta):
            d = fwupd_download_updates.DownloadData.__new__(fwupd_download_updates.DownloadData)
            d.custom_url = None
            d.metadata_file = os.path.join(meta, "firmware.xml.gz")
            d._download_metadata_jcat()
        self.assertTrue(os.path.exists(d.metadata_file + ".p7b"))


class ReceiveUpdates(Base):
    """untrusted files from the UpdateVM."""

    def setUp(self):
        super().setUp()
        t = self.tmp
        self.vm = os.path.join(t, "vm")
        os.mkdir(self.vm)
        self.dom0 = os.path.join(t, "dom0")
        # certificate authority and a code signing certificate
        openssl("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-subj", "/CN=test-ca",
                "-keyout", f"{t}/ca.key", "-out", f"{t}/ca.pem", "-days", "2")
        openssl("req", "-newkey", "rsa:2048", "-nodes", "-subj", "/CN=signer",
                "-keyout", f"{t}/s.key", "-out", f"{t}/s.csr")
        with open(f"{t}/ext", "w") as f:
            f.write("extendedKeyUsage=codeSigning\nkeyUsage=digitalSignature\n")
        openssl("x509", "-req", "-in", f"{t}/s.csr", "-CA", f"{t}/ca.pem",
                "-CAkey", f"{t}/ca.key", "-CAcreateserial", "-out", f"{t}/s.pem",
                "-days", "2", "-extfile", f"{t}/ext")
        # qvm-run stand-in: runs the cat that follows -- <vm>
        script(os.path.join(self.bin, "qvm-run"), f"""
            while [ "$1" != -- ]; do shift; done
            shift 2
            case "$1" in cat) shift 2; exec cat -- "$1";; esac
            exit 1
            """)
        script(os.path.join(self.bin, "jcat-tool"), """
            if [ "$1" = import ]; then cat "$4" >> "$2"; fi
            """)
        patches = [
            mock.patch.object(fwupd_receive_updates, "FWUPD_DOM0_DIR", self.dom0),
            mock.patch.object(fwupd_receive_updates, "FWUPD_DOM0_UPDATES_DIR", f"{self.dom0}/updates"),
            mock.patch.object(fwupd_receive_updates, "FWUPD_DOM0_UNTRUSTED_DIR", f"{self.dom0}/updates/untrusted"),
            mock.patch.object(fwupd_receive_updates, "FWUPD_DOM0_METADATA_DIR", f"{self.dom0}/metadata"),
            mock.patch.object(fwupd_receive_updates, "FWUPD_VM_METADATA_DIR", f"{self.vm}/meta"),
            mock.patch.object(fwupd_receive_updates, "FWUPD_VM_UPDATES_DIR", f"{self.vm}/updates"),
            mock.patch.object(fwupd_receive_updates, "FWUPD_PKI_P7B", f"{t}/ca.pem"),
            mock.patch.object(fwupd_receive_updates, "create_dirs", lambda *a: [os.makedirs(p, exist_ok=True) for p in a]),
        ]
        for p in patches:
            p.start()
            self.addCleanup(p.stop)
        # older openssl versions do not know the codesign purpose of dom0
        real_openssl = shutil.which("openssl")
        script(os.path.join(self.bin, "openssl"), f"""
            for a in "$@"; do
                shift
                if [ "$a" = codesign ]; then a=any; fi
                set -- "$@" "$a"
            done
            exec {real_openssl} "$@"
            """)
        os.makedirs(f"{self.vm}/meta")
        os.makedirs(f"{self.vm}/updates")
        self.r = fwupd_receive_updates.FwupdReceiveUpdates()

    def put_metadata(self, content, signature=None):
        with open(f"{self.vm}/meta/firmware.xml.xz", "wb") as f:
            f.write(content)
        if signature is None:
            with open(f"{self.tmp}/content", "wb") as f:
                f.write(content)
            signature = openssl("cms", "-sign", "-in", f"{self.tmp}/content", "-signer", f"{self.tmp}/s.pem",
                                "-inkey", f"{self.tmp}/s.key", "-outform", "PEM", "-binary").stdout
        with open(f"{self.vm}/meta/firmware.xml.xz.p7b", "wb") as f:
            f.write(signature)

    def receive(self):
        self.r.handle_metadata_update("sys-net", "https://example.invalid/firmware.xml.xz")

    def test_valid_metadata_is_accepted(self):
        self.put_metadata(b"metadata\n" * 10)
        self.receive()
        self.assertTrue(os.path.exists(f"{self.dom0}/metadata/firmware.xml.xz"))

    def test_text_around_the_signature_is_rejected(self):
        self.put_metadata(b"metadata\n" * 10)
        sig = open(f"{self.vm}/meta/firmware.xml.xz.p7b", "rb").read()
        self.put_metadata(b"metadata\n" * 10, b"untrusted preamble\n" + sig)
        with self.assertRaisesRegex(Exception, "single PEM block"):
            self.receive()

    def test_second_signature_block_is_rejected(self):
        self.put_metadata(b"metadata\n" * 10)
        sig = open(f"{self.vm}/meta/firmware.xml.xz.p7b", "rb").read()
        self.put_metadata(b"metadata\n" * 10, sig + sig)
        with self.assertRaisesRegex(Exception, "single PEM block"):
            self.receive()

    def test_oversized_metadata_is_not_copied(self):
        self.put_metadata(b"x" * (2 * 1024 * 1024))
        with mock.patch.object(fwupd_receive_updates, "MAX_METADATA_SIZE", 1024 * 1024, create=True):
            with self.assertRaisesRegex(Exception, "Copying metadata file failed"):
                self.receive()

    def test_oversized_signature_is_not_copied(self):
        self.put_metadata(b"metadata\n", b"x" * 4096)
        with mock.patch.object(fwupd_receive_updates, "MAX_SIGNATURE_SIZE", 1024, create=True):
            with self.assertRaisesRegex(Exception, "Copying metadata signature failed"):
                self.receive()

    def test_oversized_firmware_is_not_copied(self):
        with open(f"{self.vm}/updates/fw.cab", "wb") as f:
            f.write(b"x" * (2 * 1024 * 1024))
        with mock.patch.object(fwupd_receive_updates, "MAX_FIRMWARE_SIZE", 1024 * 1024, create=True):
            with self.assertRaisesRegex(Exception, "Copying firmware file failed"):
                self.r.handle_fw_update("sys-net", "0" * 64, "fw.cab")

    def test_same_size_same_mtime_file_is_not_equal(self):
        self.put_metadata(b"metadata\n" * 10)
        # openssl stand-in that writes other content of the same size with the same mtime
        script(os.path.join(self.bin, "openssl"), """
            while [ $# -gt 0 ]; do case "$1" in -out) out="$2";; -content) content="$2";; esac; shift; done
            tr 'a-z' 'A-Z' < "$content" > "$out"
            touch -r "$content" "$out"
            echo "CMS Verification successful" >&2
            """)
        with self.assertRaisesRegex(Exception, "does not match original"):
            self.receive()


class FirmwareDownload(Base):
    """qvm-run must get --filter-escape-chars and --no-gui."""

    def test_download_with_stdout_not_a_terminal(self):
        script(os.path.join(self.bin, "qvm-run"), """
            for a in "$@"; do
                case "$a" in
                    --color-output=*) color=1;;
                    --filter-escape-chars) filter=1;;
                esac
            done
            if [ -n "$color" ] && [ -z "$filter" ]; then
                echo "--color-output must be used with --filter-escape-chars" >&2
                exit 2
            fi
            """)
        u = qubes_fwupd_update.FwupdUpdate()
        with mock.patch.object(qubes_fwupd_update, "FWUPD_DOM0_UPDATES_DIR", self.tmp), \
                mock.patch.object(qubes_fwupd_update, "FWUPD_DOM0_DIR", self.tmp), \
                mock.patch.object(u, "_check_updatevm", return_value=True):
            u.download_firmware_updates("https://example.invalid/fw.cab", "0" * 64, whonix=True)


class GetDom0Updates(Base):
    """the pty of _get_dom0_updates."""

    def fwupdmgr(self, status):
        path = os.path.join(self.bin, "fwupdmgr")
        script(path, f"""
            echo '{{"Devices":[]}}'
            exit {status}
            """)
        return path

    def count_fds(self):
        return len(os.listdir("/proc/self/fd"))

    def test_exit_status_2_means_nothing_to_do(self):
        q = qfwupdmgr.QubesFwupdmgr()
        with mock.patch.object(qfwupdmgr, "FWUPDMGR", self.fwupdmgr(2)):
            q._get_dom0_updates()
        self.assertIn("Devices", q.dom0_updates_info)

    def test_failure_is_reported(self):
        q = qfwupdmgr.QubesFwupdmgr()
        with mock.patch.object(qfwupdmgr, "FWUPDMGR", self.fwupdmgr(1)):
            with self.assertRaisesRegex(Exception, "Getting available updates failed"):
                q._get_dom0_updates()

    def test_pty_master_is_closed(self):
        q = qfwupdmgr.QubesFwupdmgr()
        with mock.patch.object(qfwupdmgr, "FWUPDMGR", self.fwupdmgr(0)):
            q._get_dom0_updates()
            before = self.count_fds()
            q._get_dom0_updates()
        self.assertEqual(self.count_fds(), before)

    def test_other_read_errors_are_raised(self):
        q = qfwupdmgr.QubesFwupdmgr()
        real_openpty = pty.openpty

        def write_only_master():
            master, slave = real_openpty()
            os.close(master)
            return os.open("/dev/null", os.O_WRONLY), slave

        with mock.patch.object(qfwupdmgr, "FWUPDMGR", self.fwupdmgr(0)), \
                mock.patch.object(qfwupdmgr.pty, "openpty", write_only_master):
            with self.assertRaises(OSError) as raised:
                q._get_dom0_updates()
        self.assertEqual(raised.exception.errno, errno.EBADF)


if __name__ == "__main__":
    unittest.main(verbosity=2)
