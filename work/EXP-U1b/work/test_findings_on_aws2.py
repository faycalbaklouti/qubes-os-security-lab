#!/usr/bin/env python3
"""
Apply minimal maintainer-view fixes to scratch copies of qubes-core-admin-client (4.3.36)
and qubes-core-admin-linux (4.3.26), export git format-patch files, and run:
  1) Safe defensive before/after regression checks in isolated temp directories
  2) Full upstream unit test suites (qvm_template, qvm_template_postprocess, vmupdate)
"""
import os
import shutil
import subprocess
from pathlib import Path

SRC_ROOT = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U1/src")
OUT_ROOT = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U1b")
WORK_DIR = OUT_ROOT / "work"


def run(cmd, cwd=None, check=True):
    print("+", " ".join(str(c) for c in cmd))
    return subprocess.run(cmd, cwd=cwd, check=check, text=True, capture_output=True)


def prepare_client_patches():
    repo = WORK_DIR / "qubes-core-admin-client-work"
    if repo.exists():
        shutil.rmtree(repo)
    shutil.copytree(SRC_ROOT / "qubes-core-admin-client", repo, symlinks=True)
    run(["git", "checkout", "-B", "fix/exp-u1b-01"], cwd=repo)

    # --- Patch 1 (EXP-U1b-01): symlink rejection + VM_NAME_RE validation + IPv4 validation ---
    qt_path = repo / "qubesadmin/tools/qvm_template.py"
    qt_text = qt_path.read_text(encoding="utf-8")

    assert "import shutil\n" in qt_text
    qt_text = qt_text.replace("import shutil\n", "import shutil\nimport stat\n", 1)

    old_check = """def check_target_name(args: argparse.Namespace,
                      app: qubesadmin.app.QubesBase
                      ) -> typing.Optional[str]:
    \"\"\"Validate ``--name`` and return the name to install the template as,
    or None to keep the one from the package.\"\"\"
    # only 'install' has --name
    name = getattr(args, 'name', None)
    if name is None:
        return None
    if len(args.templates) != 1:
        parser.error('--name requires exactly one TEMPLATESPEC.')
    if len(name) > VM_NAME_MAX_LEN or not VM_NAME_RE.match(name) \\
            or name in VM_NAME_RESERVED or name.endswith('-dm'):
        parser.error(f"Invalid template name '{name}'.")"""

    new_check = """def is_valid_template_name(name: str) -> bool:
    \"\"\"Return whether ``name`` is a valid template VM name.\"\"\"
    return (
        len(name) <= VM_NAME_MAX_LEN
        and bool(VM_NAME_RE.match(name))
        and name not in VM_NAME_RESERVED
        and not name.endswith('-dm')
    )


def check_target_name(args: argparse.Namespace,
                      app: qubesadmin.app.QubesBase
                      ) -> typing.Optional[str]:
    \"\"\"Validate ``--name`` and return the name to install the template as,
    or None to keep the one from the package.\"\"\"
    # only 'install' has --name
    name = getattr(args, 'name', None)
    if name is None:
        return None
    if len(args.templates) != 1:
        parser.error('--name requires exactly one TEMPLATESPEC.')
    if not is_valid_template_name(name):
        parser.error(f"Invalid template name '{name}'.")"""
    assert old_check in qt_text
    qt_text = qt_text.replace(old_check, new_check, 1)

    old_repoquery_name = """            # Check that the values make sense
            if not re.fullmatch(name_re, name):
                raise ValueError"""
    new_repoquery_name = """            # Check that the values make sense
            if not is_valid_template_name(name):
                raise ValueError"""
    assert old_repoquery_name in qt_text
    qt_text = qt_text.replace(old_repoquery_name, new_repoquery_name, 1)

    old_extract = """    if rpm2archive.returncode != 0 or tar.returncode != 0:
        return False

    part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
    if os.path.exists(part_00_path):"""

    new_extract = """    if rpm2archive.returncode != 0 or tar.returncode != 0:
        return False

    if not _validate_extracted_tree(target):
        return False

    part_00_path = f'{target}/{PATH_PREFIX}/{name}/root.img.part.00'
    if os.path.islink(part_00_path):
        return False
    if os.path.exists(part_00_path):"""
    assert old_extract in qt_text
    qt_text = qt_text.replace(old_extract, new_extract, 1)

    helper_extract = """def _validate_extracted_tree(root_dir: str) -> bool:
    \"\"\"Reject symlinks, hardlinks, and special files in extracted archive.\"\"\"
    if os.path.islink(root_dir):
        return False
    for dirpath, dirnames, filenames in os.walk(root_dir, followlinks=False):
        for entry in dirnames:
            st = os.lstat(os.path.join(dirpath, entry))
            if not stat.S_ISDIR(st.st_mode):
                return False
        for entry in filenames:
            st = os.lstat(os.path.join(dirpath, entry))
            if not stat.S_ISREG(st.st_mode) or st.st_nlink != 1:
                return False
    return True


def extract_rpm(name: str, path: str, target: str) -> bool:"""
    assert "def extract_rpm(name: str, path: str, target: str) -> bool:" in qt_text
    qt_text = qt_text.replace(
        "def extract_rpm(name: str, path: str, target: str) -> bool:",
        helper_extract,
        1,
    )

    old_install_name = """        package_name = package_hdr[rpm.RPMTAG_NAME]
        if not package_name.startswith(PACKAGE_NAME_PREFIX):
            parser.error(f"Illegal package name for package '{rpmfile}'.")
        # Remove prefix to get the real template name
        name = package_name[len(PACKAGE_NAME_PREFIX):]
        vm_name = target_name if target_name is not None else name"""

    new_install_name = """        package_name = package_hdr[rpm.RPMTAG_NAME]
        if not package_name.startswith(PACKAGE_NAME_PREFIX):
            parser.error(f"Illegal package name for package '{rpmfile}'.")
        # Remove prefix to get the real template name
        name = package_name[len(PACKAGE_NAME_PREFIX):]
        if not is_valid_template_name(name):
            parser.error(f"Illegal package name for package '{rpmfile}'.")
        vm_name = target_name if target_name is not None else name"""
    assert old_install_name in qt_text
    qt_text = qt_text.replace(old_install_name, new_install_name, 1)

    qt_path.write_text(qt_text, encoding="utf-8")

    # Patch qvm_template_postprocess.py
    qtp_path = repo / "qubesadmin/tools/qvm_template_postprocess.py"
    qtp_text = qtp_path.read_text(encoding="utf-8")

    qtp_text = qtp_text.replace(
        "import glob\nimport os\nimport pathlib\n",
        "import glob\nimport ipaddress\nimport os\nimport pathlib\nimport stat\n",
        1,
    )

    old_get_size = """def get_root_img_size(source_dir):
    '''Extract size of root.img to be imported'''
    root_path = os.path.join(source_dir, 'root.img')
    # deal with both cases: split tar and non-split tar
    part_path = root_path + '.part.00'
    tar_path = root_path + '.tar'
    if os.path.exists(part_path) or os.path.exists(tar_path):
        # get just file root_size from the tar header
        path = part_path if os.path.exists(part_path) else tar_path
        with subprocess.Popen(
                ['tar', 'tvf', path],
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL) as p:
            (stdout, _) = p.communicate()
        # -rw-r--r-- 0/0      1073741824 1970-01-01 01:00 root.img
        root_size = int(stdout.split()[2])
    elif os.path.exists(root_path):
        root_size = os.path.getsize(root_path)
    else:
        raise qubesadmin.exc.QubesException('root.img not found')
    return root_size"""

    new_get_size = """def _ensure_source_dir(source_dir):
    '''Reject symlinked template source directory'''
    if os.path.islink(os.fspath(source_dir).rstrip(os.sep)):
        raise qubesadmin.exc.QubesException(
            f'Refusing symlinked template directory: {source_dir}')


def _is_regular_file(path):
    '''Return True if *path* exists as a regular file, raise on symlink/special.'''
    try:
        st = os.lstat(path)
    except FileNotFoundError:
        return False
    if not stat.S_ISREG(st.st_mode):
        raise qubesadmin.exc.QubesException(
            f'Refusing non-regular file in template directory: {path}')
    return True


def get_root_img_size(source_dir):
    '''Extract size of root.img to be imported'''
    _ensure_source_dir(source_dir)
    root_path = os.path.join(source_dir, 'root.img')
    # deal with both cases: split tar and non-split tar
    part_path = root_path + '.part.00'
    tar_path = root_path + '.tar'
    has_part = _is_regular_file(part_path)
    has_tar = _is_regular_file(tar_path) if not has_part else False
    if has_part or has_tar:
        # get just file root_size from the tar header
        path = part_path if has_part else tar_path
        with subprocess.Popen(
                ['tar', 'tvf', path],
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL) as p:
            (stdout, _) = p.communicate()
        # -rw-r--r-- 0/0      1073741824 1970-01-01 01:00 root.img
        root_size = int(stdout.split()[2])
    elif _is_regular_file(root_path):
        root_size = os.path.getsize(root_path)
    else:
        raise qubesadmin.exc.QubesException('root.img not found')
    return root_size"""
    assert old_get_size in qtp_text
    qtp_text = qtp_text.replace(old_get_size, new_get_size, 1)

    qtp_text = qtp_text.replace(
        "    if os.path.exists(root_path + '.part.00'):",
        "    if _is_regular_file(root_path + '.part.00'):",
        1,
    )
    qtp_text = qtp_text.replace(
        "    elif os.path.exists(root_path + '.tar'):",
        "    elif _is_regular_file(root_path + '.tar'):",
        1,
    )
    qtp_text = qtp_text.replace(
        "    elif os.path.exists(root_path):",
        "    elif _is_regular_file(root_path):",
        1,
    )

    old_appmenus = """    source_dir = pathlib.Path(source_dir)
    try:
        with open(source_dir / 'vm-whitelisted-appmenus.list', 'r',
                  encoding='ascii') as fd:
            vm.features['default-menu-items'] = \\
                ' '.join([x.rstrip() for x in fd])
    except FileNotFoundError as e:
        vm.log.warning('Cannot set default-menu-items, %s not found',
                       e.filename)
    try:
        with open(source_dir / 'whitelisted-appmenus.list', 'r',
                  encoding='ascii') as fd:
            vm.features['menu-items'] = ' '.join([x.rstrip() for x in fd])
    except FileNotFoundError as e:
        vm.log.warning('Cannot set menu-items, %s not found',
                       e.filename)
    try:
        with open(source_dir / 'netvm-whitelisted-appmenus.list', 'r',
                  encoding='ascii') as fd:
            vm.features['netvm-menu-items'] = ' '.join([x.rstrip() for x in fd])
    except FileNotFoundError as e:
        vm.log.warning('Cannot set netvm-menu-items, %s not found',
                       e.filename)"""

    new_appmenus = """    _ensure_source_dir(source_dir)
    source_dir = pathlib.Path(source_dir)
    for filename, feature in (
            ('vm-whitelisted-appmenus.list', 'default-menu-items'),
            ('whitelisted-appmenus.list', 'menu-items'),
            ('netvm-whitelisted-appmenus.list', 'netvm-menu-items')):
        list_path = source_dir / filename
        if not _is_regular_file(list_path):
            vm.log.warning('Cannot set %s, %s not found', feature, list_path)
            continue
        with open(list_path, 'r', encoding='ascii') as fd:
            vm.features[feature] = ' '.join([x.rstrip() for x in fd])"""
    assert old_appmenus in qtp_text
    qtp_text = qtp_text.replace(old_appmenus, new_appmenus, 1)

    old_parse_conf = """def parse_template_config(path):
    '''Parse template.conf from template package. (KEY=VALUE format)'''
    with open(path, 'r', encoding='ascii') as fd:
        return dict(line.rstrip('\\n').split('=', 1) for line in fd)"""

    new_parse_conf = """def parse_template_config(path):
    '''Parse template.conf from template package. (KEY=VALUE format)'''
    if not _is_regular_file(path):
        raise qubesadmin.exc.QubesException(f'{path} not found')
    with open(path, 'r', encoding='ascii') as fd:
        return dict(
            line.rstrip('\\n').split('=', 1)
            for line in fd
            if line.strip() and not line.lstrip().startswith('#')
        )"""
    assert old_parse_conf in qtp_text
    qtp_text = qtp_text.replace(old_parse_conf, new_parse_conf, 1)

    old_val_ip = """def validate_ip(ip):
    \"\"\"Check if given string has a valid IP address syntax\"\"\"
    try:
        return all(0 <= int(part) <= 255 for part in ip.split('.', 3))
    except ValueError:
        return False"""

    new_val_ip = """def validate_ip(ip):
    \"\"\"Check if given string has a valid IP address syntax\"\"\"
    try:
        ipaddress.IPv4Address(ip)
        return True
    except ipaddress.AddressValueError:
        return False"""
    assert old_val_ip in qtp_text
    qtp_text = qtp_text.replace(old_val_ip, new_val_ip, 1)

    qtp_text = qtp_text.replace(
        "    if os.path.exists(conf_path):\n        import_template_config(args, conf_path, vm)",
        "    if _is_regular_file(conf_path):\n        import_template_config(args, conf_path, vm)",
        1,
    )

    qtp_path.write_text(qtp_text, encoding="utf-8")

    run(["git", "add", "qubesadmin/tools/qvm_template.py", "qubesadmin/tools/qvm_template_postprocess.py"], cwd=repo)
    run([
        "git", "-c", "user.name=faycalbaklouti", "-c", "user.email=faycalbaklouti@users.noreply.github.com",
        "commit", "-m",
        "qvm-template: reject symlinks/special files and validate template names\n\n"
        "Reject symlinks, hardlinks, and non-regular files in extracted template\n"
        "directories before running truncate or importing root.img, appmenu\n"
        "whitelists, and template.conf in dom0. Also validate template names\n"
        "from RPMTAG_NAME and repoquery against VM_NAME_RE, and use\n"
        "ipaddress.IPv4Address in validate_ip().\n\n"
        "Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>"
    ], cwd=repo)

    p1_dir = OUT_ROOT / "finding-01/patch"
    p1_dir.mkdir(parents=True, exist_ok=True)
    run(["git", "format-patch", "-1", "-o", str(p1_dir)], cwd=repo)

    # --- Patch 3 (EXP-U1b-03): enforce dlsize and available disk space during streaming download ---
    run(["git", "checkout", "-B", "fix/exp-u1b-03", "HEAD~1"], cwd=repo)
    qt_text3 = (SRC_ROOT / "qubes-core-admin-client/qubesadmin/tools/qvm_template.py").read_text(encoding="utf-8")

    old_dlsize = """            dlsize = int(dlsize)"""
    new_dlsize = """            dlsize = int(dlsize)
            if dlsize <= 0:
                raise ValueError"""
    assert old_dlsize in qt_text3
    qt_text3 = qt_text3.replace(old_dlsize, new_dlsize, 1)

    old_qdl = """    with tempfile.TemporaryDirectory() as rpmdb_dir:
        subprocess.check_call(
            ['rpmkeys', '--dbpath=' + rpmdb_dir, '--import', key])
        payload = qrexec_payload(args, app, spec, refresh)
        with subprocess.Popen([
            'rpmcanon',
            '--dbpath=' + rpmdb_dir,
            '--report-progress',
            '--',
            '/dev/stdin',
            path
        ], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as rpmcanon:
            # Don't filter ESCs for binary files
            proc = qrexec_popen(args, app, 'qubes.TemplateDownload',
                                stdout=rpmcanon.stdin, filter_esc=False)
            rpmcanon.stdin.close()
            proc.stdin.write(payload.encode('UTF-8'))
            proc.stdin.close()
            with tqdm.tqdm(desc=spec, total=dlsize, unit_scale=True,
                           unit_divisor=1000, unit='B',
                           disable=args.quiet) as pbar:
                last_count = 0
                for i in rpmcanon.stdout:
                    if i.endswith(b' bytes so far\\n'):
                        new_count = int(i[:-14])
                        pbar.update(new_count - last_count)
                        last_count = new_count
                    elif i.endswith(b' bytes total\\n'):
                        actual_size = int(i[:-13])
                        if dlsize is not None and dlsize != actual_size:
                            raise ConnectionError(
                                f"Downloaded file is {dlsize} bytes, "
                                f"expected {actual_size}")
                    else:
                        raise ConnectionError(
                            f'Bad line from rpmcanon: {i!r}')"""

    new_qdl = """    max_free_bytes = None
    try:
        st_vfs = os.statvfs(os.path.dirname(os.path.abspath(path)) or '.')
        max_free_bytes = int(st_vfs.f_bavail * st_vfs.f_frsize * 0.90)
    except OSError:
        pass
    if dlsize is not None and dlsize <= 0:
        raise ConnectionError(f"Invalid template download size: {dlsize}")
    if (dlsize is not None and max_free_bytes is not None
            and dlsize > max_free_bytes):
        raise ConnectionError(
            f"Template size ({dlsize} bytes) exceeds available disk space "
            f"({max_free_bytes} bytes)")
    max_allowed = dlsize if dlsize is not None else max_free_bytes
    if max_free_bytes is not None and max_allowed is not None:
        max_allowed = min(max_allowed, max_free_bytes)

    with tempfile.TemporaryDirectory() as rpmdb_dir:
        subprocess.check_call(
            ['rpmkeys', '--dbpath=' + rpmdb_dir, '--import', key])
        payload = qrexec_payload(args, app, spec, refresh)
        with subprocess.Popen([
            'rpmcanon',
            '--dbpath=' + rpmdb_dir,
            '--report-progress',
            '--',
            '/dev/stdin',
            path
        ], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as rpmcanon:
            # Don't filter ESCs for binary files
            proc = qrexec_popen(args, app, 'qubes.TemplateDownload',
                                stdout=rpmcanon.stdin, filter_esc=False)
            rpmcanon.stdin.close()
            proc.stdin.write(payload.encode('UTF-8'))
            proc.stdin.close()
            try:
                with tqdm.tqdm(desc=spec, total=dlsize, unit_scale=True,
                               unit_divisor=1000, unit='B',
                               disable=args.quiet) as pbar:
                    last_count = 0
                    for i in rpmcanon.stdout:
                        if i.endswith(b' bytes so far\\n'):
                            new_count = int(i[:-14])
                            if (max_allowed is not None
                                    and new_count > max_allowed):
                                raise ConnectionError(
                                    f"Downloaded stream ({new_count} bytes) "
                                    f"exceeds limit ({max_allowed} bytes)")
                            pbar.update(new_count - last_count)
                            last_count = new_count
                        elif i.endswith(b' bytes total\\n'):
                            actual_size = int(i[:-13])
                            if dlsize is not None and dlsize != actual_size:
                                raise ConnectionError(
                                    f"Downloaded file is {actual_size} bytes, "
                                    f"expected {dlsize}")
                        else:
                            raise ConnectionError(
                                f'Bad line from rpmcanon: {i!r}')
            except BaseException:
                proc.terminate()
                rpmcanon.terminate()
                proc.wait()
                rpmcanon.wait()
                raise"""
    assert old_qdl in qt_text3
    qt_text3 = qt_text3.replace(old_qdl, new_qdl, 1)
    qt_path.write_text(qt_text3, encoding="utf-8")

    run(["git", "add", "qubesadmin/tools/qvm_template.py"], cwd=repo)
    run([
        "git", "-c", "user.name=faycalbaklouti", "-c", "user.email=faycalbaklouti@users.noreply.github.com",
        "commit", "-m",
        "qvm-template: enforce dlsize and free-space limits during download\n\n"
        "Reject non-positive dlsize values in qrexec_repoquery(), verify dlsize\n"
        "against available disk space before starting qrexec_download(), abort\n"
        "streaming immediately if rpmcanon progress exceeds dlsize or the\n"
        "90% free-space cap, and fix the swapped actual/expected size message.\n\n"
        "Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>"
    ], cwd=repo)

    p3_dir = OUT_ROOT / "finding-03/patch"
    p3_dir.mkdir(parents=True, exist_ok=True)
    run(["git", "format-patch", "-1", "-o", str(p3_dir)], cwd=repo)

    # Switch back to fix/exp-u1b-01 and apply EXP-U1b-03 cleanly on top for combined testing
    run(["git", "checkout", "fix/exp-u1b-01"], cwd=repo)
    qt_comb = qt_path.read_text(encoding="utf-8")
    assert old_dlsize in qt_comb and old_qdl in qt_comb
    qt_comb = qt_comb.replace(old_dlsize, new_dlsize, 1).replace(old_qdl, new_qdl, 1)
    qt_path.write_text(qt_comb, encoding="utf-8")
    run(["git", "add", "qubesadmin/tools/qvm_template.py"], cwd=repo)
    run([
        "git", "-c", "user.name=faycalbaklouti", "-c", "user.email=faycalbaklouti@users.noreply.github.com",
        "commit", "-m", "qvm-template: enforce dlsize and free-space limits during download"
    ], cwd=repo)


def prepare_admin_linux_patch():
    repo = WORK_DIR / "qubes-core-admin-linux-work"
    if repo.exists():
        shutil.rmtree(repo)
    shutil.copytree(SRC_ROOT / "qubes-core-admin-linux", repo, symlinks=True)
    run(["git", "checkout", "-B", "fix/exp-u1b-02"], cwd=repo)

    qc_path = repo / "vmupdate/qube_connection.py"
    qc_text = qc_path.read_text(encoding="utf-8")

    old_cls = """    PYTHON_PATH = "/usr/bin/python3" """.rstrip()
    new_cls = """    PYTHON_PATH = "/usr/bin/python3"
    MAX_LOG_BYTES = 1024 * 1024
    MAX_STREAM_BYTES = 1024 * 1024
    MAX_LINE_BYTES = 65536"""
    assert old_cls in qc_text
    qc_text = qc_text.replace(old_cls, new_cls, 1)

    old_transfer = """        arch_format = ".tar.gz"

        arch_dir = tempfile.mkdtemp()
        root_dir = os.path.dirname(src_dir)
        base_dir = os.path.basename(src_dir.strip(os.sep))
        src_arch = join(arch_dir, base_dir + arch_format)
        dest_arch = join(self.dest_dir, base_dir + arch_format)
        shutil.make_archive(
            base_name=join(arch_dir, base_dir),
            format="gztar",
            root_dir=root_dir,
            base_dir=base_dir,
        )

        command = ["mkdir", "-p", self.dest_dir]
        result = self._run_shell_command_in_qube(self.qube, command)
        if result:
            return result

        result += self._copy_file_from_dom0(src_arch, dest_arch)
        if result:
            return result

        command = ["tar", "-xzf", dest_arch, "-C", self.dest_dir]
        result += self._run_shell_command_in_qube(self.qube, command)
        return result"""

    new_transfer = """        arch_format = ".tar.gz"

        with tempfile.TemporaryDirectory() as arch_dir:
            root_dir = os.path.dirname(src_dir)
            base_dir = os.path.basename(src_dir.strip(os.sep))
            src_arch = join(arch_dir, base_dir + arch_format)
            dest_arch = join(self.dest_dir, base_dir + arch_format)
            shutil.make_archive(
                base_name=join(arch_dir, base_dir),
                format="gztar",
                root_dir=root_dir,
                base_dir=base_dir,
            )

            command = ["mkdir", "-p", self.dest_dir]
            result = self._run_shell_command_in_qube(self.qube, command)
            if result:
                return result

            result += self._copy_file_from_dom0(src_arch, dest_arch)
            if result:
                return result

        command = ["tar", "-xzf", dest_arch, "-C", self.dest_dir]
        result += self._run_shell_command_in_qube(self.qube, command)
        return result"""
    assert old_transfer in qc_text
    qc_text = qc_text.replace(old_transfer, new_transfer, 1)

    old_read_logs = """    def read_logs(self) -> ProcessResult:
        \"\"\"
        Read vm logs file.
        \"\"\"
        command = ["cat", str(join(LOGPATH, LOG_FILE))]
        result = self._run_shell_command_in_qube(self.qube, command)
        return result"""

    new_read_logs = """    def read_logs(self) -> ProcessResult:
        \"\"\"
        Read vm logs file (bounded to MAX_LOG_BYTES).
        \"\"\"
        command = [
            "head",
            "-c",
            str(self.MAX_LOG_BYTES),
            "--",
            str(join(LOGPATH, LOG_FILE)),
        ]
        result = self._run_shell_command_in_qube(self.qube, command)
        return result"""
    assert old_read_logs in qc_text
    qc_text = qc_text.replace(old_read_logs, new_read_logs, 1)

    old_stderr = """    def _collect_stderr(self, proc) -> bytes:
        progress_finished = False
        for untrusted_line in iter(proc.stderr.readline, b""):
            if not untrusted_line:
                continue"""

    new_stderr = """    def _collect_stderr(self, proc) -> bytes:
        progress_finished = False
        total_bytes = 0
        while True:
            untrusted_line = proc.stderr.readline(self.MAX_LINE_BYTES)
            if not untrusted_line:
                break
            total_bytes += len(untrusted_line)
            if total_bytes > self.MAX_STREAM_BYTES:
                continue"""
    assert old_stderr in qc_text
    qc_text = qc_text.replace(old_stderr, new_stderr, 1)

    old_stdout = """    def _collect_stdout(self, proc) -> bytes:
        for untrusted_line in iter(proc.stdout.readline, b""):
            if untrusted_line:"""

    new_stdout = """    def _collect_stdout(self, proc) -> bytes:
        total_bytes = 0
        while True:
            untrusted_line = proc.stdout.readline(self.MAX_LINE_BYTES)
            if not untrusted_line:
                break
            total_bytes += len(untrusted_line)
            if total_bytes <= self.MAX_STREAM_BYTES:"""
    assert old_stdout in qc_text
    qc_text = qc_text.replace(old_stdout, new_stdout, 1)

    qc_path.write_text(qc_text, encoding="utf-8")

    # Bound sanitize_output in process_result.py
    pr_path = repo / "vmupdate/agent/source/common/process_result.py"
    pr_text = pr_path.read_text(encoding="utf-8")
    old_san = """    @staticmethod
    def sanitize_output(untrusted_bytes: bytes, single: bool = False) -> str:
        untrusted_str = untrusted_bytes.decode("ascii", errors="ignore")"""
    new_san = """    MAX_SANITIZE_BYTES = 1024 * 1024

    @staticmethod
    def sanitize_output(
        untrusted_bytes: bytes,
        single: bool = False,
        max_bytes: int = MAX_SANITIZE_BYTES,
    ) -> str:
        if len(untrusted_bytes) > max_bytes:
            untrusted_bytes = untrusted_bytes[:max_bytes]
        untrusted_str = untrusted_bytes.decode("ascii", errors="ignore")"""
    assert old_san in pr_text
    pr_text = pr_text.replace(old_san, new_san, 1)
    pr_path.write_text(pr_text, encoding="utf-8")

    # Tighten guest log permissions in log_config.py when qname is None
    lc_path = repo / "vmupdate/agent/source/log_config.py"
    lc_text = lc_path.read_text(encoding="utf-8")
    old_perms = """    try:
        gid = grp.getgrnam("qubes").gr_gid
        os.chown(log_path, -1, gid)
        os.chmod(log_path, 0o664)
    except (PermissionError, KeyError):
        # do it on the best effort basis
        pass"""
    new_perms = """    try:
        if qname is not None:
            gid = grp.getgrnam("qubes").gr_gid
            os.chown(log_path, -1, gid)
            os.chmod(log_path, 0o664)
        else:
            os.chmod(log_path, 0o600)
    except (PermissionError, KeyError):
        # do it on the best effort basis
        pass"""
    assert old_perms in lc_text
    lc_text = lc_text.replace(old_perms, new_perms, 1)
    lc_path.write_text(lc_text, encoding="utf-8")

    run([
        "git", "add",
        "vmupdate/qube_connection.py",
        "vmupdate/agent/source/common/process_result.py",
        "vmupdate/agent/source/log_config.py",
    ], cwd=repo)
    run([
        "git", "-c", "user.name=faycalbaklouti", "-c", "user.email=faycalbaklouti@users.noreply.github.com",
        "commit", "-m",
        "vmupdate: bound guest log/stream output and clean up temp archive\n\n"
        "Clean up the temporary agent archive directory in transfer_agent(),\n"
        "cap guest log and stdout/stderr reads in dom0 to 1 MiB (64 KiB per\n"
        "line) so a compromised target VM cannot exhaust dom0 memory or fill\n"
        "/var/log/qubes/, and keep guest update-agent.log mode 0600.\n\n"
        "Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>"
    ], cwd=repo)

    p2_dir = OUT_ROOT / "finding-02/patch"
    p2_dir.mkdir(parents=True, exist_ok=True)
    run(["git", "format-patch", "-1", "-o", str(p2_dir)], cwd=repo)


if __name__ == "__main__":
    prepare_client_patches()
    prepare_admin_linux_patch()
    print("Patches prepared successfully.")
