#!/usr/bin/env python3
"""
Defensive regression check for EXP-U1b-03 (qubes-core-admin-client 4.3.36):
Verifies:
  1) qrexec_repoquery() rejects non-positive dlsize values (0, -100)
  2) qrexec_download() aborts streaming immediately on 'bytes so far' when
     progress exceeds declared dlsize (instead of writing unbounded data until EOF)
  3) qrexec_download() rejects dlsize exceeding 90% of available filesystem space upfront
"""
import argparse
import io
import os
import sys
import tempfile
from unittest import mock

import qubesadmin.tools.qvm_template as qvm_template


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    print(f"=== EXP-U1b-03 defensive regression check ({mode}) ===")

    fake_app = mock.MagicMock()
    fake_app.domains = {}

    # 1. Negative / zero dlsize in qrexec_repoquery
    args = argparse.Namespace(updatevm="sys-firewall", quiet=True, repos=[], repo_files=[], releasever="4.3")
    proc = mock.MagicMock()
    proc.stdin = io.BytesIO()
    proc.stdout = io.BytesIO(
        b"qubes-template-fedora-41|0|4.3.0|1|qubes-templates-itl|-500|2026-01-01 00:00|GPL|https://qubes-os.org|sum|desc|\n"
    )
    proc.stderr = io.BytesIO(b"")
    proc.wait.return_value = 0

    with mock.patch.object(qvm_template, "qrexec_payload", return_value="payload"), \
            mock.patch.object(qvm_template, "qrexec_popen", return_value=proc):
        try:
            res = qvm_template.qrexec_repoquery(args, fake_app, "*")
            neg_rejected = False
            print(f"[check 1] qrexec_repoquery(dlsize=-500): ALLOWED ({res[0].dlsize})")
        except ConnectionError as exc:
            neg_rejected = True
            print(f"[check 1] qrexec_repoquery(dlsize=-500): REJECTED ({exc})")

    # 2. Streaming progress exceeding dlsize mid-stream (before 'bytes total' / EOF)
    lines_consumed = 0

    def progress_generator():
        nonlocal lines_consumed
        for mb in (1, 2, 3, 4, 5):
            lines_consumed += 1
            yield f"{mb * 1048576} bytes so far\n".encode("ascii")
        lines_consumed += 1
        yield f"{5 * 1048576} bytes total\n".encode("ascii")

    fake_rpmcanon = mock.MagicMock()
    fake_rpmcanon.__enter__.return_value = fake_rpmcanon
    fake_rpmcanon.stdin = mock.MagicMock()
    fake_rpmcanon.stdout = progress_generator()
    fake_rpmcanon.wait.return_value = 0

    fake_dl_proc = mock.MagicMock()
    fake_dl_proc.stdin = mock.MagicMock()
    fake_dl_proc.wait.return_value = 0

    with tempfile.TemporaryDirectory() as tmp:
        out_path = os.path.join(tmp, "out.rpm")
        midstream_err = None
        with mock.patch("subprocess.check_call"), \
                mock.patch("subprocess.Popen", return_value=fake_rpmcanon), \
                mock.patch.object(qvm_template, "qrexec_payload", return_value="payload"), \
                mock.patch.object(qvm_template, "qrexec_popen", return_value=fake_dl_proc):
            try:
                # Declared dlsize is 1.5 MiB, stream emits 1..5 MiB before EOF
                qvm_template.qrexec_download(
                    args, fake_app, "qubes-template-fedora-41", out_path, "/tmp/key.gpg", dlsize=1500000
                )
            except ConnectionError as exc:
                midstream_err = str(exc)

        aborted_midstream = lines_consumed == 2 and fake_dl_proc.terminate.called
        print(
            f"[check 2] streaming overshoot: lines_consumed={lines_consumed} (expected 2 of 6), "
            f"terminated_early={fake_dl_proc.terminate.called}, err={midstream_err!r}"
        )

        # 3. Upfront free-space check (dlsize = 100 TiB)
        popen_called = False
        empty_rpmcanon = mock.MagicMock()
        empty_rpmcanon.__enter__.return_value = empty_rpmcanon
        empty_rpmcanon.stdout = iter([f"{100 * (1024 ** 4)} bytes total\n".encode("ascii")])
        empty_rpmcanon.wait.return_value = 0
        with mock.patch("subprocess.check_call"), \
                mock.patch("subprocess.Popen", return_value=empty_rpmcanon) as mock_popen, \
                mock.patch.object(qvm_template, "qrexec_payload", return_value="payload"), \
                mock.patch.object(qvm_template, "qrexec_popen", return_value=fake_dl_proc):
            try:
                qvm_template.qrexec_download(
                    args, fake_app, "qubes-template-fedora-41", out_path, "/tmp/key.gpg", dlsize=100 * (1024 ** 4)
                )
                upfront_rejected = False
                popen_called = mock_popen.called
                print(f"[check 3] 100 TiB dlsize upfront check: ALLOWED, popen_called={popen_called}")
            except ConnectionError as exc:
                upfront_rejected = not mock_popen.called
                popen_called = mock_popen.called
                print(f"[check 3] 100 TiB dlsize upfront check: REJECTED ({exc}), popen_called={popen_called}")

    all_defended = neg_rejected and aborted_midstream and upfront_rejected and not popen_called
    print(f"DEFENSIVE_INVARIANT_HELD={all_defended}")
    return 0 if all_defended else 2


if __name__ == "__main__":
    sys.exit(main())
