#!/usr/bin/env python3
import asyncio
import os
import pathlib
import shutil
import sys
import tempfile
from unittest import mock

repo_root = pathlib.Path(sys.argv[1]).resolve()
mode = sys.argv[2]  # "pre" or "post"
sys.path.insert(0, str(repo_root))

from qubespdfconverter import client

# Create tmpdir on /dev/shm (tmpfs) and victim workdir on /var/tmp (ext4) to guarantee real EXDEV
shm_base = "/dev/shm" if os.path.isdir("/dev/shm") else "/tmp"
with tempfile.TemporaryDirectory(dir=shm_base, prefix="u12-shm-") as td_shm, \
     tempfile.TemporaryDirectory(dir="/var/tmp", prefix="u12-ext4-") as td_disk:
    dev_shm = os.stat(td_shm).st_dev
    dev_disk = os.stat(td_disk).st_dev
    print(f"[{mode}] st_dev(shm)={dev_shm} st_dev(disk)={dev_disk} cross_fs={dev_shm != dev_disk}")

    bundle = pathlib.Path(td_disk) / "untrusted_bundle"
    bundle.mkdir()
    canary = pathlib.Path(td_disk) / "vault_canary.txt"
    canary.write_text("ORIGINAL_VAULT_CONTENT\n")

    src_pdf = bundle / "report.pdf"
    src_pdf.write_bytes(b"%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n")
    # Attacker-planted symlink inside untrusted archive directory
    planted_link = bundle / "report.trusted.pdf"
    planted_link.symlink_to(canary)

    job = client.Job(src_pdf, 0)
    fake_out = pathlib.Path(td_shm) / "report.trusted.pdf"
    fake_out.write_bytes(b"%PDF-1.3\nSANITIZED_OUTPUT_OVERWRITE\n%%EOF\n")
    job.output = fake_out
    job.base = mock.MagicMock()
    job.base.sanitize = mock.AsyncMock(return_value=None)
    job.proc = mock.MagicMock()
    job.proc.returncode = 0
    job.proc.wait = mock.AsyncMock(return_value=0)

    archive_dir = pathlib.Path(td_disk) / "archive"
    err_raised = None
    try:
        asyncio.run(job._start(archive_dir, depth=4, in_place=False))
    except Exception as exc:
        err_raised = f"{type(exc).__name__}: {exc}"

    after_content = canary.read_bytes()
    overwritten = (after_content != b"ORIGINAL_VAULT_CONTENT\n")
    print(f"[{mode}] err_raised={err_raised!r} canary_overwritten={overwritten}")

    if mode == "pre":
        assert overwritten, "Expected pre-fix cross-FS shutil.move to follow symlink and overwrite canary"
    else:
        assert err_raised is not None and not overwritten, "Post-fix must reject symlink destination and preserve canary"

        # Regression check: normal directory without symlink succeeds
        clean_dir = pathlib.Path(td_disk) / "clean_bundle"
        clean_dir.mkdir()
        clean_pdf = clean_dir / "clean.pdf"
        clean_pdf.write_bytes(b"%PDF-1.4\n%%EOF\n")
        job2 = client.Job(clean_pdf, 0)
        fake_out2 = pathlib.Path(td_shm) / "clean.trusted.pdf"
        fake_out2.write_bytes(b"%PDF-1.3\nCLEAN_TRUSTED\n%%EOF\n")
        job2.output = fake_out2
        job2.base = mock.MagicMock()
        job2.base.sanitize = mock.AsyncMock(return_value=None)
        job2.proc = mock.MagicMock()
        job2.proc.returncode = 0
        job2.proc.wait = mock.AsyncMock(return_value=0)
        asyncio.run(job2._start(archive_dir, depth=4, in_place=False))
        assert (clean_dir / "clean.trusted.pdf").read_bytes() == b"%PDF-1.3\nCLEAN_TRUSTED\n%%EOF\n"
        print(f"[{mode}] regression_clean_convert=PASS")
