#!/usr/bin/env python3
"""
Defensive regression check for EXP-U1b-01 (qubes-core-admin-client 4.3.36):
Verifies symlink handling in extract_rpm() and qvm-template-postprocess,
template name validation against VM_NAME_RE, and IPv4 validation in validate_ip(),
using only isolated temporary files inside tempfile.TemporaryDirectory().
"""
import io
import os
import subprocess
import sys
import tempfile
from unittest import mock

import qubesadmin.exc
import qubesadmin.tools.qvm_template as qvm_template
import qubesadmin.tools.qvm_template_postprocess as postprocess


def build_dummy_rpm_with_symlink(workdir: str, link_name: str, target_file: str) -> str:
    """Build a minimal local test RPM containing a symlink entry inside /var/lib/qubes/vm-templates/testtpl/."""
    os.makedirs(workdir, exist_ok=True)
    spec_path = os.path.join(workdir, "testtpl.spec")
    with open(spec_path, "w", encoding="utf-8") as fp:
        fp.write(
            f"""%define _rpmdir {workdir}/rpms
%define _build_id_links none
Name: qubes-template-testtpl
Version: 1.0
Release: 1
Summary: Defensive symlink regression test package
License: GPLv2+
BuildArch: noarch

%description
Defensive regression test package.

%install
mkdir -p $RPM_BUILD_ROOT/var/lib/qubes/vm-templates/testtpl
ln -s {target_file} $RPM_BUILD_ROOT/var/lib/qubes/vm-templates/testtpl/{link_name}

%files
/var/lib/qubes/vm-templates/testtpl/{link_name}
"""
        )
    subprocess.check_call(
        [
            "rpmbuild",
            "-bb",
            "--quiet",
            "-D",
            f"_topdir {workdir}",
            spec_path,
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    return os.path.join(
        workdir, "rpms", "noarch", "qubes-template-testtpl-1.0-1.noarch.rpm"
    )


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    print(f"=== EXP-U1b-01 defensive regression check ({mode}) ===")

    with tempfile.TemporaryDirectory() as tmp:
        # 1. extract_rpm() symlink check on root.img.part.00 -> dummy canary file in tmp
        canary_a = os.path.join(tmp, "canary_a.bin")
        original_bytes = b"A" * 2048
        with open(canary_a, "wb") as fp:
            fp.write(original_bytes)

        rpm_part = build_dummy_rpm_with_symlink(
            os.path.join(tmp, "b1"), "root.img.part.00", canary_a
        )
        extract_dir = os.path.join(tmp, "extract1")
        os.makedirs(extract_dir)
        ok_extract = qvm_template.extract_rpm("testtpl", rpm_part, extract_dir)
        after_size = os.path.getsize(canary_a)
        print(
            f"[check 1] extract_rpm(symlink root.img.part.00): returned={ok_extract}, "
            f"canary_size={after_size} (initial=2048)"
        )

        # 2. qvm-template-postprocess import_root_img() symlink check on root.img -> dummy canary in tmp
        canary_b = os.path.join(tmp, "canary_b.txt")
        with open(canary_b, "wb") as fp:
            fp.write(b"CANARY_TEMP_FILE_CONTENT")

        tpl_dir = os.path.join(tmp, "tpldir")
        os.makedirs(tpl_dir)
        os.symlink(canary_b, os.path.join(tpl_dir, "root.img"))

        imported_bytes = None
        fake_vm = mock.MagicMock()
        fake_vm.app.qubesd_connection_type = "qrexec"

        def capture_import(stream, size):
            nonlocal imported_bytes
            imported_bytes = stream.read(size)

        fake_vm.volumes = {"root": mock.MagicMock()}
        fake_vm.volumes["root"].import_data_with_size.side_effect = capture_import

        try:
            postprocess.import_root_img(fake_vm, tpl_dir)
            print(
                f"[check 2] import_root_img(symlink root.img): ALLOWED, imported={imported_bytes!r}"
            )
            symlink_root_rejected = False
        except qubesadmin.exc.QubesException as exc:
            print(f"[check 2] import_root_img(symlink root.img): REJECTED ({exc})")
            symlink_root_rejected = True

        # 3. Template name validation on '..' and validate_ip('1')
        fake_app = mock.MagicMock()
        fake_app.domains = {}
        args = mock.MagicMock()
        args.updatevm = "sys-firewall"
        proc = mock.MagicMock()
        proc.stdin = io.BytesIO()
        proc.stdout = io.BytesIO(
            b"qubes-template-..|0|1.0|1|qubes-templates-itl|1024|2026-01-01 00:00|GPL|https://example.org|sum|desc|\n"
        )
        proc.stderr = io.BytesIO(b"")
        proc.wait.return_value = 0

        with mock.patch.object(qvm_template, "qrexec_payload", return_value="payload"), \
                mock.patch.object(qvm_template, "qrexec_popen", return_value=proc):
            try:
                res = qvm_template.qrexec_repoquery(args, fake_app, "*")
                print(f"[check 3] qrexec_repoquery('qubes-template-..'): ALLOWED ({[r.name for r in res]})")
                dotdot_rejected = False
            except ConnectionError as exc:
                print(f"[check 3] qrexec_repoquery('qubes-template-..'): REJECTED ({exc})")
                dotdot_rejected = True

        ip_single_num = postprocess.validate_ip("1")
        ip_valid = postprocess.validate_ip("10.137.0.2")
        print(f"[check 4] validate_ip('1')={ip_single_num}, validate_ip('10.137.0.2')={ip_valid}")

        all_defended = (
            not ok_extract
            and after_size == 2048
            and symlink_root_rejected
            and dotdot_rejected
            and not ip_single_num
            and ip_valid
        )
        print(f"DEFENSIVE_INVARIANT_HELD={all_defended}")
        return 0 if all_defended else 2


if __name__ == "__main__":
    sys.exit(main())
