#!/usr/bin/env python3
#
# The Qubes OS Project, http://www.qubes-os.org
#
# Copyright 2021 Norbert Kamiński <norbert.kaminski@3mdeb.com>
#
# SPDX-License-Identifier: LGPL-2.1-or-later
#
import json
import sys
import subprocess
import os
import zlib

from fwupd_common_vm import FwupdVmCommon

FWUPD_VM_DIR = "/home/user/.cache/fwupd"
FWUPD_VM_UPDATES_DIR = os.path.join(FWUPD_VM_DIR, "updates")
FWUPD_VM_METADATA_DIR = os.path.join(FWUPD_VM_DIR, "metadata")
FWUPD_DOWNLOAD_PREFIX = "https://fwupd.org/downloads/"
METADATA_URL = "https://fwupd.org/downloads/firmware.xml.gz"
METADATA_URL_JCAT = "https://fwupd.org/downloads/firmware.xml.gz.jcat"
JCAT_BLOB_KIND_PKCS7 = 3


class DownloadData(FwupdVmCommon):
    def _download_metadata_file(self):
        """Download metadata file"""
        if self.custom_url is None:
            metadata_url = METADATA_URL
        else:
            metadata_url = self.custom_url
        cmd_metadata = ["curl", "-fL", "-o", self.metadata_file, "--", metadata_url]
        p = subprocess.Popen(cmd_metadata)
        p.wait()
        if p.returncode != 0:
            raise Exception("fwupd-qubes: Downloading metadata file failed")
        if not os.path.exists(self.metadata_file):
            raise FileNotFoundError(
                "fwupd-qubes: Downloaded metadata file does not exist"
            )

    def _download_metadata_jcat(self):
        """Download metadata jcat signature"""
        if self.custom_url is None:
            metadata_url = METADATA_URL
        else:
            metadata_url = self.custom_url
        cmd_metadata = [
            "curl",
            "-fL",
            "-o",
            f"{self.metadata_file}.jcat",
            "--",
            f"{metadata_url}.jcat",
        ]
        p = subprocess.Popen(cmd_metadata)
        p.wait()
        if p.returncode != 0:
            raise Exception("fwupd-qubes: Downloading metadata file failed")
        if not os.path.exists(f"{self.metadata_file}.jcat"):
            raise FileNotFoundError(
                "fwupd-qubes: Downloaded metadata file does not exist"
            )
        environ = os.environ.copy()
        environ["LC_ALL"] = "C"
        cmd_info = ["jcat-tool", "info", f"{self.metadata_file}.jcat"]
        info_stdout = subprocess.check_output(cmd_info, env=environ).decode()
        info_id_line = [line for line in info_stdout.splitlines() if "ID:" in line]
        if info_id_line:
            info_id = info_id_line[0].split(":", 1)[1].strip()
        else:
            info_id = None
        if info_id and info_id != os.path.basename(metadata_url):
            # fetch the file referenced in jcat, to workaround CDN being few
            # hours out of sync
            self.custom_url = os.path.dirname(metadata_url) + "/" + info_id
        cmd_export = [
            "jcat-tool",
            f"--prefix={FWUPD_VM_METADATA_DIR}/",
            "--",
            "export",
            f"{self.metadata_file}.jcat",
        ]
        p = subprocess.Popen(cmd_export, stdout=subprocess.PIPE, env=environ)
        stdout, _ = p.communicate()
        if p.returncode != 0:
            raise Exception("fwupd-qubes: Extracting jcat file failed")
        # rename extracted files to match jcat base name, instead of "ID"
        # inside jcat
        #
        # As of 2025-10-11, the jcat file contains two p7b files of the same
        # name, and `jcat-tool export` arbitrarily keeps one of them (the .p7b
        # file is written again below), but we need to avoid crashing here
        # by trying to rename the same file twice.
        paths_already_done = set()
        for line in stdout.decode("ascii").splitlines():
            if not line.startswith("Wrote "):
                continue
            path = line.split(" ", 1)[1]
            if path in paths_already_done:
                continue
            paths_already_done.add(path)
            base_path, ext = os.path.splitext(path)
            if base_path == self.metadata_file:
                continue
            new_path = f"{self.metadata_file}{ext}"
            os.rename(path, new_path)
        self._write_p7b_signatures(
            f"{self.metadata_file}.jcat", f"{self.metadata_file}.p7b"
        )

    def _write_p7b_signatures(self, jcat_path, p7b_path):
        """Store all PKCS#7 signatures from the jcat file in p7b_path.

        The jcat file holds one PKCS#7 signature per signing CA, and
        `jcat-tool export` writes all of them to the same file, so only the
        last one survives. Write them all, last one first: that is the one
        libjcat suggests for compatibility and the one older dom0 code
        checks. dom0 keeps the first one it can verify.
        """
        with open(jcat_path, "rb") as f:
            # zlib (unlike gzip) ignores the bytes the CDN adds after the
            # compressed stream
            decompressor = zlib.decompressobj(16 + zlib.MAX_WBITS)
            jcat = json.loads(decompressor.decompress(f.read()))
        signatures = [
            blob["Data"]
            for item in jcat["Items"]
            for blob in item["Blobs"]
            if blob["Kind"] == JCAT_BLOB_KIND_PKCS7
        ]
        if not signatures:
            return
        with open(p7b_path, "w", encoding="utf-8") as f:
            for signature in reversed(signatures):
                f.write(signature if signature.endswith("\n") else signature + "\n")

    def download_metadata(self, url=None):
        """Downloads default metadata and its signatures"""
        if url is not None:
            self.custom_url = url
            custom_metadata_name = os.path.basename(url)
            self.metadata_file = os.path.join(
                FWUPD_VM_METADATA_DIR, custom_metadata_name
            )
        else:
            self.custom_url = None
            self.metadata_file = os.path.join(FWUPD_VM_METADATA_DIR, "firmware.xml.gz")
        self.validate_vm_dirs()
        self._download_metadata_jcat()
        self._download_metadata_file()

    def download_updates(self, url, sha):
        """
        Downloads update form given url

        Keyword argument:
        url - url address of the update
        """
        self.validate_vm_dirs()
        self.arch_name = os.path.basename(url)
        update_path = os.path.join(FWUPD_VM_UPDATES_DIR, self.arch_name)
        cmd_update = ["curl", "-fL", "-o", update_path, "--", url]
        p = subprocess.Popen(cmd_update)
        p.wait()
        if p.returncode != 0:
            raise Exception("fwupd-qubes: Downloading update file failed")
        if not os.path.exists(update_path):
            raise FileNotFoundError(
                "fwupd-qubes: Downloaded update file does not exist"
            )
        self.check_shasum(update_path, sha)
        print("Update file downloaded successfully")


def main():
    url = None
    sha = None
    dn = DownloadData()
    for arg in sys.argv:
        if "--url=" in arg:
            url = arg.replace("--url=", "")
        if "--sha=" in arg:
            sha = arg.replace("--sha=", "")
    if "--metadata" in sys.argv:
        dn.download_metadata(url=url)
    elif url and sha:
        dn.download_updates(url, sha)
    else:
        raise Exception("Invalid command!!!")


if __name__ == "__main__":
    main()
